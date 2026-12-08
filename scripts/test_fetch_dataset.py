#!/usr/bin/env python3
"""Host unittest for the pinned dataset check of scripts/fetch_dataset.sh (PKG-01).

Runs "fetch_dataset.sh --verify DIR MANIFEST" on synthetic CSV files and a synthetic manifest, and reads
the committed data/dataset.sha256. No network and no downloaded dataset are needed.

Usage:
    python3 -I -m unittest discover -s scripts -p 'test_fetch_dataset.py' -v
"""
import hashlib
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts" / "fetch_dataset.sh"
MANIFEST = ROOT / "data" / "dataset.sha256"

CRUNCHCO_FILES = [
    "BOM.csv", "carriers.csv", "customers.csv", "demandPlan.csv", "inventoryThresholds.csv",
    "locations.csv", "productInventory.csv", "products.csv", "purchaseOrderLines.csv",
    "purchaseOrders.csv", "salesOrderLines.csv", "salesOrders.csv", "salesShipmentLines.csv",
    "salesShipments.csv", "suppliers.csv", "supplyShipmentLines.csv", "supplyShipments.csv",
]

CONTENT = {"alpha.csv": b"ID,name\r\n1,one\r\n", "beta.csv": b"ID,name\r\n2,two\r\n"}


def manifest_line(name: str, data: bytes) -> str:
    return f"{hashlib.sha256(data).hexdigest()}  {name}\n"


class TestVerify(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir = Path(tmp.name) / "csv"
        self.dir.mkdir()
        for name, data in CONTENT.items():
            (self.dir / name).write_bytes(data)
        self.manifest = Path(tmp.name) / "manifest.sha256"
        self.manifest.write_text("".join(manifest_line(n, d) for n, d in CONTENT.items()))

    def verify(self, directory=None):
        return subprocess.run(
            ["bash", str(SCRIPT), "--verify", str(directory or self.dir), str(self.manifest)],
            capture_output=True, text=True, timeout=60)

    def assert_refused(self, result, named: str):
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertRegex(result.stdout, rf"(?m)^FETCH-DATASET-FAIL .*{re.escape(named)}")
        self.assertNotIn("FETCH-DATASET-VERIFY-OK", result.stdout)

    def test_matching_files_pass(self):
        result = self.verify()
        self.assertEqual((result.returncode, result.stdout.strip().splitlines()[-1:]),
                         (0, ["FETCH-DATASET-VERIFY-OK files=2"]), result.stderr)

    def test_one_changed_byte_is_refused(self):
        (self.dir / "beta.csv").write_bytes(CONTENT["beta.csv"].replace(b"two", b"twO"))
        self.assert_refused(self.verify(), "beta.csv")

    def test_missing_file_is_refused(self):
        (self.dir / "alpha.csv").unlink()
        self.assert_refused(self.verify(), "alpha.csv")

    def test_extra_csv_is_refused(self):
        (self.dir / "gamma.csv").write_bytes(b"ID\r\n3\r\n")
        self.assert_refused(self.verify(), "gamma.csv")

    def test_manifest_name_outside_the_directory_is_refused(self):
        outside = self.dir.parent / "outside.csv"
        outside.write_bytes(b"ID\r\n")
        with self.manifest.open("a") as f:
            f.write(manifest_line("../outside.csv", b"ID\r\n"))
        self.assert_refused(self.verify(), "manifest")

    def test_missing_directory_is_refused(self):
        self.assert_refused(self.verify(self.dir / "nowhere"), "nowhere")


class TestCommittedManifest(unittest.TestCase):
    def test_names_exactly_the_17_crunchco_files(self):
        self.assertTrue(MANIFEST.is_file(), "data/dataset.sha256 is missing")
        lines = MANIFEST.read_text().splitlines()
        matches = [re.fullmatch(r"[0-9a-f]{64}  ([A-Za-z]+\.csv)", line) for line in lines]
        self.assertTrue(all(matches), "a line is not '<64 hex>  <name>.csv'")
        self.assertEqual([m.group(1) for m in matches], sorted(CRUNCHCO_FILES))


if __name__ == "__main__":
    unittest.main()
