#!/usr/bin/env python3
"""Install an independently assembled, freestanding runtime object and its pins."""
import argparse
from hashlib import sha256
from pathlib import Path
import struct
import subprocess

ROOT = Path(__file__).resolve().parents[2]
FAMILIES = ("crypto169", "cryptoaead169", "cryptox169", "kfp169")


def digest(data):
    return sha256(data).hexdigest()


def text_image(data):
    return "".join(data[i:i + 32].hex(" ") + "\n" for i in range(0, len(data), 32)).encode()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("family", choices=FAMILIES)
    parser.add_argument("object", type=Path)
    args = parser.parse_args()
    data = args.object.read_bytes()
    if (len(data) < 64 or len(data) >= 49152 or data[:6] != b"\x7fELF\x02\x01"
            or struct.unpack_from("<HH", data, 16) != (1, 62)):
        raise SystemExit("expected a bounded x86-64 little-endian ELF relocatable object")
    if subprocess.check_output(["nm", "-u", args.object]).strip():
        raise SystemExit("runtime object contains undefined symbols")
    bundle = b"KRUIMG1\0" + struct.pack("<6I", len(data) + 64, len(data), 1, 0, 0, 0)
    bundle += struct.pack("<IIIIQQ", 0, 0, len(data), 4096, 0, 64) + data
    image_rel = f"runtime/{args.family}/libkru_{args.family}.o.hex"
    bundle_rel = f"runtime/{args.family}/libkru_{args.family}.bundle.hex"
    image, witness = text_image(data), text_image(bundle)
    (ROOT / image_rel).write_bytes(image)
    (ROOT / bundle_rel).write_bytes(witness)
    tsv = ROOT / "runtime/objects.tsv"
    rows = tsv.read_text().splitlines()
    row = " ".join((args.family, image_rel, bundle_rel, digest(image), digest(witness), digest(data)))
    existing = [i for i, value in enumerate(rows) if value.startswith(args.family + " ")]
    if len(existing) > 1:
        raise SystemExit("duplicate runtime rows")
    if existing:
        rows[existing[0]] = row
    else:
        rows.append(row)
    tsv.write_text("\n".join(rows) + "\n")
    print(args.family, len(data), digest(data))


if __name__ == "__main__":
    main()
