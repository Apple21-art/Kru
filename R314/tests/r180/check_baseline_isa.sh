#!/bin/sh
# Conservative disassembly scan, NOT a complete ISA decoder/proof.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
for f in "$ROOT/kru" "$ROOT/kru-wide180"; do
  if objdump -d -M intel "$f" | grep -E '^[[:space:]]*[0-9a-f]+:.*[[:space:]](v(add|sub|mul|mov|fm|xor|and|or|p[a-z]|blend|extract|insert|zero)[a-z0-9]*|pdep|pext|mulx|lzcnt|popcnt|tzcnt|rorx|bzhi|shlx|shrx|sarx|movbe|crc32|aesenc|aesenclast|sha256msg)[[:space:]]' >/dev/null; then
    echo "FAIL post-baseline ISA mnemonic observed in $f" >&2
    exit 1
  fi
  echo "PASS baseline ISA mnemonic scan: $(basename "$f")"
done
