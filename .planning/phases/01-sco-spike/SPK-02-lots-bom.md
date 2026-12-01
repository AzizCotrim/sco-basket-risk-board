# SPK-02: Lots and BOM from ObjectScript, and the D-11 integrity report

Requirement: SPK-01 spike phase, criterion 2 (SPK-02). Measured on 2026-12-01 against namespace `SC` of `sco-ce-setup-sco-1`, with the contest dataset loaded (`SC_Data.ProductInventory`, `SC_Data.BOM`, `SC_Data.Product`).

The scripts (`build/spike/lots-bom.cos`, `build/spike/lots-bom-check.sh`) are gitignored on purpose (D-09). The command that reproduces everything below:

```
bash build/spike/lots-bom-check.sh      # ends with SPK-02-OK, exit 1 on any CHECK ... DIFF
```

Facts only. This file defines no `packable` rule and no count of expired or near-expiry lots (Phase 4).

## Reads from ObjectScript

Both reads bind the value with `?` through `%Prepare` and `%Execute` (parameterized SQL, CLAUDE.md). Run through `bash build/spike/run-cos.sh build/spike/lots-bom.cos lots-bom`, one command per line:

```
set st=##class(%SQL.Statement).%New() set sc=st.%Prepare("SELECT uid, productId, siteLocationId, quantity, quantityUom, expirationDate FROM SC_Data.ProductInventory WHERE productId = ? ORDER BY expirationDate") set rs=st.%Execute("PART001") while rs.%Next() { write rs.%Get("uid")," ",rs.%Get("quantity")," ",rs.%Get("expirationDate"),! }
set st=##class(%SQL.Statement).%New() set sc=st.%Prepare("SELECT productId, itemId, quantity, unitOfMeasure FROM SC_Data.BOM WHERE productId = ?") set rs=st.%Execute("PROD002") while rs.%Next() { write rs.%Get("itemId")," ",rs.%Get("quantity")," ",rs.%Get("unitOfMeasure"),! }
```

Output for lots of `PART001` (Candy Canes), ordered by `expirationDate`:

```
@@LOT 179458b8-4e8d-4c9a-9d5d-e45fe68c8012 PART001 LOC-WARE-001 10 Each 2028-01-14 14:42:00
@@LOT fcfaf48c-bf46-4329-b07e-d81b3103e5c4 PART001 LOC-WARE-001 10 Each 2028-02-10 17:56:00
@@LOT f87343b0-d275-4770-9254-e51b2d37b67b PART001 LOC-WARE-001 10 Each 2028-04-13 13:05:00
@@LOT 6a92ae54-33e3-4b81-ba6e-a369ce53ad45 PART001 LOC-WARE-001 10 Each 2028-05-14 18:46:00
@@LOT 3a96c0df-e41a-4aa3-a82c-c1aac5ea5f48 PART001 LOC-WARE-001 0 Each 2028-08-23 11:09:00
@@LOT 2eaa29e3-3bac-496d-8618-6c12fa142a63 PART001 LOC-WARE-001 10 Each 2028-10-07 11:52:00
@@LOT 3a3ffe64-bb8d-4073-a27e-b5260a7df5ce PART001 LOC-WARE-001 10 Each 2028-11-06 13:16:00
@@LOT 94ea57b8-c0b9-432c-bfbf-e45e708efe9a PART001 LOC-WARE-001 10 Each 2028-12-05 11:13:00
@@LOTCOUNT PART001 8
@@LOTQTY PART001 70
```

Output for the BOM of basket `PROD002`:

```
@@BOMROW PROD002 PART001 2 EACH
@@BOMROW PROD002 PART002 1 EACH
@@BOMROW PROD002 PART009 1 EACH
@@BOMROW PROD002 PART016 1 EACH
@@BOMCOUNT PROD002 4
```

All eight baskets, each read with the same bound query (`@@BASKET`, component:quantity):

```
PROD001 PART003:2,PART004:1,PART006:1,PART009:1,PART016:1
PROD002 PART001:2,PART002:1,PART009:1,PART016:1
PROD003 PART002:1,PART007:2,PART008:3,PART015:1,PART016:1
PROD004 PART001:1,PART004:1,PART005:1,PART016:1
PROD005 PART010:1,PART011:1,PART012:1,PART016:1
PROD006 PART009:1,PART013:1,PART014:2,PART015:1,PART016:1
PROD007 PART001:2,PART003:1,PART005:1,PART007:1,PART012:1,PART013:1,PART016:1
PROD008 PART003:3,PART004:3,PART008:4,PART015:2,PART016:1
```

## Counts against the CSVs

The expected values are read from `dataset/productInventory.csv` and `dataset/BOM.csv` at run time (data rows, header excluded); nothing is hard-coded. Output of `bash build/spike/lots-bom-check.sh`:

```
CHECK ProductInventory db=120 csv=120 ok
CHECK BOM db=39 csv=39 ok
CHECK lots PART001 db=8 csv=8 ok
CHECK bom PROD002 db=4 csv=4 ok
SPK-02-OK
```

The check was also shown to fail: the same comparison against a copy of the inventory CSV with one row removed printed `CHECK ProductInventory db=120 csv=119 DIFF` and exited 1.

## D-11 integrity report

All values come from SQL on the live tables (`@@D11` lines of `build/spike/out/lots-bom.log`).

| Check | Result |
|---|---|
| BOM components (`itemId`) with no `ProductInventory` row for that `productId` | 0 |
| BOM `productId` not in `SC_Data.Product.uid` | 0 |
| `SC_Data.Product` with uid `LIKE 'PROD%'` and no BOM row | 0 |
| `ProductInventory.productId` not in `SC_Data.Product.uid` | 0 |
| Distinct baskets in BOM (`productId`) | 8 |
| Distinct components in BOM (`itemId`) | 16 |
| BOM rows | 39 |
| BOM rows with a non-empty `parentItemId` | 0 |
| BOM `unitOfMeasure` distinct values (case-sensitive) | `'EACH'` |
| Inventory `quantityUom` distinct values (case-sensitive) | `'Each'` |
| Inventory rows with a non-empty `lotNumber` | 0 |
| Inventory `status` distinct values | `''` (NULL or empty) |
| Inventory rows with `expirationDate` NULL | 0 |

Lots per component (rows in `ProductInventory` for each BOM component):

| Component | Lots | Component | Lots |
|---|---|---|---|
| PART001 | 8 | PART009 | 7 |
| PART002 | 6 | PART010 | 6 |
| PART003 | 8 | PART011 | 8 |
| PART004 | 9 | PART012 | 8 |
| PART005 | 7 | PART013 | 8 |
| PART006 | 8 | PART014 | 8 |
| PART007 | 8 | PART015 | 7 |
| PART008 | 9 | PART016 | 5 |

The sum is 120, equal to the inventory row count, so every inventory row belongs to a BOM component.

**Wording slip, for the author.** The BOM has 39 rows over 8 distinct baskets and 16 distinct components. The phrase "8 baskets × 16 components" in CONTEXT D-11 would be 128 rows; it is a wording slip, not a data problem. Each basket uses 4 to 7 components (PROD002 has 4, PROD007 has 7). The ID schemes match: baskets are `PROD###`, components are `PART###`, and the same uid appears in `SC_Data.Product`, `SC_Data.BOM` and `SC_Data.ProductInventory`.

## Facts for Phases 3 and 4

- A lot is one `ProductInventory` row, identified by its GUID `uid` (for example `179458b8-4e8d-4c9a-9d5d-e45fe68c8012`). The dataset has no `lotNumber` (0 of 120 rows) and no `status` (empty on every row), so the `uid` is the only lot identifier.
- The columns used to describe a lot are `productId`, `siteLocationId`, `quantity`, `quantityUom` and `expirationDate`. Query by `productId = ?` and order by `expirationDate` to get lots in expiry order.
- Lots can have quantity 0: the fifth lot of PART001 by expiry (`3a96c0df-e41a-4aa3-a82c-c1aac5ea5f48`, expires 2028-08-23) has `quantity` 0. The 8 PART001 lots therefore total 70 units, not 80. Whether a zero-quantity lot counts as a lot is for Phase 4 to decide.
- The unit spelling differs: BOM `unitOfMeasure` is `EACH`, inventory `quantityUom` is `Each`. A plain `SELECT DISTINCT` on these columns returned `'EACH'` for both until `%EXACT` was used, so the default SQL collation is case-insensitive; an ObjectScript or Python string comparison of the two values would not match unless it normalizes the case.
- `ParentItemId` is empty in all 39 BOM rows, so the BOM is one level deep: a basket's components are the rows with its `productId`.
- Candy Canes (PART001): 8 lots, 70 units, and PART001 is a component of PROD002 (2 per basket), PROD004 (1) and PROD007 (2). This agrees with the brief's finding of 70 units.
- PART016 is a component of all 8 baskets (quantity 1 in each) and has the fewest lots (5).
- All expiration dates of PART001 lie in 2028; whether any lot is expired or near expiry at "today" 2026-12-11 is not computed here (Phase 4).
