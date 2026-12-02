#!/usr/bin/env bash
# R74 production fused compiler and R73 standalone parity, deterministic and fail-closed.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/../.." && pwd -P)
cd "$root"
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r74.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
for source in examples/showcase/{01_mixed_integers,02_recursion,03_compile_time_layout,04_control_flow,05_standard_library,06_local_library/main,07_signed_constants,08_function_composition,09_power_of_two_math,10_constant_division}.kru;do
  name=$(basename "${source%.kru}")
  ./kru fast-build "$source" "$work/$name.new"
  KRU_FUSED=0 ./kru fast-build "$source" "$work/$name.old"
  cmp -s "$work/$name.new" "$work/$name.old" || { echo "R74 direct mismatch: $name" >&2;exit 1; }
  "$work/$name.new"
done
source=tests/conformance/fixtures/l0_modular.kru
for command in build object;do
  ./kru "$command" "$source" "$work/$command.new"
  KRU_FUSED=0 ./kru "$command" "$source" "$work/$command.old"
  cmp "$work/$command.new" "$work/$command.old"
done
# The first-party fused binary is reconstructed from R0 seed when missing.
mkdir -p "$work/checkout"
cp -- kru "$work/checkout/kru"
cp -R -- compiler tools stdlib "$work/checkout/"
rm "$work/checkout/compiler/prebuilt/kru-fused74.elf"
"$work/checkout/kru" fast-build "$source" "$work/reconstructed"
cmp "$work/reconstructed" "$work/01_mixed_integers.new" >/dev/null 2>&1 && { echo 'Unexpected equal source comparison' >&2;exit 1; } || :
./kru fast-build "$source" "$work/control"
cmp "$work/reconstructed" "$work/control"
sha256sum "$work/checkout/compiler/prebuilt/kru-fused74.elf" >/dev/null
# A changed executable must never be executed.
printf '\001' >> "$work/checkout/compiler/prebuilt/kru-fused74.elf"
if "$work/checkout/kru" fast-build "$source" "$work/unsafe" >"$work/tampered.log" 2>&1;then
  echo 'R74 accepted changed fused image' >&2;exit 1
fi
grep -qi 'hash mismatch' "$work/tampered.log"
[[ ! -e "$work/unsafe" ]]
# Missing fused binary plus tampered seed hex must fail closed.
rm "$work/checkout/compiler/prebuilt/kru-fused74.elf"
printf '\001' >> "$work/checkout/compiler/fused/fused74.part1.hex"
if "$work/checkout/kru" fast-build "$source" "$work/unsafe2" >"$work/tampered2.log" 2>&1;then
  echo 'R74 reconstructed from a corrupt R0 image chunk' >&2;exit 1
fi
grep -qi 'pin mismatch' "$work/tampered2.log"
[[ ! -e "$work/unsafe2" ]]
# Malformed input returns failure without a bogus ELF.
printf 'fn main() -> i32 { ret broken_symbol }\n' > "$work/malformed.kru"
if ./kru fast-build "$work/malformed.kru" "$work/bad" 2> "$work/malformed.log";then
  echo 'R74 accepted invalid source' >&2;exit 1
fi
[[ ! -e "$work/bad" ]]
# Runs with host-toolchain commands deliberately out of PATH.
bash tests/unified37/no_host_tools.sh >/dev/null
printf 'R74 PASS: 10 showcase parities, linked/object parity, R0 cold reconstruction, corruption rejection, malformed input, no-host build\n'
