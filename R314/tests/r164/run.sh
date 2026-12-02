#!/usr/bin/env bash
# R164 developer regressions; numerical observers are never runtime dependencies.
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 tests/r164/intrinsic_build.py
python3 tests/r164/intrinsic.py --no-build
python3 tests/r164/intrinsic_audit.py --no-build
python3 tests/r164/phi.py --no-build
python3 tests/r164/capacity.py --no-build
python3 tests/r164/fields.py
python3 tests/r164/number_contract.py
python3 tests/r164/complex_contract.py
python3 tests/r164/complex_accuracy.py
python3 tests/r164/qr_validate.py --evidence docs/evidence/r164
python3 tests/pack164/test_pack.py
python3 tests/pack164/fixtures.py
python3 tests/pack164/lifetime.py
python3 tests/pack164/identity.py --current-layout-only --pack-dir runtime/pack164 --out docs/evidence/r164/pack-current-layout.json
printf 'R164 PASS: high multiply, pair PHI, aggregate bounds, imports, exact number theory, complex, QR and authenticated demand pack\n'
