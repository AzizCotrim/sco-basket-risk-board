---
last_mapped_commit: c9333b457eb2c95c0b068a7d8b9735850e7907a9
last_mapped_at: 2026-11-30
---
# Conventions

**Analysis Date:** 2026-11-30
**Source:** `CLAUDE.md` (authoritative) plus the style of the one existing code file, `scripts/remap_dataset.py`.

## Rules from CLAUDE.md
- ObjectScript package `BasketRisk`; sources in `src/`, one `.cls` per class, path mirrors package.
- Interop naming `.Service` / `.Process` / `.Operation`.
- English for code, comments, README, commits. Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`), one logical change per commit.
- Parameterized SQL only; business rules in Process/service classes, not the REST layer.
- Embedded Python only for the RH index; everything else ObjectScript.
- Never edit `dataset/`, `sco-ce-setup/`, `sco-workbench/`.
- Compile after every class change and read the output before reporting success.
- Read the relevant SCO skill before touching issues/KPIs/cubes/data model/production; if still unknown, ask.
- All new data is synthetic and must be declared in the README. Nothing may need an API key.

## Observed in `scripts/remap_dataset.py`
- Module docstring with usage; type hints; constants in upper case dicts (`HEADER_MAP`, `VALUE_FIXES`); `None` value means "drop column".
- Reads with `utf-8-sig`, writes `utf-8`; prints one status line per file (`ok` / `skip`).
- Exits with the docstring when arguments are wrong.

## Observed in git history
Messages so far: `chore:`, `docs:`, plus an early non-conventional "updated README". The brief says "fix/chore/add"; CLAUDE.md says Conventional Commits, which wins.

## Open question
`docs/contest-brief.md` is written in PT-BR while the repo language rule is English. Fine for a planning doc, but not for README/code.
