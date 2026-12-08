/* Harness of scripts/briefing_layout_check.py: loads the briefing in one iframe per viewport, measures the
   criteria of 06-UI-SPEC.md and writes the results as JSON into #result. window.LAYOUT_CONFIG holds the
   preview state and the criteria to measure. The limits are the ones of the UI-SPEC. Plain browser
   JavaScript, no library. */
(async function () {
  "use strict";

  var LIMIT_MS = 10000;
  var STEP_MS = 50;
  var TOLERANCE = 2;        // the 2px of the UI-SPEC
  var SUBPIXEL = 0.5;       // rounding of layout positions, for "equals" and "inside"
  var DESKTOP = [[1440, 900]];
  var PHONES = [[375, 812], [320, 812], [639, 812]];
  var CARD_BUTTONS = ["btn-ontime", "btn-late", "btn-expiring", "btn-issues"];
  var config = window.LAYOUT_CONFIG;
  var results = [];

  function write(done) {
    var text = JSON.stringify({ done: done, results: results });
    // ASCII only, so the encoding of the browser output cannot change a character
    document.getElementById("result").textContent = text.replace(/[\u007f-￿]/g, function (c) {
      return "\\u" + ("000" + c.charCodeAt(0).toString(16)).slice(-4);
    });
  }

  function record(ac, viewport, pass, measured) {
    results.push({ ac: ac, viewport: viewport, pass: Boolean(pass), measured: String(measured) });
    write(false);
  }

  function wait(ms) {
    return new Promise(function (resolve) {
      setTimeout(resolve, ms);
    });
  }

  /* The page has rendered its data (or the message of its state): no block is loading any more. */
  function rendered(win) {
    var doc = win.document;
    var board = doc.getElementById("board");
    var refresh = doc.getElementById("refresh");
    return Boolean(board && board.firstChild && refresh && !refresh.disabled && !doc.querySelector(".loading"));
  }

  /* A fresh load of path in an iframe of that size. */
  async function open(path, width, height) {
    var frame = document.createElement("iframe");
    frame.style.width = width + "px";
    frame.style.height = height + "px";
    frame.src = path;
    document.body.appendChild(frame);
    for (var waited = 0; waited < LIMIT_MS; waited += STEP_MS) {
      await wait(STEP_MS);
      var win = frame.contentWindow;
      if (win.location.pathname === path && win.document.readyState === "complete" && rendered(win)) {
        return { frame: frame, win: win, doc: win.document, width: width, viewport: width + "x" + height };
      }
    }
    frame.remove();
    throw new Error(path + " did not render at " + width + "x" + height + " within " + LIMIT_MS + " ms");
  }

  /* ---------- helpers on the loaded page ---------- */

  function all(page, selector) {
    return Array.prototype.slice.call(page.doc.querySelectorAll(selector));
  }

  /* The one element, which must exist: a missing element is an error, never a pass. */
  function one(page, selector) {
    var found = page.doc.querySelector(selector);
    if (!found) {
      throw new Error("no element " + selector);
    }
    return found;
  }

  function some(page, selector) {
    var found = all(page, selector);
    if (found.length === 0) {
      throw new Error("no element " + selector);
    }
    return found;
  }

  function style(page, node) {
    return page.win.getComputedStyle(node);
  }

  function box(node) {
    return node.getBoundingClientRect();
  }

  function round(n) {
    return Math.round(n * 10) / 10;
  }

  function boardWrap(page) {
    return one(page, "#board > .table-wrap");
  }

  function basketRows(page) {
    return some(page, "#board > .table-wrap > table > tbody > tr:not(.detail-row)");
  }

  function openFirstRow(page) {
    one(page, "#board button.detail-button").click();
  }

  function openEveryRow(page) {
    var n = all(page, "#board button.detail-button").length;
    for (var i = 0; i < n; i += 1) {
      var button = all(page, "#board button.detail-button")[i];
      if (button.getAttribute("aria-expanded") !== "true") {
        button.click();
      }
    }
    return n;
  }

  /* Selects a card when its button is enabled; a click on the selected card deselects it. */
  function press(page, id) {
    var button = page.doc.getElementById(id);
    if (!button || button.disabled) {
      return false;
    }
    button.click();
    return true;
  }

  function summary(list) {
    return list.length === 0 ? "all pass" : list.slice(0, 3).join("; ") + (list.length > 3 ? " (+" + (list.length - 3) + ")" : "");
  }

  function range(values) {
    return round(Math.min.apply(null, values)) + " to " + round(Math.max.apply(null, values)) + "px";
  }

  /* Words as the user reads them. innerText loses its spacing, which layout changes (an element made
     inline), so it is compared without white space; the words of every visible text node are compared
     one by one, so two words cannot merge unseen. The load time is the browser's clock. */
  function words(page) {
    var walker = page.doc.createTreeWalker(page.doc.body, page.win.NodeFilter.SHOW_TEXT);
    var tokens = [];
    var node;
    while ((node = walker.nextNode()) !== null) {
      var parent = node.parentElement;
      var skipped = /^(SCRIPT|STYLE)$/.test(parent.tagName) ||
        !parent.checkVisibility({ visibilityProperty: true, opacityProperty: true });
      if (!skipped) {
        Array.prototype.push.apply(tokens, node.nodeValue.split(/\s+/).filter(Boolean));
      }
    }
    var nodes = tokens.join(" ").replace(/Loaded: [A-Z][a-z]{2} \d{1,2}, \d{4} \d{2}:\d{2}/, "Loaded: TIME");
    var inner = page.doc.body.innerText.replace(/\s+/g, "").replace(/Loaded:[A-Z][a-z]{2}\d{1,2},\d{4}\d{2}:\d{2}/, "Loaded:TIME");
    return { nodes: nodes, inner: inner };
  }

  /* The words of the page as loaded, with each card selected, and with every row open (also while the
     on-time card is selected, which adds suppliers to the rows). */
  function snapshots(page) {
    var shots = [["loaded", words(page)]];
    CARD_BUTTONS.forEach(function (id) {
      if (press(page, id)) {
        shots.push([id, words(page)]);
        press(page, id);
      }
    });
    openEveryRow(page);
    shots.push(["rows open", words(page)]);
    if (press(page, "btn-ontime")) {
      shots.push(["rows open, btn-ontime", words(page)]);
    }
    return shots;
  }

  function firstDifference(a, b) {
    var i = 0;
    while (i < a.length && a.charAt(i) === b.charAt(i)) {
      i += 1;
    }
    return "at " + i + ": '" + a.substr(Math.max(0, i - 20), 60) + "' / '" + b.substr(Math.max(0, i - 20), 60) + "'";
  }

  /* ---------- one measure per criterion ----------
     Each size runs on its own fresh load, so what one clicks cannot change what the next one sees.
     run gives [pass, measured text]. */

  var MEASURES = [
    { ac: "AC-1", sizes: DESKTOP, run: function (page) {
      var cards = box(one(page, "#cards")).height;
      return [cards <= 560, "cards height " + round(cards) + "px, limit 560px"];
    } },

    { ac: "AC-2", sizes: DESKTOP, run: function (page) {
      var top = box(one(page, "#h-board")).top + page.win.scrollY;
      return [top <= 1060, "board heading top " + round(top) + "px, limit 1060px"];
    } },

    { ac: "AC-3", sizes: [[1200, 900], [1440, 900], [1920, 900]], run: function (page) {
      var wide = box(one(page, "#card-expiring")).width;
      var others = ["#card-ontime", "#card-late", "#card-issues"].map(function (id) {
        return box(one(page, id)).width;
      });
      var pass = others.every(function (width) {
        return Math.abs(wide - 1.5 * width) <= TOLERANCE;
      });
      return [pass, "expiring " + round(wide) + "px, others " + others.map(round).join("/") + "px"];
    } },

    /* The cards of one row have the same height: 4 in a row from 1024px, 2 from 640px, 1 below it, with no
       card selected and with each card selected. */
    { ac: "AC-4", sizes: [[1920, 900], [1440, 900], [1200, 900], [1024, 900], [1023, 900], [640, 900], [639, 812], [375, 812]],
      run: function (page) {
        var columns = page.width >= 1024 ? 4 : page.width >= 640 ? 2 : 1;
        var cards = some(page, "#cards > .card");
        var wrong = [];
        var views = 0;
        var first = "";
        function rows(when) {
          var found = [];
          cards.forEach(function (card) {
            var own = box(card);
            var row = found.filter(function (r) { return Math.abs(r.top - own.top) <= SUBPIXEL; })[0];
            if (!row) {
              row = { top: own.top, heights: [] };
              found.push(row);
            }
            row.heights.push(own.height);
          });
          found.forEach(function (row) {
            if (row.heights.length !== columns) {
              wrong.push(when + ": " + row.heights.length + " cards in a row, expected " + columns);
            }
            if (Math.max.apply(null, row.heights) - Math.min.apply(null, row.heights) > SUBPIXEL) {
              wrong.push(when + ": row of " + row.heights.map(round).join("/") + "px");
            }
          });
          if (views === 0) {
            first = found.map(function (row) { return row.heights.map(round).join("/"); }).join(", ") + "px";
          }
          views += 1;
        }
        if (cards.length !== 4) {
          wrong.push(cards.length + " cards");
        }
        rows("loaded");
        CARD_BUTTONS.forEach(function (id) {
          if (press(page, id)) {
            rows(id);
            press(page, id);
          }
        });
        return [wrong.length === 0, views + " views, rows " + first + ": " + summary(wrong)];
      } },

    /* Each card button sits directly below the card text, also in a card stretched by its row: it starts
       one card gap (8px) after the last element of the card body. The body box itself is not measured,
       because a body that grows hides the empty space inside it. */
    { ac: "AC-23", sizes: [[1920, 900], [1440, 900], [1200, 900], [1024, 900], [1023, 900], [640, 900], [639, 812], [375, 812]],
      run: function (page) {
        var cards = some(page, "#cards > .card");
        var wrong = [];
        var views = 0;
        var gaps = [];
        function measure(when) {
          cards.forEach(function (card) {
            var button = card.querySelector("button.card-button");
            var body = card.querySelector(".card-body");
            var drawn = Array.prototype.filter.call(body.children, function (node) {
              return node.getClientRects().length > 0;
            });
            if (drawn.length === 0) {
              wrong.push(when + ": " + card.id + " has no card text");
              return;
            }
            var end = Math.max.apply(null, drawn.map(function (node) { return box(node).bottom; }));
            var gap = box(button).top - end;
            gaps.push(gap);
            if (Math.abs(gap - 8) > SUBPIXEL) {
              wrong.push(when + ": " + card.id + " button " + round(gap) + "px below its text");
            }
          });
          views += 1;
        }
        if (cards.length !== 4) {
          wrong.push(cards.length + " cards");
        }
        measure("loaded");
        CARD_BUTTONS.forEach(function (id) {
          if (press(page, id)) {
            measure(id);
            press(page, id);
          }
        });
        return [wrong.length === 0, views + " views, text to button " + range(gaps) + ": " + summary(wrong)];
      } },

    { ac: "AC-5", sizes: [[320, 812], [375, 812], [640, 900], [800, 900], [1024, 900], [1200, 900], [1440, 900], [1920, 900]],
      run: function (page) {
        one(page, "#body-expiring table.card-table");
        var wrap = one(page, "#body-expiring .table-wrap");
        return [wrap.scrollWidth <= wrap.clientWidth, "scrollWidth " + wrap.scrollWidth + ", clientWidth " + wrap.clientWidth];
      } },

    { ac: "AC-6", sizes: DESKTOP, run: function (page) {
      var order = ["header.top", "#banner", "#sec-week", "#cards", "#sec-detail", "#sec-board", "#sec-chase"];
      var nodes = order.map(function (selector) {
        return one(page, selector);
      });
      var wrong = [];
      for (var i = 1; i < nodes.length; i += 1) {
        if (!(nodes[i - 1].compareDocumentPosition(nodes[i]) & page.win.Node.DOCUMENT_POSITION_FOLLOWING)) {
          wrong.push(order[i] + " not after " + order[i - 1]);
        }
      }
      var tops = nodes.filter(function (node) {
        return node.getClientRects().length > 0;
      }).map(function (node) {
        return box(node).top;
      });
      for (var j = 1; j < tops.length; j += 1) {
        if (tops[j] <= tops[j - 1]) {
          wrong.push("visible block " + j + " drawn above the one before");
        }
      }
      return [wrong.length === 0, wrong.length ? summary(wrong) : "header, banner, week, cards, detail, board, chase"];
    } },

    { ac: "AC-7", sizes: DESKTOP, run: function (page) {
      openFirstRow(page);
      var wrong = [];
      var heads = some(page, ".detail-box thead th");
      heads.forEach(function (th) {
        if (style(page, th).fontWeight !== "600") {
          wrong.push("detail header '" + th.textContent + "' " + style(page, th).fontWeight);
        }
      });
      var rows = basketRows(page);
      rows.forEach(function (tr) {
        var th = tr.cells[0];
        var name = th.querySelector(".name");
        if (style(page, th).fontWeight !== "400" || !name || style(page, name).fontWeight !== "600") {
          wrong.push("basket row header '" + th.textContent + "'");
        }
      });
      return [wrong.length === 0, heads.length + " detail headers, " + rows.length + " basket rows: " + summary(wrong)];
    } },

    { ac: "AC-8", sizes: [[1440, 900], [375, 812]], run: function (page) {
      var strong = some(page, "strong");
      var wrong = strong.filter(function (node) {
        return style(page, node).fontWeight !== "600";
      }).map(function (node) {
        return "'" + node.textContent + "' " + style(page, node).fontWeight;
      });
      return [wrong.length === 0, strong.length + " strong: " + summary(wrong)];
    } },

    { ac: "AC-9", sizes: DESKTOP, run: function (page) {
      var wrong = [];
      function check(button) {
        var s = style(page, button);
        var border = [s.borderTopColor, s.borderRightColor, s.borderBottomColor, s.borderLeftColor];
        if (s.color !== "rgb(75, 85, 99)" || s.backgroundColor !== "rgb(243, 244, 246)" || s.opacity !== "1" ||
            !border.every(function (c) { return c === "rgb(209, 213, 219)"; })) {
          wrong.push("'" + button.textContent + "' " + s.color + " on " + s.backgroundColor + " border " + border[0] + " opacity " + s.opacity);
        }
      }
      var disabled = some(page, "button:disabled");
      disabled.forEach(check);
      var refresh = one(page, "#refresh");       // as it is while loading (R6)
      refresh.disabled = true;
      check(refresh);
      return [wrong.length === 0, disabled.length + " disabled buttons and Refresh while loading: " + summary(wrong)];
    } },

    { ac: "AC-10", sizes: [[1440, 900], [375, 812]], run: function (page) {
      var wrong = [];
      var header = one(page, "header.top");
      var content = box(header).bottom - parseFloat(style(page, header).paddingBottom);
      var next = ["#message", "#banner", "#sec-week"].map(function (selector) {
        return one(page, selector);
      }).filter(function (node) {
        return node.getClientRects().length > 0;
      })[0];
      var gap = box(next).top - content;
      if (Math.abs(gap - 32) > SUBPIXEL) {
        wrong.push("header to " + (next.id || next.tagName) + " " + round(gap) + "px");
      }
      var week = style(page, one(page, ".week"));
      var padding = [week.paddingTop, week.paddingRight, week.paddingBottom, week.paddingLeft];
      if (!padding.every(function (v) { return v === "24px"; })) {
        wrong.push("week padding " + padding.join(" "));
      }
      var most = 0;
      function paragraphs(when) {
        var list = all(page, "p");
        most = Math.max(most, list.length);
        list.forEach(function (p) {
          var s = style(page, p);
          [s.marginTop, s.marginBottom].forEach(function (margin) {
            if (margin === "16px" || margin === s.fontSize) {
              wrong.push(when + ": p '" + p.textContent.substr(0, 30) + "' margin " + margin);
            }
          });
        });
      }
      paragraphs("loaded");
      CARD_BUTTONS.forEach(function (id) {
        if (press(page, id)) {
          paragraphs(id);
          press(page, id);
        }
      });
      openEveryRow(page);
      press(page, "btn-issues");
      paragraphs("rows open");
      if (most === 0) {
        wrong.push("no p found");
      }
      return [wrong.length === 0, "gap " + round(gap) + "px, week padding " + week.paddingTop + ", up to " + most + " p: " + summary(wrong)];
    } },

    { ac: "AC-11", sizes: [[1440, 900], [375, 812]], run: function (page) {
      openEveryRow(page);
      var wrong = [];
      var checked = 0;
      function lastRows(selector) {
        some(page, selector).forEach(function (table) {
          var body = table.tBodies[table.tBodies.length - 1];
          var last = body.rows[body.rows.length - 1];
          checked += 1;
          Array.prototype.forEach.call(last.cells, function (cell) {
            if (style(page, cell).borderBottomWidth !== "0px") {
              wrong.push(cell.tagName + " '" + cell.textContent.substr(0, 20) + "' " + style(page, cell).borderBottomWidth);
            }
          });
        });
      }
      lastRows(".detail-box table");
      ["btn-expiring", "btn-issues"].forEach(function (id) {
        if (!press(page, id)) {
          throw new Error(id + " is disabled");
        }
        lastRows("#detail table");
      });
      return [wrong.length === 0, checked + " tables: " + summary(wrong)];
    } },

    { ac: "AC-12", sizes: [[1024, 900], [1040, 900], [1200, 900], [1440, 900]], run: function (page) {
      var closed = boardWrap(page);
      var measured = closed.scrollWidth + "px in " + closed.clientWidth + "px";
      var pass = closed.scrollWidth <= closed.clientWidth;
      openFirstRow(page);
      var opened = boardWrap(page);
      return [pass && opened.scrollWidth <= opened.clientWidth,
        "closed " + measured + ", row open " + opened.scrollWidth + "px in " + opened.clientWidth + "px"];
    } },

    { ac: "AC-13", sizes: [[320, 812], [375, 812], [639, 812]], run: function (page) {
      var wrong = [];
      var widest = 0;
      function body(when) {
        var root = page.doc.documentElement;
        widest = Math.max(widest, root.scrollWidth);
        if (root.scrollWidth > root.clientWidth || page.doc.body.scrollWidth > page.doc.body.clientWidth) {
          wrong.push(when + ": " + root.scrollWidth + "px in " + root.clientWidth + "px");
        }
      }
      body("loaded");
      openEveryRow(page);
      body("rows open");
      CARD_BUTTONS.forEach(function (id) {
        if (press(page, id)) {
          body(id);
          press(page, id);
        }
      });
      return [wrong.length === 0, "page " + widest + "px wide in " + page.doc.documentElement.clientWidth + "px: " + summary(wrong)];
    } },

    { ac: "AC-14", sizes: PHONES, run: function (page) {
      openFirstRow(page);
      var widths = [];
      var tables = 0;
      function firstColumn(selector) {
        some(page, selector).forEach(function (table) {
          tables += 1;
          Array.prototype.forEach.call(table.rows, function (row) {
            if (row.cells[0].tagName === "TH") {
              widths.push(box(row.cells[0]).width);
            }
          });
        });
      }
      firstColumn("#board > .table-wrap > table");
      firstColumn("#chase table");
      firstColumn(".detail-box table");
      ["btn-expiring", "btn-issues"].forEach(function (id) {
        if (!press(page, id)) {
          throw new Error(id + " is disabled");
        }
        firstColumn("#detail table");
      });
      var pass = widths.length > 0 && widths.every(function (w) {
        return Math.abs(w - 128) <= TOLERANCE;
      });
      return [pass, tables + " tables, " + widths.length + " first cells " + range(widths)];
    } },

    { ac: "AC-15", sizes: PHONES, run: function (page) {
      var wrong = [];
      var sizes = [];
      function button(node) {
        var text = page.doc.createRange();
        text.selectNodeContents(node);
        var lines = text.getClientRects().length;
        var cell = box(node.parentElement);
        var own = box(node);
        sizes.push(round(own.width) + " x " + round(own.height));
        if (lines !== 1 || own.left < cell.left - SUBPIXEL || own.right > cell.right + SUBPIXEL ||
            node.scrollWidth > node.clientWidth || own.height < 48) {
          wrong.push("'" + node.textContent + "' " + lines + " lines, " + round(own.width) + " x " + round(own.height) + " in " + round(cell.width) + "px");
        }
      }
      some(page, "#board button.detail-button").forEach(button);
      openFirstRow(page);                       // the longest label state, "Hide details"
      button(one(page, "#board button.detail-button"));
      return [wrong.length === 0, sizes.length + " buttons, first " + sizes[0] + "px: " + summary(wrong)];
    } },

    { ac: "AC-16", sizes: PHONES, run: function (page) {
      var heights = basketRows(page).map(function (tr) {
        return box(tr).height;
      });
      var tallest = Math.max.apply(null, heights);
      return [tallest <= 175, heights.length + " rows, tallest " + round(tallest) + "px, limit 175px"];
    } },

    { ac: "AC-17", sizes: PHONES, run: function (page) {
      openEveryRow(page);
      var wrap = boardWrap(page);
      var left = box(wrap).left + wrap.clientLeft;
      var wrong = [];
      var widths = [];
      some(page, ".detail-box").forEach(function (detail) {
        var width = box(detail).width;
        widths.push(width);
        if (Math.abs(width - (wrap.clientWidth - 16)) > TOLERANCE) {
          wrong.push("box " + round(width) + "px in " + wrap.clientWidth + "px");
        }
        var sentence = detail.firstElementChild;
        var s = box(sentence);
        if (sentence.tagName !== "P" || sentence.textContent === "" || sentence.scrollWidth > sentence.clientWidth ||
            s.left < left - SUBPIXEL || s.right > left + wrap.clientWidth + SUBPIXEL) {
          wrong.push("summary sentence not fully in view");
        }
      });
      return [wrong.length === 0, "box " + range(widths) + " in a " + wrap.clientWidth + "px wrapper: " + summary(wrong)];
    } },

    { ac: "AC-18", sizes: PHONES, run: async function (page) {
      openFirstRow(page);
      var wrap = boardWrap(page);
      var before = box(one(page, ".detail-box")).left;
      wrap.scrollLeft = wrap.scrollWidth;
      await wait(STEP_MS);
      var after = box(one(page, ".detail-box")).left;
      return [wrap.scrollLeft > 0 && Math.abs(after - before) <= TOLERANCE,
        "scrolled " + round(wrap.scrollLeft) + "px, box left " + round(before) + " then " + round(after) + "px"];
    } },

    { ac: "AC-19", sizes: [[640, 900], [1440, 900]], run: function (page) {
      openFirstRow(page);
      var wrong = [];
      var count = 0;
      function is(rule, node, property, wanted) {
        count += 1;
        var have = style(page, node)[property];
        if (have !== wanted) {
          wrong.push(rule + " " + property + " " + have);
        }
      }
      is("R9", one(page, ".detail-box table.components"), "minWidth", "0px");
      is("R12", page.doc.body, "paddingLeft", "24px");
      is("R13", one(page, "#chase td"), "paddingLeft", "16px");
      is("R14", one(page, "#chase tbody th"), "maxWidth", "none");
      is("R14", one(page, "#board thead th"), "whiteSpace", "nowrap");
      is("R15", one(page, "#board button.detail-button"), "paddingLeft", "16px");
      is("R16", one(page, "#board > .table-wrap > table"), "minWidth", "560px");
      is("R17", boardWrap(page), "containerType", "normal");
      is("R17", one(page, ".detail-box"), "position", "static");
      if (page.width >= 1200) {       // below it R11 sets the same 8px as R17
        is("R17", one(page, "#board tr.detail-row > td"), "paddingLeft", "16px");
      }
      return [wrong.length === 0, count + " properties: " + summary(wrong)];
    } }
  ];

  function wants(ac) {
    return config.criteria.indexOf(ac) !== -1;
  }

  async function measure(entry) {
    for (var s = 0; s < entry.sizes.length; s += 1) {
      var width = entry.sizes[s][0];
      var tall = entry.sizes[s][1];
      var page = null;
      try {
        page = await open("/index.html", width, tall);
        var outcome = await entry.run(page);
        record(entry.ac, page.viewport, outcome[0], outcome[1]);
      } catch (error) {
        record(entry.ac, width + "x" + tall, false, "error: " + error.message);
      } finally {
        if (page) {
          page.frame.remove();
        }
      }
    }
  }

  /* AC-20: the page before the polish (/base.html) and the page under test show the same words. */
  async function compare(width, tall) {
    var viewport = width + "x" + tall;
    try {
      var taken = [];
      var paths = ["/base.html", "/index.html"];
      for (var i = 0; i < paths.length; i += 1) {
        var page = await open(paths[i], width, tall);
        taken.push(snapshots(page));
        page.frame.remove();
      }
      var before = taken[0];
      var after = taken[1];
      var wrong = [];
      if (before.length !== after.length) {
        wrong.push(before.length + " views before, " + after.length + " after");
      }
      var total = 0;
      for (var j = 0; j < Math.min(before.length, after.length); j += 1) {
        ["nodes", "inner"].forEach(function (kind) {
          if (before[j][1][kind] !== after[j][1][kind]) {
            wrong.push(before[j][0] + " " + kind + " " + firstDifference(before[j][1][kind], after[j][1][kind]));
          }
        });
        total += after[j][1].nodes.split(" ").length;
        if (after[j][1].nodes.split(" ").length < 20) {
          wrong.push(after[j][0] + ": almost no text");
        }
      }
      record("AC-20", viewport, wrong.length === 0, after.length + " views, " + total + " words: " + summary(wrong));
    } catch (error) {
      record("AC-20", viewport, false, "error: " + error.message);
    }
  }

  for (var i = 0; i < MEASURES.length; i += 1) {
    if (wants(MEASURES[i].ac)) {
      await measure(MEASURES[i]);
    }
  }
  if (wants("AC-20")) {
    await compare(1440, 900);
    await compare(375, 812);
  }
  write(true);
}());
