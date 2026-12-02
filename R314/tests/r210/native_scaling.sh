#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R210_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ printf 'R210 FAIL: %s\n' "$*" >&2; exit 1; }
generate(){
 name=$1; cnt=$2
 awk -v n="$cnt" 'BEGIN {
 print "fn main()->i32 {var x:i32=0;"
 for (i=0;i<n;i++) print "x=x+1;"
 print "ret x;}"
 }' >"$T/$name.kru"
}
generate oldbreak 1900
generate nearcap 5300
generate overcap 5500
awk 'BEGIN {print "fn main()->i32 {ret large();}"
 print "fn small()->i32 {ret 7;}"
 print "fn large()->i32 {var x:i32=0;"
 for(i=0;i<2200;i++) print "x=x+1;"
 print "ret x;}"
}' >"$T/realloc.kru"
awk 'BEGIN {print "fn main()->i32 {var x:i32=0; while x<1 {"
 for (i=0;i<1450;i++) print "x=x+1;"
 print "} ret x;}"
 }' >"$T/backedge.kru"
for mode in opt debug baseline combined; do
  flags=''
  case "$mode" in debug) flags='--debug';; baseline) flags='--baseline';; combined) flags='--debug --baseline';; esac
  for name in oldbreak nearcap realloc backedge; do
    "$BIN" "$T/$name.kru" "$T/$name-$mode.elf" $flags || fail "compile $name / $mode"
    n=$((n+1))
    case "$name" in oldbreak) expected=108;; nearcap) expected=180;; realloc) expected=152;; backedge) expected=170;; esac
    set +e
    "$T/$name-$mode.elf" >/dev/null 2>"$T/error"
    result=$?
    set -e
    [ "$result" -eq "$expected" ] || fail "$name / $mode returned $result not $expected: $(cat "$T/error")"
    n=$((n+1))
  done
  if "$BIN" "$T/overcap.kru" "$T/overcap-$mode.elf" $flags 2>"$T/neg.err"; then
    fail "accepted over-limit source $mode"
  fi
  n=$((n+1))
  [ ! -e "$T/overcap-$mode.elf" ] || fail "published invalid output for $mode"
  n=$((n+1))
done
if command -v readelf >/dev/null 2>&1; then
  readelf -SW "$T/nearcap-debug.elf" | grep -q '\.debug_line' || fail 'missing debug_line for large source'
  n=$((n+1))
  readelf -SW "$T/nearcap-debug.elf" | grep -q '\.debug_frame' || fail 'missing debug_frame for large source'
  n=$((n+1))
fi
printf 'R210 source scaling, demand-mapped verifier, multiform, CFG and bounds: %s checks passed\n' "$n"
