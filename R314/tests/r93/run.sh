#!/usr/bin/env bash
# R93 developer benchmark harness checks. Not in normal production compiler.
set -euo pipefail
cd "$(dirname "$0")/../.."
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r93-test.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
python3 -m py_compile benchmarks/run.py benchmarks/atlas93/stream_compare.py benchmarks/atlas93/footprint.py benchmarks/atlas93/atlas_report.py
python3 benchmarks/run.py --quick --trials 1 --warmups 0 --native-timing-only --output "$w/bench" >/dev/null
python3 benchmarks/atlas93/footprint.py --trials 2 --run-trials 2 --output "$w/footprint.json" >/dev/null
python3 benchmarks/atlas93/stream_compare.py --mib 1 --trials 3 --warmups 0 --output "$w/stream.json" >/dev/null
python3 tests/conformance/run.py --strict-gaps --json "$w/conformance.json" >/dev/null
python3 benchmarks/atlas93/atlas_report.py >/dev/null
python3 - "$w" <<'PY'
import json,sys,pathlib
p=pathlib.Path(sys.argv[1])
bench=json.loads((p/'bench/results.json').read_text());foot=json.loads((p/'footprint.json').read_text())
stream=json.loads((p/'stream.json').read_text());conf=json.loads((p/'conformance.json').read_text())
assert len(bench['iterations'])==6 and len(bench['validation'])==24
assert len(foot['cases'])>=13 and foot['limits']['all_within_budget']
assert len(stream['implementations'])>=4
assert sum(x['result']=='PASS_WITNESS' for x in conf['cases']) >=17
expected_gaps={x['id'] for x in json.loads(pathlib.Path('tests/conformance/cases.json').read_text())['cases'] if x['expect']=='gap'}
assert {x['id'] for x in conf['cases'] if x['result']=='GAP_CONFIRMED_NOT_CONFORMANT'}==expected_gaps
print('R93 PASS: six matched scalar kernels, all current source showcases, native stream checksum, unchanged 303-row Codex ledger')
PY
