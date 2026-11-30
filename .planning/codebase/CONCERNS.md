---
last_mapped_commit: c9333b457eb2c95c0b068a7d8b9735850e7907a9
last_mapped_at: 2026-11-30
---
# Concerns

**Analysis Date:** 2026-11-30

## Schedule risk (highest)
- Today is 2026-11-30; coding starts 12-07, MVP 12-13, freeze 12-14, last commit 12-20 23:59 ET. Phase 1 (SCO spike) has no code yet and gates everything (issue fields, data-model API).
- Open questions to organizers (bonus points, extending dataset, replay accepted, "today" = 12-11, Workbench, LLM) were unanswered at 11-30.

## Unverified assumptions
- `scripts/remap_dataset.py` maps headers by hand. Columns left unmapped (e.g. `lineNumber`, `Value`, `Status` on order lines; `Quantity`/`ProductId` on BOM and inventory; `Type` on suppliers/customers/carriers) are assumed to already match `SC_Data`. Not verified against the live schema in this pass.
- `products.csv` has `ImageUrl` containing `USD` in the sample row (dropped by the script, so harmless but suspicious data).
- Script default output goes under `sco-workbench/SampleData/...`, which conflicts in spirit with "never edit files inside sco-workbench" (the dir is gitignored; consider an output dir outside it).

## Repo hygiene
- `README.md` is still the contest template; must be rewritten (tagline, identical TL;DR, "For judges: two minutes", criteria→evidence table, Bonus Table).
- `.planning/config.json` `claude_md_path` points to `./.claude/CLAUDE.md`, which does not exist (real file is `./CLAUDE.md`).
- `.planning/` is not yet committed; `commit_docs` is true so GSD will commit it.
- Brief (`docs/contest-brief.md`) is PT-BR; keep it internal.

## Domain risks from the brief
- No humidity or zone data exists; all of it is synthetic and must be declared.
- Open-Meteo free tier is non-commercial; the online demo must mention it. VPS sizing pending.
- Open decision: how long below threshold before an issue closes ("a definir", decision 4). Do not invent it.
- Candy Canes: 70 units vs minimum 700, so Peppermint Lovers Basket is capped at 35 baskets.
- Passwords expire in fresh `external/dur`; bootstrap must include the unexpire step. `sco-ce-setup/external` needs owner `51773:51773` on Linux.
- Embedded Python scope must stay limited to the index calculation.

## Security
- Default creds `superuser/SYS` are fine locally but the public demo needs a read-only user; no secrets are in the repo.
