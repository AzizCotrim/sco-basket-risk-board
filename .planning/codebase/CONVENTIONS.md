---
last_mapped_commit: a0272bcd269124ef10195c72333246ee118aa53f
last_mapped_at: 2026-11-30
---
# Coding Conventions

**Analysis Date:** 2026-11-30

**State:** The repo is early-stage. The only code file is `scripts/remap_dataset.py` (Python). No `src/` tree exists yet, so ObjectScript conventions below are **planned** (from `CLAUDE.md`), not observed. Items are marked *(existing)* or *(planned)*.

## Authoritative Rules

Source: `CLAUDE.md` (project root). These override anything inferred from code.

- ObjectScript package `BasketRisk`; sources in `src/`, one `.cls` per class, path mirrors package *(planned)*.
- Interop naming: `.Service` / `.Process` / `.Operation` suffixes *(planned)*.
- Zone RH index in Embedded Python (`BasketRisk.Humidity.Risk`); everything else ObjectScript *(planned)*.
- Business rules live in Process / service classes, not in the REST layer *(planned)*.
- Parameterized SQL only; no string concatenation with input *(planned)*.
- English for code, comments, README and commit messages.
- Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`), one logical change per commit.
- Never edit `dataset/`, `sco-ce-setup/` or `sco-workbench/`. Our code lives at the repo root.
- Compile after every ObjectScript class change and read the output; never report success without it.
- Never invent or change thresholds, durations, zone factors, soft-product lists or KPI definitions. If `docs/contest-brief.md` or a phase CONTEXT.md does not answer it, ask the author.
- All new data is synthetic and must be declared in the README; nothing may need an API key.

## Naming Patterns

**Files:**
- Python script names: `snake_case.py` *(existing)*: `scripts/remap_dataset.py`.
- Dataset files: `camelCase.csv` or lowercase names, as shipped in `dataset/` (e.g. `productInventory.csv`, `BOM.csv`). Do not rename them; `dataset/` is read-only.
- Docs: `kebab-case.md` under `docs/` *(existing)*: `docs/contest-brief.md`. Root docs and planning docs use `UPPERCASE.md` (`CLAUDE.md`, `README.md`, `.planning/codebase/*.md`).
- ObjectScript classes: one class per file, path mirrors package, e.g. `src/BasketRisk/Humidity/Service.cls` for `BasketRisk.Humidity.Service` *(planned)*. Class suffixes `.Service`, `.Process`, `.Operation`, `.API` *(planned)*.

**Python functions and variables:**
- `snake_case` for functions and locals: `remap_file`, `order_line`, `shipment_line`, `old_headers`, `new_headers`, `kept` *(existing)*.
- Module-level constants `UPPER_SNAKE_CASE`: `SHIPMENT`, `ORDER`, `HEADER_MAP`, `VALUE_FIXES` *(existing)*.
- Type hints on function signatures, `pathlib.Path` for paths *(existing)*: `def remap_file(src: Path, dst_dir: Path) -> None:`.

**ObjectScript (planned):**
- Classes: `BasketRisk.<Area>.<Role>` PascalCase segments, e.g. `BasketRisk.Humidity.Service`, `BasketRisk.Issue.Operation`, `BasketRisk.API.Lots`.
- Methods: PascalCase, e.g. `Process`, `OnProcessInput`, `GetNextLot`.
- Properties and parameters: PascalCase.
- Local variables: lowercase-first (`tZone`, `pItem` style for args) is common in InterSystems code; pick one scheme and keep it consistent within a class. Decision needed from author if they want a specific prefix scheme.

**Data columns:** SC_Data column names are camelCase (`originLocationId`, `actualShipDate`, `quantityShipped`). The `remap_dataset.py` mapping is the reference for the target names.

## Code Style

**Python (existing `scripts/remap_dataset.py`):**
- 4-space indentation, double-quoted strings, trailing commas in multi-line literals.
- Module docstring at top with a `Usage:` block; the same docstring is printed on bad arguments via `sys.exit(__doc__)`.
- Shebang `#!/usr/bin/env python3` on executable scripts.
- Standard library only (`csv`, `sys`, `pathlib`). Keep scripts dependency-free.
- Small helper functions return dicts for mappings; large mapping tables are declared as module constants with inline comments explaining why (e.g. `# SC_Data.BOM.isAlternate is a BIT column`, `# None drops the column`).
- Read CSVs with `encoding="utf-8-sig"` (strips BOM) and `newline=""`; write with `encoding="utf-8"` and `newline=""`.
- Reporting via `print()` with fixed-width status prefixes (`ok     `, `skip   `).
- Entry guard: `if __name__ == "__main__": main()`.

**Formatting / linting:**
- No formatter or linter configured in the repo (no `pyproject.toml`, `.flake8`, `ruff.toml`, `.editorconfig`, `.prettierrc`).
- `.vscode/settings.json` only hides `sco-ce-setup/external/**`, `sco-workbench/**` from watchers and search. It sets no formatter.
- Recommended for new Python: match the existing style (PEP 8, 4 spaces, lines roughly ≤100 chars as in `remap_dataset.py`).

**ObjectScript (planned):**
- Compile with `$system.OBJ.LoadDir("/tmp/src","ck",.err,1)` inside the container (see `CLAUDE.md`).
- Use `Set`/`Quit`/`Return` keywords in full rather than abbreviations.

## Import Organization

**Python:**
1. Standard library imports only, one per line (`import csv`, `import sys`, `from pathlib import Path`).
2. No path aliases.

**ObjectScript:**
- Imports are `Include` macros and `Import` statements at class top, if needed *(planned)*.

## Error Handling

**Python (existing):**
- Input validation at entry: wrong argument count calls `sys.exit(__doc__)` (prints usage, exits non-zero).
- Unmapped input files are skipped with a message, not an exception: `skip   {name}: no mapping defined`.
- Missing values are coerced to empty string: `value = row.get(old) or ""`.
- No broad `try/except`. Let I/O errors surface.

**ObjectScript (planned):**
- Return `%Status` from every method that can fail; check with `$$$ISERR` / `$$$ThrowOnError` and `$$$ThrowStatus`.
- Interop Process classes report errors via `Quit $$$ERROR(...)`; do not swallow errors in the REST layer.
- Log via `$$$LOGERROR` / `$$$LOGWARNING` (Ensemble logging) inside productions.

## Logging

**Python (existing):** `print()` only, to stdout, one line per processed file with a count.

**ObjectScript (planned):** Interop logging macros (`$$$LOGINFO`, `$$$LOGWARNING`, `$$$LOGERROR`), not `Write`, inside productions.

## Comments

**When to comment:**
- Explain *why* for non-obvious mappings or data quirks (see the `VALUE_FIXES` comment in `scripts/remap_dataset.py`).
- Avoid restating the code.

**Docstrings:**
- Python: module-level docstring with purpose and usage (existing). Function docstrings are not used yet; add one when a function is not obvious.
- ObjectScript (planned): `/// ` class and method descriptions on each public method (SCO and Interop Workbench rely on them for docs).

## Function Design

**Size:** Small helpers. `remap_file` is the largest function at about 30 lines; keep new functions in that range.

**Parameters:** Explicit positional arguments with type hints (Python). Paths are `Path` objects, not strings.

**Return values:** Python functions return `None` for side-effect functions (`remap_file`, `main`). ObjectScript returns `%Status` (planned).

## Module Design

**Scripts:** One script per concern, runnable as `python3 scripts/<name>.py <args>`. No package `__init__.py` yet.

**Exports:** ObjectScript: one public class per file (planned).

**Barrel files:** Not applicable.

## Data and SQL

- Parameterized SQL only: `%SQL.Statement` `%Prepare` with `?` placeholders and `%Execute(args...)` (planned). No `_"..."_` concatenation of user input.
- `SC_Data.*` columns are the source of truth for names; the `remap_dataset.py` mapping documents the translation from contest headers.

---

*Convention analysis: 2026-11-30*
