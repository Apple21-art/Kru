#!/bin/sh
# Compile deliberate same-instruction def-use and opcode-provenance corruptions.
# The real native compiler, not a Python oracle, must fail before publication.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
for def in R226_NEGATIVE_DOM_TEST R226_NEGATIVE_OPCODE_TEST; do
 as --64 --defsym "$def=1" -I "$ROOT" -o "$T/test.o" compiler/machine/wide179.S
 ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$T/negative" "$T/test.o"
 for opts in '--ssa-opt' '--ssa-effect-opt' '--ssa-effects' '--ssa-check'; do
  rm -f "$T/invalid"
  if "$T/negative" tests/r224/phi_arithmetic.kru "$T/invalid" "$opts" >"$T/stdout" 2>"$T/stderr"; then
   echo "ERROR: native SSA accepted $def/$opts" >&2; exit 1
  fi
  [ ! -e "$T/invalid" ] || { echo "ERROR: invalid SSA published a file" >&2; exit 1; }
  grep -q 'invalid or unsupported wide Machine program' "$T/stderr" || { cat "$T/stderr" >&2; exit 1; }
  n=$((n+3))
 done
done
printf 'R226 SSA native corruption rejection: %s checks passed\n' "$n"
