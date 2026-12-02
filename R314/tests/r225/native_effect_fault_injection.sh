#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
fail() { echo "R225 fault injection FAIL: $*" >&2; exit 1; }
for kind in effect phi; do
  flag=R225_NEGATIVE_EFFECT_TEST
  [ "$kind" = phi ] && flag=R224_NEGATIVE_PHI_TEST
  as --64 --defsym "$flag"=1 -I "$ROOT" -o "$T/$kind.o" compiler/machine/wide179.S
  ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$T/$kind-wide" "$T/$kind.o"
  for opt in --ssa-effects --ssa-effect-opt; do
    rm -f "$T/out"
    if "$T/$kind-wide" tests/r223/phi_join.kru "$T/out" "$opt" >"$T/stdout" 2>"$T/stderr"; then
      fail "$kind mutation accepted in $opt"
    fi
    [ ! -e "$T/out" ] || fail "$kind mutation published an output file"
  done
done
echo 'R225 native effect/PHI corruption: 8 fail-closed checks passed'
