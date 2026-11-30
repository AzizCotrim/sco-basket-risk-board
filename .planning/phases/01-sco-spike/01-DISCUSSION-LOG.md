# Phase 1: SCO Spike - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-30
**Phase:** 1-SCO Spike
**Areas discussed:** Issue lifecycle, Remap verification (SPK-03), Extra probes (Embedded Python and BOM join only)

Areas offered but not selected: "Onde o spike vive" (notes vs `src/`). It was settled indirectly through the remap question (D-09). Extra probe (c), counting expired and near-expiry lots, was explicitly excluded by the author.

---

## Issue lifecycle

| Option | Description | Selected |
|--------|-------------|----------|
| Official SCO API first | Use `SC.Core.Util.IssueUtil` / `IssueApiImpl`; fall back to direct `SC.Data.Issue` only if needed | ✓ |
| Write directly to SC.Data.Issue | Simple, but may skip cube and UI side effects | |
| Test both and compare | More complete, costs spike time | |

**User's choice:** Official SCO API first.

| Option | Description | Selected |
|--------|-------------|----------|
| Mark and delete at the end | Fixed marker, `Issue` back to 0 rows | ✓ |
| Leave closed | Keep rows, filter by marker | |
| Depends on the API | Delete if possible, else leave closed | |

**User's choice:** Mark and delete at the end.

| Option | Description | Selected |
|--------|-------------|----------|
| Table of all 21 fields | Who fills, value used, accepted values, SCO behavior | ✓ |
| Only fields Phase 2 will use | Shorter | |

**User's choice:** Table of all 21 fields. Severity mapping stays for Phase 2.

| Option | Description | Selected |
|--------|-------------|----------|
| Realistic impact payload | Dozens of lots/baskets/orders in the test issue | ✓ |
| Short text only | Prove create/update/close only | |

**User's choice:** Realistic payload (asked after choosing "more questions").

---

## Remap verification (SPK-03)

| Option | Description | Selected |
|--------|-------------|----------|
| Verify, fix the map, re-verify | Verifier plus `HEADER_MAP` fix | ✓ |
| Verify and report only | Fixes become later tasks | |
| Fix only what blocks Phase 2 | Prioritize used tables | |

**User's choice:** Verify, fix the map, re-verify.

| Option | Description | Selected |
|--------|-------------|----------|
| Work on files, commit scripts from 12-07 | Notes now, code commits after coding opens | ✓ |
| Commit now | Treat scripts as data prep | |
| Notes only, no new scripts | Ad-hoc queries, fixes listed for 12-07 | |

**User's choice:** Work on files, no commit until 12-07 (unless organizers allow).

| Option | Description | Selected |
|--------|-------------|----------|
| Every drop explicit and justified | Unlisted unmapped header fails the verifier | ✓ |
| No drops allowed | Stricter, likely impossible for ImageUrl | |

**User's choice:** Every drop explicit and justified.

| Option | Description | Selected |
|--------|-------------|----------|
| Non-empty counts per column | Catches empty or shifted columns | ✓ |
| Rows and columns only | Minimum | |
| Row-by-row sample | Most thorough | |

**User's choice:** Non-empty counts per column.

| Option | Description | Selected |
|--------|-------------|----------|
| Reload allowed; output to repo `build/` | Never write into `sco-workbench/` | ✓ |
| Reload; keep output in `sco-workbench/SampleData` | Current flow, breaks CLAUDE.md rule | |
| Do not reload | Report only | |

**User's choice:** Reload allowed, output to a gitignored directory in the repo (asked after choosing "more questions").

---

## Extra probes

| Option | Description | Selected |
|--------|-------------|----------|
| Prove it runs only | Minimal call, no `Risk.cls` | ✓ |
| Prove it runs and compile a stub .cls | Validates build flow | |

**User's choice:** Prove it runs only.

| Option | Description | Selected |
|--------|-------------|----------|
| Integrity report | SQL facts on BOM ↔ inventory join | ✓ |
| Report plus Candy Canes 70/2 = 35 | Touches `packable` logic | |

**User's choice:** Integrity report.

---

## Claude's Discretion

- Which `SC.Data.Issue` field holds the spike marker.
- Verifier format and notes file format.
- How ObjectScript snippets are run, as long as the commands are reproducible in the notes.

## Deferred Ideas

- Severity mapping, zone identifier field and issue-close timing: Phase 2.
- Counting expired / near-expiry lots: Phase 4.
- `packable` and the 35-basket check: Phase 4.
- Clean-clone bootstrap: Phase 6.
- Compiling a `[Language = python]` class via `LoadDir`: Phase 2's first task.
