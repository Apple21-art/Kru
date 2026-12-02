#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 tests/r124/test_typed_pair.py --cases 400
bash tests/r123/run.sh >/dev/null
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r124.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
# No host toolchain, Python, C, assembler, linker, or LLVM on build path.
for f in tests/r121/fixtures/*.kru; do
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$f" "$w/result"
  "$w/result"
done
printf 'R124 PASS: 400 independent typed full-width/spill cases, 60 additional typed cases, fail-closed adversarial ABI witnesses, deep tail chain, R123 compatibility, native bootstrap\n'
