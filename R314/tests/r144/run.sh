#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 tests/r144/radix.py
python3 tests/r144/guarded_public.py
