#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
sh "$ROOT/tools/experimental/r290/rebuild.sh"
PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/tests/r290/test_runtime_source.py"
PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/tests/r289_test_source_cfg.py"
PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/tests/r289_test_compact_elf.py"
PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/tests/r288/test_source_machine.py"
PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/tests/r289_release_safety.py"
