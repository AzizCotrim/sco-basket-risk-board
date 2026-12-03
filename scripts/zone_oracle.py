#!/usr/bin/env python3
"""Independent oracle for the lot zones and the impact chain (plan 03-04, decision D-28).

Skeleton: the command line exists, the rules do not yet.

Stdlib only.
"""
import argparse
import json
import sys


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = p.add_subparsers(dest="command", required=True)
    k = sub.add_parser("key", help="derive the answer key from a dump")
    for name in ("--dump", "--zones", "--item-zones", "--exposure"):
        k.add_argument(name, required=True)
    k.add_argument("--today", action="append", required=True)
    k.add_argument("--window-days", type=int, default=7)
    g = k.add_mutually_exclusive_group(required=True)
    g.add_argument("--out")
    g.add_argument("--check")
    a = p.parse_args(argv)

    key = {"soft_items": [], "lot_zones": {"counts": {}, "lots": []}, "runs": []}
    if a.out:
        with open(a.out, "w", encoding="utf-8") as fh:
            json.dump(key, fh)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
