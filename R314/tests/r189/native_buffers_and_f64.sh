#!/bin/sh
# R189 acceptance updated for R193+ capacity semantics: the historical
# 1 MiB allocation ceiling was intentionally removed in R193. This POSIX
# shell supplies only an independent execution/oracle harness.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
run() {
  name=$1 want=$2
  "$ROOT/kru" fast-build "$T/$name.kru" "$T/$name.elf" >"$T/stdout" 2>"$T/stderr" || {
    echo "FAIL compile $name" >&2; cat "$T/stderr" >&2; exit 1;
  }
  set +e
  "$T/$name.elf" >"$T/output"
  got=$?
  set -e
  [ "$got" -eq "$want" ] || { echo "FAIL $name: $got != $want" >&2; exit 1; }
  N=$((N+1))
}
invalid() {
  name=$1
  if "$ROOT/kru" wide-build "$T/$name.kru" "$T/$name.elf" >/dev/null 2>&1; then
    echo "FAIL invalid source compiled: $name" >&2; exit 1
  fi
  [ ! -e "$T/$name.elf" ] || { echo "FAIL invalid output published: $name" >&2; exit 1; }
  N=$((N+1))
}
for name in indexed float float_ieee; do
  cp "$ROOT/tests/r189/$name.kru" "$T/$name.kru"
done
run indexed 122
run float 77
run float_ieee 0
# Native zero initialization, named reads/writes, and cross-function handle use.
cat >"$T/zero.kru" <<'KRU'
fn main()->i32 { let a:buffer=buf(128); ret a[127]; }
KRU
run zero 0
cat >"$T/cross.kru" <<'KRU'
fn put(a:buffer)->i32 { a[1]=89; ret 0; }
fn retrieve(a:buffer)->i32 { ret a[1]; }
fn main()->i32 { let a:buffer=buf(2); let done:i32=put(a); ret retrieve(a); }
KRU
run cross 89
cat >"$T/alias.kru" <<'KRU'
fn main()->i32 {
  let a:buffer=buf(2); let b:buffer=buf(2);
  a[1]=27; b[1]=39;
  if a==b {ret 255;}
  ret a[1]+b[1];
}
KRU
run alias 66
cat >"$T/bytes_named.kru" <<'KRU'
fn main()->i32 {let a:buffer=buf(4); set(a,0,91); ret get(a,0);}
KRU
run bytes_named 91
# Traps are observable and must survive dead-value elimination.
for spec in 'negindex:-1:8:2' 'upper:8:8:2' 'zero:0:0:2' \
            'badbyte:0:8:256' 'negb:0:8:-1'; do
  name=${spec%%:*}; rest=${spec#*:}; idx=${rest%%:*}; rest=${rest#*:}; len=${rest%%:*}; byte=${rest##*:}
  if [ "$name" = limit ]; then
    printf 'fn main()->i32 { let a:buffer=buf(%s); ret 0; }\n' "$len" >"$T/$name.kru"
  else
    printf 'fn main()->i32 { let a:buffer=buf(%s); a[%s]=%s; ret 0; }\n' "$len" "$idx" "$byte" >"$T/$name.kru"
  fi
  run "$name" 101
done
# The R193 native compiler accepts allocations above the former 1 MiB gate;
# do not keep asserting a trap for behavior that was deliberately expanded.
cat >"$T/above_mib.kru" <<'KRU'
fn main()->i32 { let a:buffer=buf(1048577); a[1048576]=67; ret a[1048576]; }
KRU
run above_mib 67
cat >"$T/forged.kru" <<'KRU'
fn main()->i32 { let a:buffer=123; ret 0; }
KRU
invalid forged
cat >"$T/typed.kru" <<'KRU'
fn main()->i32 {let a:buffer=buf(8); set(a,0,a); ret 0;}
KRU
invalid typed
cat >"$T/fp_unsupported.kru" <<'KRU'
fn main()->i32 {let a:f64=3.14; ret 0;}
KRU
invalid fp_unsupported
# 160 deterministic, dynamic byte-array fixtures. Runtime loop variables stop
# the optimizer from reducing these to compile-time constants.
i=1
while [ "$i" -le 160 ]; do
  len=$(( i % 48 + 1 ))
  seed=$(( (i * 37 + 11) % 256 ))
  stride=$(( i % 13 + 1 ))
  {
    printf 'fn main()->i32 {\n'
    printf '  let b:buffer=buf(%s);\n' "$len"
    printf '  var i:=0; var sum:=0;\n'
    printf '  while i<%s {\n' "$len"
    printf '    b[i]=(i*%s+%s)%%256;\n' "$stride" "$seed"
    printf '    sum+=b[i]; i+=1;\n'
    printf '  }\n'
    printf '  ret sum;\n}\n'
  } >"$T/generated.kru"
  j=0; expected=0
  while [ "$j" -lt "$len" ]; do
    expected=$(( expected + (j*stride+seed)%256 ))
    j=$((j+1))
  done
  cp "$T/generated.kru" "$T/dynamic.kru"
  rm -f "$T/dynamic.elf"
  run dynamic $((expected % 256))
  rm -f "$T/dynamic.elf"
  i=$((i+1))
done
printf 'R189 native buffers/f64: %s checks passed\n' "$N"
