#!/usr/bin/env bash
# R73: no-cache pinned native compilation, integrity checking, source-only fallback.
set -euo pipefail
# R73 compatibility assertions exercise the intentionally preserved standalone path.
export KRU_FUSED=0
root=$(cd -- "$(dirname -- "$0")/../.." && pwd -P)
cd "$root"
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r73.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
source_file=tests/conformance/fixtures/l0_modular.kru
./kru fast-build "$source_file" "$work/direct"
./kru build "$source_file" "$work/linked"
"$work/direct"
cmp -s "$work/direct" "$work/linked" && {
  echo 'R73 expected ELF stack-header alignment difference' >&2; exit 1;
}
KRU_STAGE_FLOW=files ./kru fast-build "$source_file" "$work/files"
cmp "$work/direct" "$work/files"
# Modules remain supported through the original library resolver.
./kru fast-build examples/showcase/06_local_library/main.kru "$work/imported"
./kru run "$source_file" "$work/ran"
./kru fast-run "$source_file" "$work/fast-ran"
cmp "$work/linked" "$work/ran"
cmp "$work/direct" "$work/fast-ran"
"$work/imported"
./kru run "$source_file" "$work/ran"
./kru fast-run "$source_file" "$work/fast-ran"
cmp "$work/linked" "$work/ran"
cmp "$work/direct" "$work/fast-ran"
# A standalone checkout with no restored stage cache must compile without
# bootstrapping, recreating or copying the cache stages.
mkdir -p "$work/checkout"
cp -- ./kru "$work/checkout/kru"
cp -R -- compiler tools stdlib "$work/checkout/"
"$work/checkout/kru" fast-build "$source_file" "$work/cacheless"
cmp "$work/direct" "$work/cacheless"
[[ ! -e "$work/checkout/build/bootstrap/kru-source37.elf" ]]
# Changed packaged executable bytes must be rejected *before* execution.
printf tampered >> "$work/checkout/compiler/prebuilt/kru-machine37.elf"
if "$work/checkout/kru" fast-build "$source_file" "$work/unsafe" > "$work/tamper.log" 2>&1;then
  echo 'R73 accepted a tampered compiler stage' >&2;exit 1
fi
grep -q 'hash mismatch' "$work/tamper.log"
[[ ! -e "$work/unsafe" ]]
# Missing prebuilt stage is NOT silently trusted: it reconstructs from the
# genuine R0/R2 seed and pinned source bundle instead.
cp -- "$root/compiler/prebuilt/kru-machine37.elf" "$work/checkout/compiler/prebuilt/kru-machine37.elf"
rm -- "$work/checkout/compiler/prebuilt/kru-machine37.elf"
"$work/checkout/kru" fast-build "$source_file" "$work/fallback"
cmp "$work/direct" "$work/fallback"
[[ -x "$work/checkout/compiler/prebuilt/kru-machine37.elf" ]]
cmp "$root/compiler/prebuilt/kru-machine37.elf" "$work/checkout/compiler/prebuilt/kru-machine37.elf"
# Full-bootstrap proof is never removed to achieve this speedup.
[[ -x "$root/compiler/bootstrap/seed/kru-seed.elf" ]]
[[ -x "$root/compiler/bootstrap/image/kru-image.elf" ]]
printf 'R73 PASS: cacheless pinned build, tamper rejection, first-party fallback, imports and linked parity\n'
