#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 tests/r145/evaluator.py
python3 tests/r145/workspace_model.py
python3 tests/r145/huge_query.py
python3 tests/r145/guarded.py
python3 tests/r145/mutations.py
