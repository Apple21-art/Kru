#!/bin/sh
# Deterministic 160-case, native-source u32 arithmetic cross-check.
# POSIX-shell integer oracle; 64-bit Linux sh arithmetic (no Python/C runtime).
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
seed=1357911
count=0
while [ "$count" -lt 160 ]; do
  seed=$(((seed * 1664525 + 1013904223) & 4294967295))
  x=$seed
  seed=$(((seed * 22695477 + 1) & 4294967295))
  y=$(((seed % 4294967295) + 1))
  s=$((seed % 32))
  quotient=$((x/y))
  rem=$((x%y))
  shr=$((x>>s))
  cat > "$T/prog.kru" <<EOF
fn calc(x:u32, y:u32, s:u32)->i32 {
 var r:=0;
 if x/y == $quotient {r+=1;}
 if x%y == $rem {r+=2;}
 if x>>s == $shr {r+=4;}
 ret r;
}
fn main()->i32 {ret calc($x,$y,$s);}
EOF
  "$ROOT/kru" fast-build "$T/prog.kru" "$T/prog.elf" >/dev/null
  set +e
  "$T/prog.elf" >/dev/null
  got=$?
  set -e
  if [ "$got" -ne 7 ]; then echo "u32 differential case $count rejected: $got, x=$x y=$y s=$s" >&2; exit 1; fi
  rm "$T/prog.elf"
  count=$((count+1))
done
printf 'R187 u32 differential: %s native executions matched shell oracle\n' "$count"
