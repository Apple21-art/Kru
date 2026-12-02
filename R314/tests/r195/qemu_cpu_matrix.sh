#!/bin/sh
# Optional cross-generation check for R195-generated x86-64 Linux code.
# This script is NOT evidence of emulation unless it prints PASS for a model.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
if ! command -v qemu-x86_64 >/dev/null 2>&1; then
  echo 'SKIP R195 QEMU CPU matrix: qemu-x86_64 unavailable'
  exit 0
fi
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
cat > "$T/source.kru" <<'KRU'
fn step(a:i32,b:i32,c:i32)->i32 {
 var i:i32=0;
 var s:i32=9;
 while i<30 {s+=a+b+c+i; i+=1;}
 ret s;
}
fn main()->i32 {ret step(3,5,7);}
KRU
"$ROOT/kru-wide180" "$T/source.kru" "$T/generated.elf"
set +e
"$T/generated.elf"; native=$?
set -e
count=0
models=$(qemu-x86_64 -cpu help 2>&1 || true)
for model in qemu64 phenom Nehalem Haswell max; do
  printf '%s\n' "$models" | grep -Eq "(^|[[:space:]])${model}([[:space:]]|$)" || {
    echo "SKIP QEMU model not advertised: $model"
    continue
  }
  set +e
  qemu-x86_64 -cpu "$model" "$T/generated.elf"
  got=$?
  set -e
  if [ "$got" -ne "$native" ]; then
    echo "FAIL QEMU model=$model: $got != native $native" >&2
    exit 1
  fi
  echo "PASS QEMU model=$model exit=$got"
  count=$((count+1))
done
[ "$count" -gt 0 ] || { echo 'SKIP: QEMU does not advertise chosen models'; exit 0; }
echo "R195 QEMU CPU models: $count executed and matched host exit result"
