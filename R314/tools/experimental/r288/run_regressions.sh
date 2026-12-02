#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
sh "$ROOT/tools/experimental/r288/rebuild.sh"
python3 "$ROOT/tests/r288/test_source_machine.py"
