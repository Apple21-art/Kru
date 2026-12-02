#!/usr/bin/env bash
# Development comparators only; normal Kru object reconstruction is native.
set -euo pipefail
cd "$(dirname "$0")/../.."
baseline=${1:?usage: run.sh BASELINE_ROOT}
mkdir -p build/r140-bench evidence/r140
work=$PWD/build/r140-bench
for family in bigint53 math52;do
 "$baseline/kru" runtime object "$family" "$work/$family-old.o"
 ./kru runtime object "$family" "$work/$family-new.o"
 gcc -shared -nostdlib "$work/$family-old.o" -o "$work/$family-old.so"
 gcc -shared -nostdlib "$work/$family-new.o" -o "$work/$family-new.so"
done
gcc -O2 -Wall -Wextra -Werror benchmarks/r140/paired_gmp.c -ldl /lib/x86_64-linux-gnu/libgmp.so.10 -o "$work/paired"
"$work/paired" "$work/bigint53-old.so" "$work/bigint53-new.so" evidence/r140/final_bigint_raw.csv > evidence/r140/final_bigint.csv 2> evidence/r140/gmp_version.txt
"$work/paired" "$work/math52-old.so" "$work/math52-new.so" evidence/r140/final_math52_raw.csv --mul-only > evidence/r140/final_math52.csv 2> /dev/null
# A small matched algorithm/reference subset distinguishes native first-party
# helper performance from the portable C algorithm under external compilers.
gcc -O2 -DKRU_REF_SUBSET -Wall -Wextra -Werror benchmarks/r140/paired_gmp.c -ldl /lib/x86_64-linux-gnu/libgmp.so.10 -o "$work/paired-subset"
for cc in gcc clang;do
 "$cc" -O3 -march=x86-64 -mtune=generic -ffreestanding -fno-builtin -fno-stack-protector -fPIC -shared runtime/bigint53/kru_bigint53.c -o "$work/portable-$cc.so"
 "$work/paired-subset" "$work/portable-$cc.so" "$work/bigint53-new.so" "evidence/r140/portable_${cc}_raw.csv" --mul-only > "evidence/r140/portable_${cc}.csv" 2> /dev/null
done
python3 benchmarks/r140/gate.py evidence/r140/final_bigint.csv
python3 benchmarks/r140/reconstruct.py --baseline-root "$baseline"
