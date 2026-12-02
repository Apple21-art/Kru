#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
root=$PWD
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
# An untouched extraction must support check before build/bootstrap.
cold="$work/cold\name"
mkdir "$cold"
for path in kru compiler tools stdlib runtime VERSION; do cp -a "$path" "$cold/"; done
printf 'pub fn main()->i32 {assert_equal(21*2,42);ret 0}\n' > "$work/ok.kru"
"$cold/kru" check "$work/ok.kru"
release=$(head -n1 "$root/VERSION")
[[ $("$cold/kru" --version) == "Kru $release"* ]]
# A bad input must never replace an existing output, including intermediates.
printf 'ORIGINAL' > "$work/out"
printf 'pub fn main()->i32 {ret missing}\n' > "$work/bad.kru"
for command in build typed-hir typed-ssa typed-machine; do
 if ./kru "$command" "$work/bad.kru" "$work/out" >/dev/null 2>&1; then exit 1; fi
 [[ $(cat "$work/out") == ORIGINAL ]]
done
./kru build "$work/ok.kru" "$work/a"
./kru build "$work/ok.kru" "$work/b"
cmp "$work/a" "$work/b"
"$work/a"
# A corrupt cached executable must be rebuilt; a corrupt source bundle rejected.
"$cold/kru" bootstrap
printf corrupt > "$cold/build/bootstrap/kru-source37.elf"
"$cold/kru" bootstrap
cmp "$cold/build/bootstrap/kru-source37.elf" "$cold/compiler/prebuilt/kru-source37.elf"
"$cold/kru" build "$work/ok.kru" "$work/rebuilt"
cmp "$work/a" "$work/rebuilt"
printf corrupt >> "$cold/compiler/frontend/source37.bundle.hex"
printf ORIGINAL > "$work/rebuilt"
if "$cold/kru" build "$work/ok.kru" "$work/rebuilt" >/dev/null 2>&1; then exit 1; fi
[[ $(cat "$work/rebuilt") == ORIGINAL ]]
cp "$root/compiler/frontend/source37.bundle.hex" "$cold/compiler/frontend/source37.bundle.hex"
printf corrupt >> "$cold/compiler/machine/machine37.bundle.hex"
if "$cold/kru" build "$work/ok.kru" "$work/rebuilt" >/dev/null 2>&1;then exit 1;fi
[[ $(cat "$work/rebuilt") == ORIGINAL ]]
ln -s "$work/a" "$work/link"
if ./kru build "$work/ok.kru" "$work/link" >/dev/null 2>&1; then exit 1; fi
./kru runtime list > "$work/libraries"
[[ $(wc -l < "$work/libraries") == 19 ]]
grep -qx linalg152 "$work/libraries"
grep -qx science160 "$work/libraries"
grep -qx science164 "$work/libraries"
grep -qx crypto169 "$work/libraries"
grep -qx cryptoaead169 "$work/libraries"
grep -qx cryptox169 "$work/libraries"
grep -qx kfp169 "$work/libraries"
printf 'CLI PASS: cold check, version, atomic publication, deterministic output, corrupt cache recovery, bundle integrity, symlinks\n'
