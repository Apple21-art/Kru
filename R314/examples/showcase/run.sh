#!/usr/bin/env bash
# Every example validates full-width results before returning success.
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
root=$(cd -- "$here/../.." && pwd)
compiler=${KRU_BIN:-$root/kru}
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-showcase.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
programs=(
  01_mixed_integers.kru
  02_recursion.kru
  03_compile_time_layout.kru
  04_control_flow.kru
  05_standard_library.kru
  06_local_library/main.kru
  07_signed_constants.kru
  08_function_composition.kru
  09_power_of_two_math.kru
  10_constant_division.kru
  11_integer_library.kru
  12_cfg_integer_facts.kru
  13_bit_operations.kru
  14_affine_recurrence.kru
  15_native_rotates.kru
  16_native_bit_operations.kru
  17_bounded_count_casts.kru
  18_real_math.kru
  19_discrete_math.kru
  20_library_composition.kru
)
for source in "${programs[@]}"; do
  "$compiler" build "$here/$source" "$work/program.elf"
  "$work/program.elf"
  printf 'PASS %s (exit 0)\n' "$source"
done
printf 'Showcase: %s native programs passed\n' "${#programs[@]}"
