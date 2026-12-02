#!/usr/bin/env bash
# Native-driver R75 acceptance. The *tested* compiler never uses a host C tool.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/../.." && pwd -P)
cd "$root"
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r75.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
inputs=(
  examples/showcase/01_mixed_integers.kru
  examples/showcase/04_control_flow.kru
  examples/showcase/08_function_composition.kru
  tests/conformance/fixtures/l0_modular.kru
)
for source in "${inputs[@]}"; do
  for mode in fast-build build object; do
    ./kru "$mode" "$source" "$work/native"
    KRU_FUSED=0 ./kru "$mode" "$source" "$work/old"
    cmp -s "$work/native" "$work/old" || { echo "R75 byte mismatch: $mode $source" >&2; exit 1; }
    if [[ $mode != object ]]; then "$work/native"; fi
  done
done
# Import path remains compatible with original source/module resolver.
./kru fast-build examples/showcase/06_local_library/main.kru "$work/import.elf"
KRU_FUSED=0 ./kru fast-build examples/showcase/06_local_library/main.kru "$work/import-old.elf"
cmp "$work/import.elf" "$work/import-old.elf"
"$work/import.elf"
# Verify pure native builds with all optional host compilers / coreutils hidden.
for mode in fast-build build object; do
  env -i PATH=/missing/host/tools ./kru "$mode" "${inputs[0]}" "$work/nohost.$mode"
  [[ -s "$work/nohost.$mode" ]]
done
# R0 seed must reproduce the native driver image exactly, no assembler involved.
source compiler/native_driver/pins.sh
printf '%s  %s\n' "$native75_digest" "$root/kru" | sha256sum --check --status
mkdir "$work/seed"
for chunk in compiler/native_driver/driver75.part*.hex; do
    part=${chunk##*.part}
    part=${part%.hex}
    pin="native75_part${part}_digest"
    printf '%s  %s\n' "${!pin}" "$chunk" | sha256sum --check --status
    compiler/bootstrap/seed/kru-seed.elf --exec "$work/seed" "part$part" < "$chunk"
done
cat "$work/seed"/part* > "$work/seed/kru"
cmp "$root/kru" "$work/seed/kru"
# Fail atomic on a bad compiler input and refuse symlinked outputs.
printf 'RETAIN ME' > "$work/existing"
printf 'fn main() -> i32 { ret no_such_value }\n' > "$work/bad.kru"
for mode in fast-build build object; do
  if ./kru "$mode" "$work/bad.kru" "$work/existing" > "$work/bad.log" 2>&1; then exit 1; fi
  [[ "$(cat "$work/existing")" == 'RETAIN ME' ]]
done
ln -s "$work/existing" "$work/output-link"
if ./kru fast-build "${inputs[0]}" "$work/output-link" >/dev/null 2>&1; then exit 1; fi
ln -s "$root/${inputs[0]}" "$work/input-link.kru"
if ./kru fast-build "$work/input-link.kru" "$work/unwanted" >/dev/null 2>&1; then exit 1; fi
[[ ! -e "$work/unwanted" ]]
# A changed source bundle or executable must fail closed without clobbering output.
mkdir -p "$work/checkout"
cp -- kru "$work/checkout/kru"
cp -a -- compiler tools stdlib "$work/checkout/"
printf 'PRESERVED' > "$work/existing"
printf '\001' >> "$work/checkout/compiler/frontend/source37.bundle.hex"
if "$work/checkout/kru" fast-build "${inputs[0]}" "$work/existing" >/dev/null 2>&1;then
  echo 'R75 accepted corrupted source bundle' >&2;exit 1
fi
[[ "$(cat "$work/existing")" == 'PRESERVED' ]]
cp -- compiler/frontend/source37.bundle.hex "$work/checkout/compiler/frontend/source37.bundle.hex"
printf '\001' >> "$work/checkout/compiler/prebuilt/kru-fused74.elf"
if "$work/checkout/kru" fast-build "${inputs[0]}" "$work/existing" >/dev/null 2>&1;then
  echo 'R75 accepted corrupted fused executable' >&2;exit 1
fi
[[ "$(cat "$work/existing")" == 'PRESERVED' ]]
# Missing *reconstructed* bootstrap cache must not change results or require rebuild.
rm -f "$work/checkout/compiler/prebuilt/kru-fused74.elf"
"$work/checkout/kru" fast-build "${inputs[0]}" "$work/recovered"
cmp "$work/recovered" "$work/nohost.fast-build"
# There must be no abandoned native temporary files.
if compgen -G "$work/*.kru-tmp-*" >/dev/null; then
  echo 'R75 left temporary output files' >&2;exit 1
fi
printf 'R75 PASS: native direct/linked/object parity, imports, no-host builds, R0 image, tamper rejection, fail-atomic, recovery\n'
