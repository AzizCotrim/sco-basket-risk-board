#!/usr/bin/env python3
"""Rename the contest CSV headers to SCO data model column names.

The CrunchCo dataset ships with "friendly" headers (LocationId, ShipDate, bomid...)
that do not match the SC_Data columns, so the Workbench loader drops them or rejects
whole files. This script writes a copy of every CSV with SCO headers.

Usage:
    python3 scripts/remap_dataset.py dataset "sco-workbench/SampleData/CrunchCo Holiday Rush"
"""
import csv
import sys
from pathlib import Path

SHIPMENT = {
    "OriginId": "originLocationId",
    "DestinationId": "destinationLocationId",
    "ShipDate": "actualShipDate",
    "ETA": "estimatedTimeOfArrival",
    "DeliveryDate": "actualTimeOfArrival",
    "RequestedDeliveryDate": "requestedTimeOfArrival",
    "CommittedDeliveryDate": "committedTimeOfArrival",
}

ORDER = {
    "Status": "orderStatus",
    "Type": None,  # SC_Data.SalesOrder has no order type column
    "PlacedDate": "orderPlacedDate",
    "ShipTo": "shipToLocationId",
    "ValueCurrency": "orderCurrency",
    "RequestShipDate": "requestedShipDate",
}


def order_line(prefix: str) -> dict:
    return {"OrderId": f"{prefix}OrderId", "UoM": "unitOfMeasure", "Currency": "valueCurrency"}


def shipment_line(shipment: str, order: str) -> dict:
    return {
        "ShipmentId": f"{shipment}ShipmentId",
        "OrderLineId": f"{order}OrderLineId",
        "OrderId": f"{order}OrderId",
        "OrderLineNumber": f"{order}OrderLineNumber",
        "Quantity": "quantityShipped",
        "UoM": "unitOfMeasure",
    }


# file stem -> {contest header: SCO column}; None drops the column
HEADER_MAP = {
    "carriers": {},
    "locations": {"State": "stateProvince", "Zip": "postalCode"},
    "customers": {"PrimaryLocation": "primaryLocationId"},
    "suppliers": {"PrimaryLocation": "primaryLocationId"},
    "products": {
        "Brand": "productBrand",
        "Category": "productCategory",
        "Family": "productFamily",
        "ImageUrl": None,
    },
    "BOM": {
        "bomid": "ID",
        "Parent Item Id": "parentItemId",
        "Unit of Measure": "unitOfMeasure",
        "Is Alternate": "isAlternate",
        "SubstituteFor": "substituteFor",
    },
    "demandPlan": {
        "Product": "productId",
        "Location": "locationId",
        "PeriodLength": "timeFrameDays",
        "QuantityUOM": "quantityUom",
    },
    "inventoryThresholds": {
        "id": "ID",
        "LocationId": "siteLocationId",
        "UpperThreshold": "quantityUpperThreshold",
        "LowerThreshold": "quantityLowerThreshold",
    },
    "productInventory": {"id": "ID", "LocationId": "siteLocationId", "UoM": "quantityUom"},
    "salesOrders": ORDER,
    "purchaseOrders": ORDER,
    "salesOrderLines": order_line("sales"),
    "purchaseOrderLines": order_line("purchase"),
    "salesShipments": SHIPMENT,
    "supplyShipments": SHIPMENT,
    "salesShipmentLines": shipment_line("sales", "sales"),
    "supplyShipmentLines": shipment_line("supply", "purchase"),
}

# SC_Data.BOM.isAlternate is a BIT column
VALUE_FIXES = {
    ("BOM", "isAlternate"): {"YES": "1", "NO": "0", "": ""},
}


def remap_file(src: Path, dst_dir: Path) -> None:
    mapping = HEADER_MAP.get(src.stem)
    if mapping is None:
        print(f"skip   {src.name}: no mapping defined")
        return

    with src.open(newline="", encoding="utf-8-sig") as f:
        reader = csv.DictReader(f)
        old_headers = reader.fieldnames or []
        kept = [h for h in old_headers if mapping.get(h, h) is not None]
        new_headers = [mapping.get(h, h) for h in kept]
        rows = list(reader)

    dst = dst_dir / src.name
    with dst.open("w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(new_headers)
        for row in rows:
            out = []
            for old, new in zip(kept, new_headers):
                value = row.get(old) or ""
                fix = VALUE_FIXES.get((src.stem, new))
                if fix is not None:
                    value = fix.get(value.strip().upper(), value)
                out.append(value)
            writer.writerow(out)

    renamed = [f"{o}->{mapping[o]}" for o in old_headers if mapping.get(o)]
    dropped = [o for o in old_headers if o in mapping and mapping[o] is None]
    print(f"ok     {src.name}: {len(rows)} rows"
          + (f" | renamed: {', '.join(renamed)}" if renamed else "")
          + (f" | dropped: {', '.join(dropped)}" if dropped else ""))


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    src_dir, dst_dir = Path(sys.argv[1]), Path(sys.argv[2])
    dst_dir.mkdir(parents=True, exist_ok=True)
    for src in sorted(src_dir.glob("*.csv")):
        remap_file(src, dst_dir)


if __name__ == "__main__":
    main()
