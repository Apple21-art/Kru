#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build
scratch=$(mktemp -d build/.math52-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru native-bootstrap >/dev/null
./kru math52-object "$scratch/libkru_mp52.o"
expected_math52=
while read -r family img bundle ih bh oh; do
  [[ $family != math52 ]] || expected_math52=$oh
done < runtime/objects.tsv
[[ -n $expected_math52 && $(sha256sum "$scratch/libkru_mp52.o"|cut -d' ' -f1) == "$expected_math52" ]]
[[ -z $(nm -u "$scratch/libkru_mp52.o") ]]
readelf -SW "$scratch/libkru_mp52.o" | grep -q '\.note.GNU-stack'
cc -shared -nostdlib -o "$scratch/libkru_mp52.so" "$scratch/libkru_mp52.o"
python3 tests/math52/oracle.py "$scratch/libkru_mp52.so"
python3 tests/math52/million_bits.py "$scratch/libkru_mp52.so"
cc -O2 -std=c11 -Wall -Wextra -Werror -Iinclude tests/math52/resource.c "$scratch/libkru_mp52.o" -o "$scratch/resource"
"$scratch/resource"
cc -O2 -std=c11 -Wall -Wextra -Werror -Iinclude tests/math52/interop.c "$scratch/libkru_mp52.o" -o "$scratch/interop"
"$scratch/interop"
# A runtime libgmp alone is insufficient: this optional C comparison also
# needs the development header and linker symlink. Probe the actual interface.
if [[ -z ${KRU_MATH52_SKIP_BENCH:-} ]] &&
 printf '#include <gmp.h>\nint main(void){mpz_t x;mpz_init(x);mpz_clear(x);return 0;}\n' |
 cc -x c - -lgmp -o "$scratch/gmp-probe" > "$scratch/gmp-probe.log" 2>&1; then
 ./kru math51-object "$scratch/libkru_mp51.o"
 cc -O2 -Iinclude tests/math52/bench_native.c "$scratch/libkru_mp51.o" "$scratch/libkru_mp52.o" -lgmp -o "$scratch/bench"
 "$scratch/bench" > "$scratch/bench.csv"
 cat "$scratch/bench.csv"
else
 echo 'SKIP optional GMP C benchmark: disabled or GMP development files unavailable'
fi
printf 'R52 PASS: full-width products, million-bit stress, memory checks, frozen native image\n'
