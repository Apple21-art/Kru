#!/bin/sh
set -eu
cd "$(dirname "$0")/../../.."
sh tools/experimental/r287/rebuild.sh
python3 tests/r284/test_native_ssa_machine.py tools/experimental/r287/kru-ssa-machine-r287
python3 tools/experimental/r287/run_retained_regressions.py
python3 tools/experimental/r287/test_four_rhs.py
python3 tools/experimental/r287/test_dead_defs.py
python3 tools/development/verify_tree.py
