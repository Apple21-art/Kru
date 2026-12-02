#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/../.."
./kru native-bootstrap >/dev/null
scratch=$(mktemp -d build/.r46-verification.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru seed-build tests/r46/r45_machine37.elf.hex "$scratch/r45-machine.elf"
[[ $(sha256sum "$scratch/r45-machine.elf" | cut -d' ' -f1) == b252a7f214e3dee5d3eb8bb3d659c63786a16cbcdd4f572909ebe4df0b43b398 ]]
python3 tests/r46/test_optimizer.py --baseline "$scratch/r45-machine.elf" --cases 300
printf 'R46 native call-chain/parity-idiom differential PASS\n'
