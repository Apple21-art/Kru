#!/bin/sh
# Optional paired originator benchmark (shell harness, native compiler binaries).
# Usage: tests/r182/bench_paired.sh /path/to/R181/kru-wide180 /tmp/r182-bench
# Excludes host assembler, dependencies and program execution from timings.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
BASE=${1:?baseline wide backend path is required}
OUT=${2:?output directory required}
mkdir -p "$OUT"
BASE=$(realpath "$BASE")
OPT=$(realpath "$ROOT/kru-wide180")
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
cat > "$T/constant.kru" <<'SRC'
fn main() -> i32 { let a := 11; let b := a * 2; let c := b + 3; ret c; }
SRC
cat > "$T/loop.kru" <<'SRC'
fn main() -> i32 {
  var i := 0; var sum := 0;
  while i < 20 { i += 1; if i == 5 { continue; } if i == 18 { break; }
    sum += i * 2 + 3;
  }
  ret sum;
}
SRC
{
  echo 'fn main() -> i32 {'
  echo 'let x0 := 1;'
  i=1
  while [ "$i" -le 300 ]; do prev=$((i-1)); echo "let x$i := x$prev + x0;"; i=$((i+1)); done
  echo 'ret x300; }'
} > "$T/wide301.kru"
printf 'workload\ttrial\tfirst\tbase_ns_per_build\topt_ns_per_build\n' > "$OUT/raw.tsv"
printf 'workload\tbase_bytes\topt_bytes\tbase_sha256\topt_sha256\n' > "$OUT/binaries.tsv"
rounds=25
trials=8
bench_one() {
  program=$1; mode=$2
  case "$mode" in base) compiler=$BASE ;; opt) compiler=$OPT ;; esac
  start=$(date +%s%N)
  k=0
  while [ "$k" -lt "$rounds" ]; do
    rm -f "$T/result.elf"
    "$compiler" "$T/$program.kru" "$T/result.elf" >/dev/null 2>&1
    k=$((k+1))
  done
  stop=$(date +%s%N)
  echo $(((stop-start)/rounds))
}
for program in constant loop wide301; do
  rm -f "$T/base.elf" "$T/opt.elf"
  "$BASE" "$T/$program.kru" "$T/base.elf"
  "$OPT" "$T/$program.kru" "$T/opt.elf"
  set +e
  "$T/base.elf"; a=$?
  "$T/opt.elf"; b=$?
  set -e
  [ "$a" -eq "$b" ] || { echo "FAIL baseline vs optimized: $program" >&2; exit 1; }
  printf '%s\t%s\t%s\t%s\t%s\n' "$program" "$(wc -c < "$T/base.elf")" "$(wc -c < "$T/opt.elf")" "$(sha256sum "$T/base.elf"|cut -d ' ' -f1)" "$(sha256sum "$T/opt.elf"|cut -d ' ' -f1)" >> "$OUT/binaries.tsv"
  trial=1
  while [ "$trial" -le "$trials" ]; do
    if [ $((trial%2)) -eq 0 ]; then
      a=$(bench_one "$program" opt)
      b=$(bench_one "$program" base)
      order=opt
    else
      b=$(bench_one "$program" base)
      a=$(bench_one "$program" opt)
      order=base
    fi
    printf '%s\t%s\t%s\t%s\t%s\n' "$program" "$trial" "$order" "$b" "$a" >> "$OUT/raw.tsv"
    trial=$((trial+1))
  done
done
{
  uname -a
  grep -m1 -E 'model name|Hardware' /proc/cpuinfo || true
  sha256sum "$BASE" "$OPT"
  printf '25 compiles per batch, 8 alternating paired batches per workload; file unlink per compile included.\n'
  printf 'Includes process launch, read, verify, compile, publication; hot source and filesystem caches; one compiler subprocess at a time.\n'
  printf 'Shell timing for entire batches; compiler and CPU scheduling not pinned. Not a hardware-competitor claim.\n'
} > "$OUT/environment.txt"
echo "Saved $OUT/raw.tsv, binaries.tsv, environment.txt"
awk -F '\t' 'NR>1 {b[$1]+=$4;o[$1]+=$5;n[$1]++} END {for(w in n) printf "%s mean base %.3f ms opt %.3f ms ratio %.3f\n",w,b[w]/n[w]/1e6,o[w]/n[w]/1e6,o[w]/b[w]}' "$OUT/raw.tsv"
