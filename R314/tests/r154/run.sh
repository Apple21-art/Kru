#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 -m unittest tests.r154.test_residual -v
python3 -m tests.r154.stack
python3 tools/development/mutate154.py
