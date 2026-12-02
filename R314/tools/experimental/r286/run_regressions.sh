#!/bin/sh
set -eu
cd "$(dirname "$0")/../../.."
sh tools/experimental/r286/rebuild.sh
python3 tests/r284/test_native_ssa_machine.py tools/experimental/r286/kru-ssa-machine-r286
python3 tools/experimental/r286/run_r285_regressions.py
python3 tools/experimental/r286/test_dual_rhs.py
python3 tools/development/verify_tree.py
