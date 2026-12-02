#!/usr/bin/env bash
# Ordinary release verification: pinned ELF objects and Kru native tools only.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru bootstrap >/dev/null
scratch=$(mktemp -d build/.link37-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
fail() { echo "R37 TEST FAILURE: $*" >&2;exit 1; }
status() { local rc;set +e;"$@" >/dev/null 2>&1;rc=$?;set -e;printf '%d' "$rc"; }
./kru seed-build compiler/link/elf-link37.elf.hex "$scratch/r0.elf" >/dev/null
./kru image-build compiler/link/elf-link37.bundle.hex "$scratch/r2.elf" >/dev/null
cmp "$scratch/r0.elf" "$scratch/r2.elf"
cmp "$scratch/r0.elf" build/bootstrap/kru-elf-link37.elf
for name in writer storage pc64 weak strong absdefs abs32 abs32s weakzero absrel abs64carry abs64defs;do
 ./kru seed-build "tests/link37/fixtures/$name.o.hex" "$scratch/$name.o" >/dev/null
done
./kru link37 "$scratch/data.elf" "$scratch/writer.o" "$scratch/storage.o"
[[ $(status "$scratch/data.elf") == 29 ]] || fail 'initialized data / BSS zero fill / writable BSS'
# RW PT_LOAD follows RX at phdr index 1, flags are exactly PF_R|PF_W.
[[ $(od -An -tu4 -j124 -N4 "$scratch/data.elf" | tr -d ' ') == 6 ]] || fail 'separate non-executable RW PT_LOAD'
./kru link37 "$scratch/reverse.elf" "$scratch/storage.o" "$scratch/writer.o"
[[ $(status "$scratch/reverse.elf") == 29 ]] || fail 'reordered data and BSS'
./kru link37 "$scratch/pc64.elf" "$scratch/pc64.o" "$scratch/storage.o"
[[ $(status "$scratch/pc64.elf") == 37 ]] || fail 'PC64 in rodata'
./kru link37 "$scratch/weak.elf" "$scratch/weak.o"
[[ $(status "$scratch/weak.elf") == 11 ]] || fail 'weak fallback'
for order in 'weak strong' 'strong weak';do
 read -r a b <<< "$order"
 ./kru link37 "$scratch/override.elf" "$scratch/$a.o" "$scratch/$b.o"
 [[ $(status "$scratch/override.elf") == 23 ]] || fail 'strong overrides weak'
done
for name in abs32 abs32s;do
 ./kru link37 "$scratch/$name.elf" "$scratch/$name.o" "$scratch/absdefs.o"
 [[ $(status "$scratch/$name.elf") == 31 ]] || fail 'load-independent ABS relocation'
done
./kru link37 "$scratch/abs64carry.elf" "$scratch/abs64carry.o" "$scratch/abs64defs.o"
[[ $(status "$scratch/abs64carry.elf") == 37 ]] || fail 'ABS64 modulo arithmetic: high-bit, negative addend, carry'
./kru link37 "$scratch/weakzero.elf" "$scratch/weakzero.o"
[[ $(status "$scratch/weakzero.elf") == 0 ]] || fail 'undefined weak absolute zero'
cp "$scratch/data.elf" "$scratch/protected.elf"
! ./kru link37 "$scratch/protected.elf" "$scratch/absrel.o" >/dev/null 2>&1 || fail 'load-dependent absolute pointer accepted'
cmp "$scratch/data.elf" "$scratch/protected.elf"
! ./kru link37 "$scratch/protected.elf" "$scratch/writer.o" >/dev/null 2>&1 || fail 'unresolved strong accepted'
cmp "$scratch/data.elf" "$scratch/protected.elf"
! ./kru link37 "$scratch/protected.elf" "$scratch/writer.o" "$scratch/storage.o" "$scratch/storage.o" >/dev/null 2>&1 || fail 'duplicate strong accepted'
cmp "$scratch/data.elf" "$scratch/protected.elf"
head -c96 "$scratch/writer.o" > "$scratch/truncated.o"
! ./kru link37 "$scratch/protected.elf" "$scratch/truncated.o" >/dev/null 2>&1 || fail 'truncated sections accepted'
cmp "$scratch/data.elf" "$scratch/protected.elf"
printf '!<arch>\n' > "$scratch/archive.a"
! ./kru link37 "$scratch/protected.elf" "$scratch/archive.a" >/dev/null 2>&1 || fail 'unsupported archive accepted'
! printf 'KRULNK35\001\000' | build/bootstrap/kru-elf-link37.elf >/dev/null 2>&1 || fail 'truncated packet accepted'
./kru link37 "$scratch/repeat.elf" "$scratch/writer.o" "$scratch/storage.o"
cmp "$scratch/data.elf" "$scratch/repeat.elf"
printf 'R37 PASS: literal reconstruction, data/BSS/alignment, separate RW mapping, PC64, weak selection, absolute provenance, malformed rejection, atomic preservation, deterministic bytes\n'
