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
