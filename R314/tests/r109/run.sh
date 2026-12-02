#!/usr/bin/env bash
# Native-only acceptance, no host assembler/compiler/interpreter allowed.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru109-native.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
./kru runtime object lowmul109 "$work/one.o"
./kru runtime object lowmul109 "$work/two.o"
cmp "$work/one.o" "$work/two.o"
printf '%s  %s\n' '316f06e1f4f3a39235955348b07e8fdd1ef6de177980b856b225ae5ea2d71241' "$work/one.o" | sha256sum -c --status -
./kru fast-build tests/r95/affine-u64.kru "$work/check"
"$work/check"
printf 'R109 native bootstrap/object/compiler smoke PASS (gcc/clang/ld/as/python blocked)\n'
