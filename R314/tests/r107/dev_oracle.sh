#!/usr/bin/env bash
# Development only: GMP comparison, sanitizers, strict recursion and native-image parity.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r107-dev.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
flags=(-O3 -march=x86-64 -mtune=generic -fno-stack-protector -ffreestanding -fno-builtin -fno-asynchronous-unwind-tables -fno-unwind-tables -fno-ident -fPIC)
cc "${flags[@]}" -c runtime/bigint53/kru_bigint53.c -o "$work/object.o"
cmp "$work/object.o" benchmarks/r107/r107-object.o
if nm -u "$work/object.o" | grep .; then echo 'Unresolved native symbols' >&2; exit 1; fi
cc -O3 runtime/bigint53/kru_bigint53.c tests/r107/gmp_oracle.c -lgmp -o "$work/oracle"
"$work/oracle" 520
cc -O3 runtime/bigint53/kru_bigint53.c tests/r107/legacy_scratch.c -lgmp -o "$work/compat"
"$work/compat"
cc -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer runtime/bigint53/kru_bigint53.c tests/r107/gmp_oracle.c -lgmp -o "$work/sanitized"
ASAN_OPTIONS=detect_leaks=1:abort_on_error=1 UBSAN_OPTIONS=halt_on_error=1 "$work/sanitized" 312
cc -O3 -fPIC -shared -DKRU_BZ_STRICT runtime/bigint53/kru_bigint53.c -o "$work/strict.so"
python3 tests/r107/strict_power2.py "$work/strict.so"
python3 tests/r107/strict_irregular.py "$work/strict.so"
if [[ ${1:-} == --bench ]]; then
 cc -shared -nostdlib "${flags[@]}" benchmarks/r107/r106-reference.o -o "$work/r106.so"
 cc -shared -nostdlib "${flags[@]}" "$work/object.o" -o "$work/r107.so"
 cc -O3 benchmarks/r107/paired.c -lgmp -ldl -o "$work/paired"
 "$work/paired" "$work/r106.so" "$work/r107.so" > docs/verification/r107/paired-irregular.csv
 python3 benchmarks/r106/gmp_gate.py docs/verification/r107/paired-irregular.csv
fi
printf 'R107 development oracle PASS (general GMP performance superiority remains unverified)\n'
