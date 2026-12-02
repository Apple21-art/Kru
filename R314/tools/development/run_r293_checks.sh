#!/bin/sh
# Reproducible R293 integration checks; --full adds inherited R292 and history.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
case "${1:-}" in ''|--quick) full=0;; --full) full=1;; *) echo 'usage: run_r293_checks.sh [--quick|--full]' >&2;exit 2;;esac
export PYTHONDONTWRITEBYTECODE=1
python3 "$ROOT/tests/r293/test_native_unified.py"
python3 "$ROOT/tests/r293/test_build_legacy_parity.py"
if [ "$full" -eq 1 ];then
  sh "$ROOT/tools/experimental/r292/run_regressions.sh"
  python3 - "$ROOT" <<'PY'
import json, pathlib, subprocess,sys
r=pathlib.Path(sys.argv[1]); cases=json.loads((r/'R293-Historical-Regression-Results.json').read_text())['scripts']
for i,c in enumerate(cases,1):
 p=subprocess.run([sys.executable,c['name']],cwd=r,timeout=180,capture_output=True)
 print(f"{i:02d}/{len(cases)} {c['name']}: {'PASS' if p.returncode==0 else 'FAIL'}",flush=True)
 if p.returncode: print(p.stderr[-500:].decode(errors='replace'));sys.exit(1)
PY
fi
python3 "$ROOT/tools/development/verify_tree.py"
echo 'R293 verification PASSED; full self-hosted v1 replacement remains blocked.'
