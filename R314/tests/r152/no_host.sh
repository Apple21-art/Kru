#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
w=$(mktemp -d)
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for t in cc gcc clang as ld nasm strip objcopy python python3 make;do
 printf '#!/bin/sh\nprintf "forbidden\\n" >> "%s"\nexit 97\n' "$w/calls" > "$w/blocked/$t"
 chmod +x "$w/blocked/$t"
done
export PATH="$w/blocked:$PATH"
./kru runtime object linalg152 "$w/math.o"
./kru linalg152-object "$w/alias.o"
cmp "$w/math.o" "$w/alias.o"
./build/bootstrap/kru-seed.elf --exec "$w" demo < examples/native/linalg152.elf.hex
"$w/demo"
[[ ! -e $w/calls ]]
echo 'Native matrix reconstruction and freestanding guarded example PASS: zero forbidden host calls'
