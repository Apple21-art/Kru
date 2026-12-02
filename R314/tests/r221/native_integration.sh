#!/bin/sh
# R221: post-optimizer live-CFG must-definition proof, fail-safe publish,
# independent fault injection, umask preservation, ABI/math/ownership/IO.
# The compiler itself is native assembly; GNU as/ld are only test-build tools.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R221_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R220_REF:-"$ROOT/tests/r221/r220-reference"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
checks=0
fail(){ echo "R221 regression FAIL: $*" >&2; exit 1; }
for mode in opt debug baseline combined; do
 flags=''
 case "$mode" in debug) flags='--debug';; baseline) flags='--baseline';; combined) flags='--debug --baseline';; esac
 for spec in 'tests/r218/sqrt_exact.kru:87' 'tests/r218/linux_syscall6.kru:83' 'tests/r218/chain_fp.kru:89' 'tests/r220/console_eof.kru:78' 'tests/r221/live_definition.raw:2'; do
   path=${spec%%:*}; expected=${spec##*:}
   rm -f "$T/new.elf" "$T/old.elf"
   legacy=--legacy
   case "$mode" in debug|combined) legacy=;; esac
   "$BIN" "$ROOT/$path" "$T/new.elf" $legacy $flags || fail "new compile $path/$mode"
   "$REF" "$ROOT/$path" "$T/old.elf" $flags || fail "reference compile $path/$mode"
   cmp -s "$T/new.elf" "$T/old.elf" || fail "changed machine code for $path/$mode"
   checks=$((checks+3))
   set +e
   "$T/new.elf" </dev/null >"$T/new.stdout" 2>"$T/new.stderr"; nr=$?
   "$T/old.elf" </dev/null >"$T/old.stdout" 2>"$T/old.stderr"; or=$?
   set -e
   [ "$nr" -eq "$expected" ] && [ "$or" -eq "$expected" ] || fail "runtime $path/$mode new=$nr old=$or expected=$expected"
   cmp -s "$T/new.stdout" "$T/old.stdout" || fail "stdout $path/$mode"
   cmp -s "$T/new.stderr" "$T/old.stderr" || fail "stderr $path/$mode"
   checks=$((checks+3))
 done
 # Invalid typed input is rejected before ever creating the destination.
 rm -f "$T/rejected.elf"
 if "$BIN" "$ROOT/tests/r219/raw_bad_count_type.raw" "$T/rejected.elf" $flags >"$T/output" 2>&1; then fail "accepted invalid IR/$mode"; fi
 [ ! -e "$T/rejected.elf" ] || fail "published invalid ELF/$mode"
 checks=$((checks+2))
done
# The old behavior (exclusive create and refusal to overwrite) is preserved.
printf 'original output\n' > "$T/existing.elf"
if "$BIN" "$ROOT/tests/r221/live_definition.raw" "$T/existing.elf" >"$T/out" 2>&1; then fail 'overwrote existing file'; fi
[ "$(cat "$T/existing.elf")" = 'original output' ] || fail 'changed existing output'
checks=$((checks+2))
# The temporary output is nonexecutable; at publication mode respects umask.
for mask in 022 077; do
 rm -f "$T/mode.elf"
 (umask "$mask"; "$BIN" "$ROOT/tests/r221/live_definition.raw" "$T/mode.elf") || fail "umask build $mask"
 actual=$(stat -c %a "$T/mode.elf")
 case "$mask" in 022) expected=755;; 077) expected=700;; esac
 [ "$actual" = "$expected" ] || fail "umask $mask produced $actual, wanted $expected"
 checks=$((checks+2))
done
# Deliberately break the optimizer: delete record zero, which defines the
# value read by the very next live RET. Postoptimizer proof MUST reject it.
# This conditional assembly is disabled in the production compiler binary.
as --64 -I "$ROOT" --defsym R221_VERIFY_NEGATIVE_TEST=1 -o "$T/fault.o" "$ROOT/compiler/machine/wide179.S" || fail 'fault compiler assembly'
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$T/fault.compiler" "$T/fault.o" || fail 'fault compiler link'
rm -f "$T/fault.elf"
if "$T/fault.compiler" "$ROOT/tests/r221/live_definition.raw" "$T/fault.elf" >"$T/out" 2>&1; then fail 'deleted live definition was accepted'; fi
[ ! -e "$T/fault.elf" ] || fail 'fault compiler published unverified ELF'
checks=$((checks+3))
# Runtime instruction profile and no debug section in a release executable.
"$BIN" "$ROOT/tests/r218/chain_fp.kru" "$T/isa.elf" --baseline || fail 'baseline source'
if readelf -SW "$T/isa.elf" | grep -q '\.debug_frame'; then fail 'debug unwind section in optimized release'; fi
if objdump -d "$T/isa.elf" | grep -Eqi '^[[:space:]]*[[:xdigit:]]+:[[:space:]]+([[:xdigit:]]{2}[[:space:]]+)+(v[a-z0-9]+|lzcnt|tzcnt|popcnt)([[:space:]]|$)'; then fail 'nonbaseline instructions in baseline mode'; fi
checks=$((checks+3))
printf 'R221 postoptimization proof, fault injection, publication and differential: %s checks passed\n' "$checks"
