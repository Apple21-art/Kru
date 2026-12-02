#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 tests/r132/f64_machine.py --pairs 12 --output evidence/r132/f64_machine_smoke.json
python3 tests/r132/developer_swarm.py --developers 104 --invalid 52 --workers 6 --output evidence/r132/swarm_smoke.json
python3 tests/r132/ir_fuzz.py --cases 300 --workers 8 --output evidence/r132/ir_fuzz_smoke.json
python3 tests/r132/concurrency.py --jobs 100 --workers 10 --output evidence/r132/concurrency_smoke.json
bash tests/r131/run.sh
if [[ ${1:-} == --full ]];then
  for n in 0 104 208 312 416;do
    python3 tests/r132/developer_swarm.py --developers 104 --invalid 52 --start "$n" --workers 6 --output "evidence/r132/swarm_batch$((n/104)).json"
  done
  python3 tests/r132/ir_fuzz.py --cases 1000 --workers 8
  python3 tests/r132/f64_machine.py --pairs 32
  python3 tests/r132/concurrency.py --jobs 200 --workers 12
fi
printf 'R132 PASS: real SSE2 binary64 Machine IR arithmetic and adversarial native compiler tests\n'
