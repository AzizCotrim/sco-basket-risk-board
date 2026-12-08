/* Harness of scripts/briefing_layout_check.py: loads the briefing in one iframe per viewport, measures the
   criteria of 06-UI-SPEC.md and writes the results as JSON into #result. window.LAYOUT_CONFIG holds the
   preview state and the criteria to measure. Plain browser JavaScript, no library. */
(async function () {
  "use strict";

  var LIMIT_MS = 10000;
  var STEP_MS = 50;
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
        return { frame: frame, win: win, doc: win.document, viewport: width + "x" + height };
      }
    }
    frame.remove();
    throw new Error(path + " did not render at " + width + "x" + height + " within " + LIMIT_MS + " ms");
  }

  function height(page, selector) {
    return page.doc.querySelector(selector).getBoundingClientRect().height;
  }

  function wants(ac) {
    return config.criteria.indexOf(ac) !== -1;
  }

  function round(n) {
    return Math.round(n * 10) / 10;
  }

  /* Each measure runs on its own fresh load, so what one clicks cannot change what the next one sees. */
  var MEASURES = [
    { ac: "AC-1", sizes: [[1440, 900]], run: function (page) {
      var cards = height(page, "#cards");
      return [cards <= 560, "cards height " + round(cards) + "px, limit 560px"];
    } },
    { ac: "AC-4", sizes: [[1440, 900]], run: function (page) {
      var issues = height(page, "#card-issues");
      var expiring = height(page, "#card-expiring");
      return [issues < expiring, "open issues card " + round(issues) + "px, expiring card " + round(expiring) + "px"];
    } }
  ];

  async function measure(one) {
    for (var s = 0; s < one.sizes.length; s += 1) {
      var width = one.sizes[s][0];
      var tall = one.sizes[s][1];
      var page = null;
      try {
        page = await open("/index.html", width, tall);
        var outcome = one.run(page);
        record(one.ac, page.viewport, outcome[0], outcome[1]);
      } catch (error) {
        record(one.ac, width + "x" + tall, false, "error: " + error.message);
      } finally {
        if (page) {
          page.frame.remove();
        }
      }
    }
  }

  for (var i = 0; i < MEASURES.length; i += 1) {
    if (wants(MEASURES[i].ac)) {
      await measure(MEASURES[i]);
    }
  }
  write(true);
}());
