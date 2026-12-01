# SPK-03: Remap verification against the live SC_Data schema

Date of run: 2026-12-01 (container `sco-ce-setup-sco-1`, namespace `SC`). Plan 01-04, requirement SPK-03, decisions D-05, D-06, D-07.

## Verifier

`build/spike/verify_dataset.py` (gitignored, stdlib only) compares three things for all 17 CSV files:

1. The raw headers in `dataset/`, the remapped headers in the output folder and the real `SC_Data` columns read from `INFORMATION_SCHEMA.COLUMNS` (`build/spike/schema-dump.cos`, schema bound with `?`).
2. `HEADER_MAP` is imported from `scripts/remap_dataset.py` with `importlib.util.spec_from_file_location` (never a copy). The raw headers it maps to `None` must equal the `DROPS` list in the verifier (`DROPS-MISMATCH` otherwise).
3. Unless `--headers-only` is given: row count per table and the non-empty count of every matched column, from one generated `build/spike/out/verify-counts.cos` run through `run-cos.sh`. Table and column identifiers come only from the schema dump, double-quoted; CSV text is compared, never put into SQL.

Table resolution and header pairing follow the Workbench loader rules (table by normalized or singular file stem; first of UID / ID is the key and maps to `uid`; other headers match a column case-insensitively; `ID`, `recordCreatedTime`, `lastUpdatedTime` are never written).

Exit codes: 0 = `VERIFY-OK tables=N`; 1 = at least one `DROPS-MISMATCH`, `NO-TABLE`, `UNMAPPED`, `UNACCOUNTED`, `ROWDIFF` or `NONEMPTYDIFF` line (the last line is then `VERIFY-FAIL failures=N`); 2 = usage or runtime error (missing directory, `run-cos.sh` failure).

Commands (from the repo root):

```bash
python3 scripts/remap_dataset.py dataset build/sco-data/basketrisk
python3 build/spike/verify_dataset.py --headers-only build/sco-data/basketrisk
python3 build/spike/verify_dataset.py build/sco-data/basketrisk
python3 build/spike/verify_dataset.py dataset        # guard, must exit 1
```

Guard results (the verifier is able to fail):

- Raw `dataset/` headers: exit 1, 63 `UNMAPPED` lines (for example `BOM.csv` `bomid`), 195 failure lines in total. Log in `build/spike/out/verify-raw.log`.
- A copy of the remapped set with one `products.csv` brand cell emptied and the last `carriers.csv` row removed: exit 1 with `ROWDIFF Carrier 3 2`, four `NONEMPTYDIFF Carrier ...` lines and `NONEMPTYDIFF Product productBrand 8 7`. This shows that row counts and per-column non-empty counts are really compared.

## Result

Full run on `build/sco-data/basketrisk` (remap printed 17 `ok` lines; the schema dump returned 617 columns over 32 tables, 17 of which have a CSV). 138 CSV columns were compared by non-empty count, key column `uid` included. No `ROWDIFF`, `NONEMPTYDIFF`, `UNMAPPED`, `UNACCOUNTED`, `NO-TABLE` or `DROPS-MISMATCH` line.

| File | Table | CSV rows | DB rows | Headers matched |
|---|---|---|---|---|
| BOM.csv | BOM | 39 | 39 | 8/8 |
| carriers.csv | Carrier | 3 | 3 | 4/4 |
| customers.csv | Customer | 10 | 10 | 5/5 |
| demandPlan.csv | DemandPlan | 38 | 38 | 7/7 |
| inventoryThresholds.csv | InventoryThreshold | 24 | 24 | 5/5 |
| locations.csv | Location | 17 | 17 | 10/10 |
| productInventory.csv | ProductInventory | 120 | 120 | 6/6 |
| products.csv | Product | 24 | 24 | 6/6 |
| purchaseOrderLines.csv | PurchaseOrderLine | 2974 | 2974 | 9/9 |
| purchaseOrders.csv | PurchaseOrder | 1510 | 1510 | 9/9 |
| salesOrderLines.csv | SalesOrderLine | 7161 | 7161 | 9/9 |
| salesOrders.csv | SalesOrder | 3620 | 3620 | 11/11 |
| salesShipmentLines.csv | SalesShipmentLine | 6625 | 6625 | 9/9 |
| salesShipments.csv | SalesShipment | 4204 | 4204 | 13/13 |
| suppliers.csv | Supplier | 6 | 6 | 5/5 |
| supplyShipmentLines.csv | SupplyShipmentLine | 2786 | 2786 | 9/9 |
| supplyShipments.csv | SupplyShipment | 1777 | 1777 | 13/13 |

Last line of the full run and of `--headers-only`:

```
VERIFY-OK tables=17
```

The live tables hold the load made earlier in this project, so this result also confirms that the current `SC_Data` content equals the remapped CSVs.

## Drops list

Exactly two raw headers are dropped by `HEADER_MAP`. Every other raw header is renamed or kept and matches a real column.

| File | Raw header | Reason |
|---|---|---|
| `products.csv` | `ImageUrl` | All 24 values are `USD`. Looks like a shifted column (currency under an image header). `SC_Data.Product` has `costCurrency`, but mapping it there is the author's call and was not applied. |
| `salesOrders.csv` | `Type` | All 3620 values are `Sales`. `SC_Data.SalesOrder` has no type column. (`purchaseOrders.csv` has no `Type` column, so the shared `ORDER` map entry drops nothing there.) |

These two lines feed the README dataset-quality note later.

## HEADER_MAP changes

HEADER_MAP changed: no

`scripts/remap_dataset.py` is untouched (`git status` shows no change) and the live tables already equal the remapped CSVs. D-08 allows a wipe and reload only when a corrected map requires it; no corrected map exists, so 01-05 has no reason to wipe `SC_Data`. `dataset/` is unchanged.

## Loader facts

- Header pairing is case-insensitive; the first of `UID` / `ID` is the key and goes to column `uid`.
- The loader reports `ignoredHeaders` for headers it cannot pair, instead of failing the file; this is why unmapped raw headers lose data silently and a verifier is needed.
- A row whose `uid` already exists is skipped, never updated. Reloading over existing data does not correct values.
- `VALUE_FIXES` for `BOM.isAlternate` (`YES`/`NO` to `1`/`0`) is redundant for the loader but harmless.
- The live `CrunchCo Holiday Rush` sample set inside the Workbench still carries an `orderType` header that the loader ignores (RESEARCH A7).
- Many `SC_Data` columns never get a CSV value and stay NULL (for example `ProductInventory.lotNumber`); only the 138 columns above are filled.

## Open questions for the author

1. `ImageUrl` in `products.csv` holds `USD` in all 24 rows. Should it be mapped to `Product.costCurrency` instead of being dropped? It was not applied; the drop stays until the author decides.
2. `salesOrders.csv` `Type` (always `Sales`) has no destination column. Confirm that dropping it is acceptable.

## Load path

Date of run: 2026-11-30 (plan 01-05, D-08). The Workbench loader reads the remapped set from the repo-owned `build/sco-data` through a compose override kept outside `sco-workbench/`. Nothing inside the clone changed.

Override file `build/workbench.override.yml` (gitignored, D-09; the host path is absolute because a relative path would resolve against `sco-workbench/`):

```yaml
services:
  workbench:
    environment:
      SAMPLE_DATA_DIR: /sample-data
    volumes:
      - <repo>/build/sco-data:/sample-data:ro
```

Commands (from the repo root):

```bash
docker compose -f sco-workbench/docker-compose.yml -f build/workbench.override.yml up -d --no-build workbench
bash build/spike/load-sample-data.sh        # fetches the token from /config.json per run, never prints or stores it
python3 build/spike/verify_dataset.py build/sco-data/basketrisk
```

Which way worked: the first way (compose override). The fallback (`docker cp` into the container) was not needed.

Observations after the recreate (`docker ps`, `docker volume ls`, `docker inspect`; `docker compose config` was not used because it renders `.env` values):

- Compose project name stayed `sco-workbench`; the volume `sco-workbench_workbench-data` was reused (RESEARCH A9 confirmed).
- The container mounts that volume at `/data` read-write and `<repo>/build/sco-data` at `/sample-data` with `rw=false`.
- The `basketrisk` folder was listed by `GET /api/sample-data/folders` with no restart beyond the recreate. The only folder listed is `basketrisk`: with `SAMPLE_DATA_DIR` set, the image's built-in `CrunchCo Holiday Rush` set is no longer offered (it is still in the clone at `sco-workbench/SampleData/` and in the container image).

Gate output (`build/spike/out/load-sample-data.log`, last line `LOAD-OK`):

```
folders HTTP 200
@@FOLDERS basketrisk
load HTTP 200
@@LOAD file=carriers.csv table=Carrier rows=0 skippedRows=3 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=locations.csv table=Location rows=0 skippedRows=17 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=customers.csv table=Customer rows=0 skippedRows=10 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=products.csv table=Product rows=0 skippedRows=24 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=BOM.csv table=BOM rows=0 skippedRows=39 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=demandPlan.csv table=DemandPlan rows=0 skippedRows=38 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=inventoryThresholds.csv table=InventoryThreshold rows=0 skippedRows=24 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=productInventory.csv table=ProductInventory rows=0 skippedRows=120 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=salesOrders.csv table=SalesOrder rows=0 skippedRows=3620 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=salesOrderLines.csv table=SalesOrderLine rows=0 skippedRows=7161 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=salesShipments.csv table=SalesShipment rows=0 skippedRows=4204 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=salesShipmentLines.csv table=SalesShipmentLine rows=0 skippedRows=6625 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=suppliers.csv table=Supplier rows=0 skippedRows=6 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=purchaseOrders.csv table=PurchaseOrder rows=0 skippedRows=1510 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=purchaseOrderLines.csv table=PurchaseOrderLine rows=0 skippedRows=2974 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=supplyShipments.csv table=SupplyShipment rows=0 skippedRows=1777 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD file=supplyShipmentLines.csv table=SupplyShipmentLine rows=0 skippedRows=2786 orphanRows=0 ignoredHeaders=[] ok=True
@@LOAD-FILES count=17
LOAD-OK
```

Reading the output:

- All 17 files report `ok=True`, `orphanRows=0` and an empty `ignoredHeaders`. The two dropped headers (`ImageUrl`, `Type`) are already removed by the remap, so the loader never sees them; the gate would still accept them as the only allowed ignored headers.
- `rows=0` for every file, `skippedRows` equal to the CSV row count: the data was already in `SC_Data`, so every row was skipped because its `uid` exists (RESEARCH Pitfall 8). This run proves the load path (listing, parsing, header pairing, orphan check), not an insert into empty tables.
- `git -C sco-workbench status --porcelain` before and after are identical (one pre-existing untracked entry, `SampleData/CrunchCo Holiday Rush/`).
- Verifier after the load, last line: `VERIFY-OK tables=17`.

Revert command (puts the Workbench back to its stock configuration; the volume is kept):

```bash
docker compose -f sco-workbench/docker-compose.yml up -d --no-build workbench
```

## Wipe and reload (D-08)

Branch taken: no wipe was performed.

Why: the `HEADER_MAP changed:` line above reads `no`. D-08 allows a wipe and reload of local dev data only when a corrected map requires it. No corrected map exists, and the verifier already shows the live `SC_Data` equal to the `build/sco-data` output column by column, so a wipe would only prove the loader on empty tables. `build/spike/wipe-sc-data.cos` was therefore not created, `SC_Data.Issue` and every other table were not touched, and there are no `@@WIPED` lines.

What this leaves unproven: a load from an empty `SC_Data` out of `build/sco-data` was not exercised in this phase. The Task 1 load skipped every row because the `uid` values already existed. Whether to exercise it now or leave it to Phase 6's bootstrap is an open question for the author (see `SPK-handoff.md`).

Final checks on the unchanged data after the Workbench recreate:

```
$ python3 build/spike/verify_dataset.py build/sco-data/basketrisk
VERIFY-OK tables=17

$ bash build/spike/lots-bom-check.sh
CHECK ProductInventory db=120 csv=120 ok
CHECK BOM db=39 csv=39 ok
CHECK lots PART001 db=8 csv=8 ok
CHECK bom PROD002 db=4 csv=4 ok
SPK-02-OK
```
