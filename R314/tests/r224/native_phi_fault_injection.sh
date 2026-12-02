#!/bin/sh
# Developer-only fail-closed proof. Deliberately corrupt one incoming PHI CFG
# predecessor in a TEST BINARY, then require rejection before ELF publication.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
as --64 --defsym R224_NEGATIVE_PHI_TEST=1 -I "$ROOT" -o "$T/bad.o" compiler/machine/wide179.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$T/bad-phi-compiler" "$T/bad.o"
if "$T/bad-phi-compiler" tests/r224/same_branch_join.kru "$T/poison.elf" --ssa-opt >"$T/out" 2>"$T/err"; then
 echo 'R224 ERROR: forged SSA predecessor was accepted' >&2
 exit 1
fi
[ ! -e "$T/poison.elf" ] || { echo 'R224 ERROR: published an ELF for invalid SSA' >&2; exit 1; }
grep -q 'invalid or unsupported wide Machine program' "$T/err" || { cat "$T/err" >&2; exit 1; }
echo 'R224 native forged-PHI fail-closed test: 3 checks passed'
