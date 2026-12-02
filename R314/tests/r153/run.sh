#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 -m unittest tests.r153.test_portable -v
for cap in 0 1;do KRU_LA153_CAP=$cap python3 -m unittest tests.r152.test_matrix -q;done
qemu=${KRU_QEMU153:-$PWD/../dev-qemu153/usr/bin/qemu-x86_64-static}
if [[ -x $qemu ]];then
 export KRU_QEMU153=$qemu
 python3 -m tests.r153.emulated
 python3 -m tests.r153.compiler_cpus
else
 echo 'QEMU compatibility rerun skipped: set KRU_QEMU153 to a development qemu-x86_64 binary'
fi
python3 tools/development/mutate153.py
