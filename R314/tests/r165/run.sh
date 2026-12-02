#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 tests/r165/import_tail.py
python3 tests/r165/imports.py
python3 tests/r165/complex_structure.py --direct-sse2
if [[ $(<VERSION) == R165 ]]; then
  python3 tests/r165/complex_regression.py
else
  mkdir -p docs/evidence/r166/complex
  python3 tests/r165/complex_regression.py --native-roots --output docs/evidence/r166/complex/full-parity.json
fi
python3 tests/r165/complex_accuracy.py
python3 tests/r165/complex_contract.py
python3 tests/r165/complex_machine.py --machine "$PWD/compiler/prebuilt/kru-machine37.elf"
mkdir -p build/r165-qr
./kru runtime object science164 build/r165-qr/qr.o
python3 tests/r165/qr_extended.py --object build/r165-qr/qr.o --evidence docs/evidence/r165/qr-released/extended.json
python3 tests/r164/qr_validate.py --object build/r165-qr/qr.o --evidence docs/evidence/r165/qr-released
printf 'R165 PASS: import tail parity/integrity, exact complex/scaling, direct SSE2, QR tails/ABI/numerical contracts\n'
