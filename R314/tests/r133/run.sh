#!/usr/bin/env bash
# Bounded default suite; --full enables the larger adversarial source batches.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 tests/r133/negative.py
if [[ ${1:-} == --full ]];then
  python3 tests/r133/swarm_f64.py --cases 512 --workers 8 --output evidence/r133/swarm_full.json
  python3 tests/r133/chains.py --cases 128 --workers 8 --output evidence/r133/chains.json
  python3 tests/r133/ir_fuzz_f64.py --cases 900 --workers 8 --output evidence/r133/ir_f64_fuzz.json
else
  python3 tests/r133/swarm_f64.py --cases 64 --workers 6 --output evidence/r133/swarm_smoke.json
  python3 tests/r133/chains.py --cases 32 --workers 6 --output evidence/r133/chains_smoke.json
  python3 tests/r133/ir_fuzz_f64.py --cases 180 --workers 6 --output evidence/r133/ir_f64_fuzz_smoke.json
fi
printf 'R133 PASS: source-level SSE2 bit intrinsics, typed SSA, exact oracle consensus, NaN class, source/IR negatives\n'
