#!/usr/bin/env bash
# Current regressions only. Historical compiler suites remain in archive/.
set -euo pipefail
cd "$(dirname "$0")/.."
project_root=$PWD
mode=${1:---full}
[[ $# -le 1 ]] || exit 2
case "$mode" in --full|--runtime|--dev) ;; *) echo 'Usage: ./kru test [--full|--runtime|--dev]' >&2;exit 2 ;; esac
mkdir -p build/test-logs
./kru native-bootstrap
suites=()
if [[ $mode == --full ]];then
  suites=(cli source37 ssa37 mach37 link37 unified37 r38 r39 r46 r57 r58 r58_1 r58_2 r58_3 r58_4 r58_5 r58_6 r58_7 r58_8 r58_9 r58_10 r58_11 r58_12 r58_13 r58_14 math54 libs55 libs56 r60 r61 r62 r63 r64 r65 r66 r67 r68 r69 r70 r71 r72 r72_1 r73 r74 r75 r76 r77 r78 r79 r80 r81 r82 r83 r84 r85 r86 r87 r88 r89 r90 r91 r92 r93 r94 r95 r96 r97 r107 r109 r110 r111 r112 r113 r114 r115 r116 r117 r118 r119 r120 r121 r122 r123 r124 r125 r126 r127 r128 r129 r130 r131 r132 r133 r134 r135 r136 r137 r138 r139 r140 r141 r143 r144 r145 r146 r147 r148 r149 r150 r151 r152 r153 r154 r155 r156 r157 r158 r159 r160 r161 r163 r164 r165)
elif [[ $mode == --runtime ]];then
  suites=(numeric41 numeric42 numeric43 numeric44 numeric45 numeric48 numeric49 math50 math51 math52 bigint53 r107 r109 r152 r153 r154 r155 r156 r157 r158 r159 r160)
else
  # Additional developer proofs/originator checks beyond the maintained regressions.
  python3 tests/r160/prove_discrete.py
  python3 tests/r160/check_native.py
  python3 tests/conformance/run.py --strict-gaps --json build/test-logs/conformance.json
  python3 tests/r116/differential.py --cases 200 --seed 1160
  python3 tests/r117/differential.py --cases 200 --seed 1170
  python3 tests/r118/differential.py --cases 200 --seed 1180
  python3 tests/r121/randomized_oracle.py
  python3 tests/r92/transaction_oracle.py
  python3 tests/r91/cse_oracle.py
  python3 tests/r90/graph_oracle.py
  python3 tests/r89/demand_oracle.py
  python3 tests/r88/effects_oracle.py
  python3 tests/r87/test_distribution.py
  python3 tests/r85/prune_oracle.py
  python3 tests/r84/arena_oracle.py
  python3 tests/r83/bitops_oracle.py
  python3 tests/r82/cfg_oracle.py
  python3 tests/r82/random_cfg.py
  python3 tests/r82/check_controls.py
  python3 tests/r81/sha256_oracle.py
  python3 tests/r81/driver_failures.py
  python3 tests/r80/compiler_regressions.py
  python3 tests/r80/integer_oracle.py
  python3 tests/dev_tools/test_tooling.py
  python3 tests/r47/test_guards.py
  python3 tests/r61/development_strength.py
  python3 tests/r62/development_reciprocal.py
  python3 tests/r62/development_negative_pow2.py
  python3 tests/r64/development_tail_calls.py
  python3 tests/r65/development_parallel_entry.py
  python3 tests/r66/development_inline.py
  python3 tests/r67/development_copy_chains.py
  python3 tests/r68/development_cfg_cloning.py
  python3 tests/r69/development_loop_branch.py
  python3 tests/r70/development_licm.py
  python3 tests/r71/development_chain_licm.py
  python3 tests/r72/development_multi_reduction.py
  python3 tests/r63/development_magic_quotient.py
  python3 tests/r60/differential.py
  python3 tests/r60/multi_argument.py
  python3 tests/numeric43/test_lifecycle_observer.py
  python3 tests/oracles/check_full_width.py
  python3 tests/r58_2/differential.py
  python3 tests/r58_3/differential.py
  python3 tests/r58_4/differential.py
  python3 tests/r40/development_capacity.py
  python3 tests/r47/full_width_oracle.py --random 20 --json build/test-logs/full-width.json
  if command -v llvm-objdump >/dev/null && command -v objdump >/dev/null;then
    mkdir -p build/dev-audit
    ./kru build tests/conformance/fixtures/l0_modular.kru build/dev-audit/l0_modular
    ./kru build tests/conformance/fixtures/l1_control.kru build/dev-audit/l1_control
    ./kru build tests/conformance/fixtures/l2_recursion.kru build/dev-audit/l2_recursion
    python3 tools/development/audit_x86.py build/dev-audit/* --json build/test-logs/decoder-audit.json
  else
    echo 'Independent GNU/LLVM decoder audit skipped: both disassemblers not installed' >&2
  fi
  echo 'Development oracles PASS';exit 0
fi
passed=0
for suite in "${suites[@]}";do
  log="build/test-logs/$suite.log"
  script="tests/$suite/run.sh"
  [[ $suite != r58 ]] || script="tests/r58/smoke.sh"
  if bash "$script" > "$log" 2>&1;then
    printf 'PASS %s\n' "$suite";passed=$((passed+1))
  else
    printf 'FAIL %s (see %s)\n' "$suite" "$log" >&2
    tail -30 "$log" >&2
    exit 1
  fi
done
if [[ $mode == --full ]];then
  bash "$project_root/tests/unified37/no_host_tools.sh"
  bash "$project_root/examples/showcase/run.sh"
fi
printf '%s suite groups passed (%s); detailed evidence in build/test-logs/\n' "$passed" "$mode"
