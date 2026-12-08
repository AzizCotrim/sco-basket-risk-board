#!/usr/bin/env python3
"""Check the evidence images of the README.

Every image listed in IMAGES must be a PNG of at least the stated size, smaller than 1.5 MB, with no
text or EXIF metadata chunk (tEXt, iTXt, zTXt, eXIf) and with nothing after its last chunk, because
the images become public with the repository. Stdlib only.

Usage:
  python3 -I scripts/check_images.py [FILE ...] [--strip] [--require all]

  FILE           listed images to check; each one must exist (default: every listed image)
  --strip        first rewrite each file without the metadata chunks and without trailing bytes;
                 every other chunk is copied unchanged
  --require all  a listed image that is missing is a failure (default: it is skipped)

Output: the last line is "IMAGES-OK checked=<n>" (exit 0) or "IMAGES-FAIL <path> <reason>" (exit 1).
"""
import argparse
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SIGNATURE = b"\x89PNG\r\n\x1a\n"
METADATA = (b"tEXt", b"iTXt", b"zTXt", b"eXIf")
MAX_BYTES = 1500000     # "below 1.5 MB"

# path from the repository root, minimum width, minimum height, purpose
IMAGES = (
    ("docs/images/briefing-desktop.png", 1440, 900, "briefing, desktop first screen"),
    ("docs/images/briefing-phone.png", 375, 600, "briefing at phone width, one basket row open"),
    ("docs/images/workbench-dock-issue.png", 1440, 600, "humidity issue of the DOCK zone in the SCO Workbench"),
    ("powerbi/screenshots/supplier-ranking.png", 1280, 720, "Power BI, no supplier selected"),
    ("powerbi/screenshots/supplier-selected.png", 1280, 720, "Power BI, one supplier selected"),
)


def read_chunks(data):
    """(chunks, trailing): the chunks of a PNG as (type, raw bytes) and the number of bytes after IEND."""
    if not data.startswith(SIGNATURE):
        raise ValueError("is not a PNG")
    chunks = []
    at = len(SIGNATURE)
    while at + 12 <= len(data):
        length = struct.unpack(">I", data[at:at + 4])[0]
        end = at + 12 + length
        if end > len(data):
            break
        kind = data[at + 4:at + 8]
        chunks.append((kind, data[at:end]))
        at = end
        if kind == b"IEND":
            if chunks[0][0] != b"IHDR" or len(chunks[0][1]) != 25:
                raise ValueError("has no image header")
            return chunks, len(data) - at
    raise ValueError("is cut short")


def strip(path):
    """Rewrite the file without metadata chunks and trailing bytes. An unchanged file is not written."""
    data = path.read_bytes()
    chunks, _ = read_chunks(data)
    clean = SIGNATURE + b"".join(raw for kind, raw in chunks if kind not in METADATA)
    if clean != data:
        path.write_bytes(clean)


def problem(path, min_width, min_height):
    """Why the image is refused, or None."""
    data = path.read_bytes()
    chunks, trailing = read_chunks(data)
    width, height = struct.unpack(">II", chunks[0][1][8:16])
    if width < min_width or height < min_height:
        return "is %dx%d, smaller than %dx%d" % (width, height, min_width, min_height)
    if len(data) >= MAX_BYTES:
        return "is %d bytes, the limit is below %d" % (len(data), MAX_BYTES)
    found = sorted({kind.decode("ascii") for kind, _ in chunks if kind in METADATA})
    if found:
        return "carries metadata chunks %s (run with --strip)" % ",".join(found)
    if trailing:
        return "has %d bytes after its last chunk (run with --strip)" % trailing
    return None


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("files", nargs="*", metavar="FILE")
    p.add_argument("--strip", action="store_true")
    p.add_argument("--require", choices=("all",))
    a = p.parse_args(argv)

    listed = {(ROOT / name).resolve(): (name, width, height) for name, width, height, _ in IMAGES}
    chosen = []
    for given in a.files:
        path = Path(given).resolve()
        if path not in listed:
            print("IMAGES-FAIL %s is not a listed image" % given)
            return 1
        chosen.append(path)

    # a named file and, with --require all, every listed file must exist
    needed = set(chosen) | (set(listed) if a.require else set())
    wanted = list(listed) if a.require or not chosen else chosen
    checked = 0
    for path in wanted:
        name, width, height = listed[path]
        if not path.is_file():
            if path in needed:
                print("IMAGES-FAIL %s is missing" % name)
                return 1
            continue
        try:
            if a.strip:
                strip(path)
            reason = problem(path, width, height)
        except (OSError, ValueError) as ex:
            reason = str(ex)
        if reason:
            print("IMAGES-FAIL %s %s" % (name, reason))
            return 1
        print("image %s ok" % name)
        checked += 1
    print("IMAGES-OK checked=%d" % checked)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
