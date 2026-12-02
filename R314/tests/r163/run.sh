#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 tests/r163/modules.py
python3 tests/pack163/test_pack.py
python3 tests/pack163/fixtures.py
printf 'R163 PASS: module parity/integrity, split proofs, ABI/bounds and compaction\n'
