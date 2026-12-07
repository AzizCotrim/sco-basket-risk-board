# Phase 6: Packaging and Demo - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md.

**Date:** 2026-12-07
**Areas discussed:** Install and IPM, Online demo, README and evaluation, Deferred items

## Install and IPM

| Question | Options | Choice |
|---|---|---|
| Board state after install | Ready when setup ends / Replay still running / Current 30 s pace | Ready when setup ends |
| SCO Workbench | Optional / Always installed / Not mentioned | Optional locally, not in the online demo (the author first asked whether the mandatory demo changes this, then accepted the recommendation) |
| IPM scope | App components / Classes only / Single installer | App components |
| Platforms | Linux+WSL2 / also Windows / also macOS | Linux and WSL2 |
| Clean-clone test | Local, keeping data / Server only / Both | Local, keeping data |

## Online demo

| Question | Options | Choice |
|---|---|---|
| Host | VPS / Developer Cloud / Already have | Free text: "I already have the Hostinger VPS and the domain azizcotrim.tech, only the SSH key configured" |
| Address | sco. / basket. / apex | sco.azizcotrim.tech |
| Server size | 8 GB+ / 4 GB / verify | Free text: "Hostinger KVM 2" |
| Exposure | Briefing and API / also Portal | Briefing and API |
| State | Frozen / Loop / Live | Frozen for now, loop later once everything is ready |
| Timing | Early / Last | Free text: touch Hostinger as little as possible, but test a lot |
| Deploy | Script run by Claude / run by author / only at the end | Script run by Claude with approval; HTTPS must be free |

## README and evaluation

| Question | Options | Choice |
|---|---|---|
| 10 humidity scenarios | Approved / Change | Approved |
| How to run them | Controlled sequences / Replay excerpts | Controlled sequences |
| README shape | Short + docs/ / Single file | Short + docs/ |
| Tagline, TL;DR, script | Claude proposes / Author writes | Claude proposes, author approves |
| Publication | Author / Author with browser help | Author |

## Deferred items

| Question | Options | Choice |
|---|---|---|
| Briefing polish (multi) | Cards to board / Small visual fixes / Below 640px / Screen reader | First three |
| Power BI | Open and retake / also format | Open and retake |
| Undecided limits | Document / Fix code | Document |

## Claude's Discretion

Dataset load method, setup replay pace, user creation, reverse proxy, pinned commit, `docs/` layout.

## Deferred Ideas

Replay loop on the demo; screen reader test; Community Idea and bug report status.
