#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 tests/r143/oracle.py
python3 tests/r143/guards.py
