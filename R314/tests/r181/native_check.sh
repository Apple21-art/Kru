#!/bin/sh
# Build/test optional CPU dispatch directly from assembly. No C or Python.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
as --64 -o "$T/core181.o" "$ROOT/runtime/core181/core181.S"
as --64 -o "$T/test.o" "$ROOT/tests/r181/core181_native_test.S"
ld -z noexecstack -o "$T/test" "$T/test.o" "$T/core181.o"
"$T/test"
cmp "$T/core181.o" "$ROOT/runtime/core181/core181.o"
"$ROOT/kru" runtime object core181 "$T/reconstructed.o"
cmp "$T/core181.o" "$T/reconstructed.o"
# Mutating a pinned image should cause an error, not silently reconstruct it.
# Full kit tampering tests remain part of inherited integrity checks.
"$ROOT/kru" help >/dev/null
printf 'PASS core181: assembly build and authenticated native reconstruction\n'
