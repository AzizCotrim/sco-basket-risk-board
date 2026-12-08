# Humidity evaluation

Ten humidity scenarios, 37 simulated hours, each with its expected result committed before the code that
runs them existed. Every hour goes through the interoperability production down to an SCO issue and is
checked by SQL.

**Result of the recorded run: 10 of 10 scenarios and 37 of 37 hours as expected.**

## What is tested

The rule of the humidity event, with the thresholds and durations the app uses: alert at 50% relative
humidity or more, critical at 60% or more, two consecutive hours to open, to raise and to close. A value
equal to a threshold counts. Each scenario is one sentence of the author (decision D-13):

- S01: Several hours just below 50% -> no issue
- S02: A single hour at 50% or more -> no issue
- S03: 2 hours at exactly 50% -> opens as alert
- S04: Jump straight to 60% or more for 2 hours -> opens directly as critical
- S05: In alert, 2 hours at 60% or more -> the same issue rises to critical
- S06: In alert, a single hour at 60% or more -> stays alert
- S07: In critical, drop to between 50% and 60% -> lowers to alert at once
- S08: In critical, 1 hour below 50% -> stays critical
- S09: 2 hours below 50% -> closes
- S10: After closing, 2 hours high again -> the same issue reopens

The inputs are **synthetic**: outdoor dew points chosen for the Dock zone (zone temperature 14 C, base dew
point 5 C, draft factor 0.8), not weather observations. The values are 3.0 (48.83% in the zone),
3.419842062572079 (exactly 50%), 6.0 (57.74%), 6.694246219560152 (exactly 60%) and 7.0 (61.02%).

## The expected results came first

[`data/humidity-scenarios.json`](../data/humidity-scenarios.json) holds, for every hour, the input, the
expected relative humidity, level, action, issue status and issue count. It was written by
[`scripts/eval_oracle.py`](../scripts/eval_oracle.py) from a Python copy of the rule that is separate from
the ObjectScript one, approved by the author and committed alone in `41cc2f7`, before the runner was written.
The file has not changed since: `git log -- data/humidity-scenarios.json` shows that one commit.

## How a scenario runs

[`scripts/run_eval.sh`](../scripts/run_eval.sh) adds three temporary items to the running SCO production:

- `EvalTest.Humidity.Service`, which sends one `BasketRisk.Humidity.Sample` per simulated hour and waits
  for the answer;
- `EvalTest.Humidity.Process`, the real `BasketRisk.Humidity.Process` with its settings 50, 60, 2 and 2,
  reading the zone constants of the answer key and keeping its state under `EVAL-DOCK`;
- `EvalTest.Issue.Operation`, the real `BasketRisk.Issue.Operation`, writing issues for the Dock zone
  under its own uid prefix `BasketRisk-test-eval-`.

Each scenario starts with a reset limited to that prefix and that state. After every hour the runner
compares with the key:

- the number of evaluation issues in `SC_Data.Issue`, their status, severity and urgency (alert 2/2,
  critical 3/3);
- that the issue is still the same row (uid, row id and creation time) as earlier in the scenario;
- the action the Operation item received (open, raise, lower, close or none);
- the relative humidity the Process saved, within 1e-9.

At the end, also after a failed run, it removes the three items, the evaluation issues and the state row,
and checks that none is left. The real hosts, zone states and humidity issues are not part of the run.

## What this evaluation does not cover

- The weather Service: fetching, the replay cursor and the live mode.
- The sensor readings, the lot to zone link check and the other three zones.
- The text of the issue, and which lots, baskets and orders it lists.

The recorded replay and its impact lists are compared with their own answer keys by
`scripts/check_humidity.sh`.

## Recorded run

- Run: 2026-12-08 20:55 UTC
- Code: commit `09caae1`
- Answer key: commit `41cc2f7`
- Instance: a fresh disposable instance installed from a clone of that commit with `docker compose up -d
  --wait` and `bash scripts/bootstrap.sh` (`BOOTSTRAP-OK`, 401 s), under its own compose project and ports
  (container `basket-risk-eval-sco-1`), on the author's machine
- Last line: `RUN-EVAL-OK scenarios=10 hours=37`
- After the run, on the same instance: the humidity issues were identical to the ones read before it, and
  the humidity, lot and briefing checks passed

"Row" is the row id of the issue in `SC_Data.Issue`: the same number within a scenario means the same
issue. The dew point column is rounded to three decimals.

| Scenario | D-13 sentence | Hour | Outdoor dew point (C) | Zone RH (%) | Expected | Observed | Result |
|---|---|---|---|---|---|---|---|
| S01 | Several hours just below 50% -> no issue | 1 | 3.0 | 48.83 | no issue, action none | no issue, action none | pass |
| S01 | Several hours just below 50% -> no issue | 2 | 3.0 | 48.83 | no issue, action none | no issue, action none | pass |
| S01 | Several hours just below 50% -> no issue | 3 | 3.0 | 48.83 | no issue, action none | no issue, action none | pass |
| S01 | Several hours just below 50% -> no issue | 4 | 3.0 | 48.83 | no issue, action none | no issue, action none | pass |
| S02 | A single hour at 50% or more -> no issue | 1 | 3.0 | 48.83 | no issue, action none | no issue, action none | pass |
| S02 | A single hour at 50% or more -> no issue | 2 | 3.42 | 50.00 | no issue, action none | no issue, action none | pass |
| S02 | A single hour at 50% or more -> no issue | 3 | 3.0 | 48.83 | no issue, action none | no issue, action none | pass |
| S02 | A single hour at 50% or more -> no issue | 4 | 3.0 | 48.83 | no issue, action none | no issue, action none | pass |
| S03 | 2 hours at exactly 50% -> opens as alert | 1 | 3.42 | 50.00 | no issue, action none | no issue, action none | pass |
| S03 | 2 hours at exactly 50% -> opens as alert | 2 | 3.42 | 50.00 | 1 issue, open, alert 2/2, action open | 1 issue, open, alert 2/2, row 4, action open | pass |
| S04 | Jump straight to 60% or more for 2 hours -> opens directly as critical | 1 | 7.0 | 61.02 | no issue, action none | no issue, action none | pass |
| S04 | Jump straight to 60% or more for 2 hours -> opens directly as critical | 2 | 7.0 | 61.02 | 1 issue, open, critical 3/3, action open | 1 issue, open, critical 3/3, row 5, action open | pass |
| S05 | In alert, 2 hours at 60% or more -> the same issue rises to critical | 1 | 6.0 | 57.74 | no issue, action none | no issue, action none | pass |
| S05 | In alert, 2 hours at 60% or more -> the same issue rises to critical | 2 | 6.0 | 57.74 | 1 issue, open, alert 2/2, action open | 1 issue, open, alert 2/2, row 6, action open | pass |
| S05 | In alert, 2 hours at 60% or more -> the same issue rises to critical | 3 | 6.694 | 60.00 | 1 issue, open, alert 2/2, action none | 1 issue, open, alert 2/2, row 6, action none | pass |
| S05 | In alert, 2 hours at 60% or more -> the same issue rises to critical | 4 | 6.694 | 60.00 | 1 issue, open, critical 3/3, action raise | 1 issue, open, critical 3/3, row 6, action raise | pass |
| S06 | In alert, a single hour at 60% or more -> stays alert | 1 | 6.0 | 57.74 | no issue, action none | no issue, action none | pass |
| S06 | In alert, a single hour at 60% or more -> stays alert | 2 | 6.0 | 57.74 | 1 issue, open, alert 2/2, action open | 1 issue, open, alert 2/2, row 7, action open | pass |
| S06 | In alert, a single hour at 60% or more -> stays alert | 3 | 7.0 | 61.02 | 1 issue, open, alert 2/2, action none | 1 issue, open, alert 2/2, row 7, action none | pass |
| S06 | In alert, a single hour at 60% or more -> stays alert | 4 | 6.0 | 57.74 | 1 issue, open, alert 2/2, action none | 1 issue, open, alert 2/2, row 7, action none | pass |
| S07 | In critical, drop to between 50% and 60% -> lowers to alert at once | 1 | 7.0 | 61.02 | no issue, action none | no issue, action none | pass |
| S07 | In critical, drop to between 50% and 60% -> lowers to alert at once | 2 | 7.0 | 61.02 | 1 issue, open, critical 3/3, action open | 1 issue, open, critical 3/3, row 8, action open | pass |
| S07 | In critical, drop to between 50% and 60% -> lowers to alert at once | 3 | 6.0 | 57.74 | 1 issue, open, alert 2/2, action lower | 1 issue, open, alert 2/2, row 8, action lower | pass |
| S08 | In critical, 1 hour below 50% -> stays critical | 1 | 7.0 | 61.02 | no issue, action none | no issue, action none | pass |
| S08 | In critical, 1 hour below 50% -> stays critical | 2 | 7.0 | 61.02 | 1 issue, open, critical 3/3, action open | 1 issue, open, critical 3/3, row 9, action open | pass |
| S08 | In critical, 1 hour below 50% -> stays critical | 3 | 3.0 | 48.83 | 1 issue, open, critical 3/3, action none | 1 issue, open, critical 3/3, row 9, action none | pass |
| S08 | In critical, 1 hour below 50% -> stays critical | 4 | 7.0 | 61.02 | 1 issue, open, critical 3/3, action none | 1 issue, open, critical 3/3, row 9, action none | pass |
| S09 | 2 hours below 50% -> closes | 1 | 6.0 | 57.74 | no issue, action none | no issue, action none | pass |
| S09 | 2 hours below 50% -> closes | 2 | 6.0 | 57.74 | 1 issue, open, alert 2/2, action open | 1 issue, open, alert 2/2, row 10, action open | pass |
| S09 | 2 hours below 50% -> closes | 3 | 3.0 | 48.83 | 1 issue, open, alert 2/2, action none | 1 issue, open, alert 2/2, row 10, action none | pass |
| S09 | 2 hours below 50% -> closes | 4 | 3.0 | 48.83 | 1 issue, closed, action close | 1 issue, closed, row 10, action close | pass |
| S10 | After closing, 2 hours high again -> the same issue reopens | 1 | 6.0 | 57.74 | no issue, action none | no issue, action none | pass |
| S10 | After closing, 2 hours high again -> the same issue reopens | 2 | 6.0 | 57.74 | 1 issue, open, alert 2/2, action open | 1 issue, open, alert 2/2, row 11, action open | pass |
| S10 | After closing, 2 hours high again -> the same issue reopens | 3 | 3.0 | 48.83 | 1 issue, open, alert 2/2, action none | 1 issue, open, alert 2/2, row 11, action none | pass |
| S10 | After closing, 2 hours high again -> the same issue reopens | 4 | 3.0 | 48.83 | 1 issue, closed, action close | 1 issue, closed, row 11, action close | pass |
| S10 | After closing, 2 hours high again -> the same issue reopens | 5 | 6.0 | 57.74 | 1 issue, closed, action none | 1 issue, closed, row 11, action none | pass |
| S10 | After closing, 2 hours high again -> the same issue reopens | 6 | 6.0 | 57.74 | 1 issue, open, alert 2/2, action open | 1 issue, open, alert 2/2, row 11, action open | pass |

## Run it yourself

After the three install commands of the README, from the repository root (needs `python3` and the git
clone, because the runner looks for the commit of the answer key):

```bash
SCO_CONTAINER=basket-risk-board-sco-1 bash scripts/run_eval.sh
```

`--only S05` runs one scenario and `--markdown build/eval/results.md` writes the table above.

While it runs, the briefing counts the evaluation issue as one more open issue. The runner refuses to run,
and changes nothing, on a demo instance (a compose project with a `caddy` service), on the development
stack of the contest template (`sco-ce-setup`), without `SCO_CONTAINER`, and when the answer key is not
committed or differs from its commit. It is not meant for a public instance.
