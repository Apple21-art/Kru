#!/usr/bin/env bash
set -euo pipefail
# R72.1 compatibility assertions intentionally exercise standalone pinned stages.
export KRU_FUSED=0
root=$(cd -- "$(dirname "$0")/../.." && pwd -P)
cd "$root"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/kru-r72_1.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
source='tests/conformance/fixtures/l0_modular.kru'
./kru build "$source" "$tmp/linked"
./kru fast-build "$source" "$tmp/direct"
./kru object "$source" "$tmp/program.o"
./kru link "$tmp/relinked" "$tmp/program.o"
cmp "$tmp/linked" "$tmp/relinked"
"$tmp/linked"; "$tmp/direct"
# Both must be executable, static PIEs with matching code/data; GNU_STACK
# p_align may differ because native direct emission skips the linker.
[[ $(stat -c %s "$tmp/linked") == "$(stat -c %s "$tmp/direct")" ]]
if ! cmp -s "$tmp/linked" "$tmp/direct"; then
  # The only permitted difference is the ELF GNU_STACK p_align at byte 169.
  diff=$(cmp -l "$tmp/linked" "$tmp/direct" || :)
  [[ $diff =~ ^[[:space:]]*169[[:space:]] && $diff != *$'\n'* ]] || {
    echo "Unexpected direct vs linked ELF difference: $diff" >&2;exit 1;
  }
fi
KRU_STAGE_FLOW=files ./kru fast-build "$source" "$tmp/slow-direct"
cmp "$tmp/direct" "$tmp/slow-direct"
./kru check "$source" >/dev/null
# Cold cache reconstruction from only pinned shipped byte images, in a
# fresh copy of the small source tree. Never mutate the project release.
mkdir -p "$tmp/checkout" "$tmp/checkout/compiler" "$tmp/checkout/build"
cp -- ./kru "$tmp/checkout/kru"
cp -R -- tools "$tmp/checkout/tools"
cp -R -- compiler/. "$tmp/checkout/compiler/"
cp -R -- stdlib "$tmp/checkout/stdlib"
rm -rf "$tmp/checkout/build/bootstrap"
"$tmp/checkout/kru" fast-build "$source" "$tmp/cold.elf"
cmp "$tmp/direct" "$tmp/cold.elf"
# Unverified compiler binary must NEVER run if no prior trusted cache.
rm -f "$tmp/checkout/build/bootstrap/kru-machine37.elf"
printf 'tamper' >> "$tmp/checkout/compiler/prebuilt/kru-machine37.elf"
if "$tmp/checkout/kru" fast-build "$source" "$tmp/should-not-build" > "$tmp/log" 2>&1;then
  echo 'FAIL: tampered prebuilt stage accepted' >&2;exit 1
fi
grep -q 'hash mismatch' "$tmp/log"
printf 'R72.1 PASS: stream/direct parity, static PIE, first-party cold stage restore, tamper fail-closed\n'
