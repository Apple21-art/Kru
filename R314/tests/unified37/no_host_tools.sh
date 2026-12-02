#!/usr/bin/env bash
# Cold extraction proves all supported production paths need no host toolchain.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-no-host.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/project with spaces" "$work/blocked"
for item in kru compiler tools runtime stdlib;do cp -a "$item" "$work/project with spaces/";done
for tool in cc gcc clang as ld nasm strip objcopy make python python3;do
  printf '#!/bin/sh\necho "forbidden host tool: %s" >&2\nexit 97\n' "$tool" > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
project="$work/project with spaces"
"$project/kru" native-bootstrap
cat > "$work/main.kru" <<'KRU'
use math::int::max as higher;
pub fn main()->i32 {assert_equal(higher(42,21),42);ret 0}
KRU
"$project/kru" check "$work/main.kru"
"$project/kru" build "$work/main.kru" "$work/a.elf"
"$project/kru" typed-fnir "$work/main.kru" "$work/main.fn150"
"$project/kru" fnir-machine "$work/main.fn150" "$work/main.machine"
"$project/kru" fnir-build "$work/main.fn150" "$work/fn.elf"
"$work/fn.elf"
"$work/a.elf"
"$project/kru" object "$work/main.kru" "$work/program.o"
"$project/kru" link "$work/b.elf" "$work/program.o"
cmp "$work/a.elf" "$work/b.elf"
"$project/kru" runtime list > "$work/list"
objects=0
while IFS= read -r name;do
  "$project/kru" runtime object "$name" "$work/new.o"
  "$project/kru" "$name-object" "$work/alias.o"
  cmp "$work/new.o" "$work/alias.o"
  objects=$((objects+1))
done < "$work/list"
printf '\001\000\000\000\002\000\000\000' > "$work/a.bin"
printf '\003\000\000\000\004\000\000\000' > "$work/b.bin"
printf '\004\000\000\000\006\000\000\000' > "$work/expected.bin"
"$project/kru" numeric i32-add "$work/a.bin" "$work/b.bin" "$work/c.bin"
cmp "$work/c.bin" "$work/expected.bin"
printf 'No-host-tools PASS: cold bootstrap, spaced paths, typed source/imports, native function-local IR, object/link parity, %s runtime objects and aliases, numeric streaming\n' "$objects"
