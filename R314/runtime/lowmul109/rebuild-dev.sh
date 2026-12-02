#!/usr/bin/env bash
# Manual developer-only assembler verification; NEVER used by production Kru.
# No C or host C compiler is used. Requires as/ld for independent auditing.
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch=$(mktemp -d "${TMPDIR:-/tmp}/kru109-dev.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
./kru runtime object bigint53 "$scratch/r107_pinned.o"
as --64 -o "$scratch/low109.o" runtime/lowmul109/lowmul109.S
ld -r -o "$scratch/kru109-combined.o" "$scratch/r107_pinned.o" "$scratch/low109.o"
./kru runtime object lowmul109 "$scratch/pinned.o"
cmp "$scratch/kru109-combined.o" "$scratch/pinned.o"
[[ -z $(nm -u "$scratch/kru109-combined.o") ]] || { echo 'unexpected undefined symbols' >&2; exit 1; }
readelf -Ws "$scratch/kru109-combined.o" | grep 'kru109_mullo' >/dev/null
printf 'R109 development assembler parity PASS: byte-exact native object, no undefined symbols\n'
