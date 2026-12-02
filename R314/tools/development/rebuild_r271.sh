#!/bin/sh
# R273 cross-generation publication guard: every historical rebuild entrypoint
# uses the same advisory writer lock as rebuild_r273.sh. Keep the descriptor
# open for the entire build, including child driver builders and test suites.
_kru_build_tree=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
exec 9>"$_kru_build_tree/.kru-build.lock"
if ! flock -n 9; then
    echo 'kru: another native rebuild is already active' >&2
    exit 75
fi
# Once the R274 versioned-root migration is enabled, historical publishers
# are prevented from overwriting its stable launch symlinks.
if [ -L "$_kru_build_tree/kru" ] || [ -L "$_kru_build_tree/kru-wide180" ]; then
    echo 'kru: versioned-root installation; use rebuild_r274.sh' >&2
    exit 75
fi
unset _kru_build_tree
# Rebuild Kru's freestanding GNU-assembly native compiler with explicit budgets.
# All sizes reserve compiler address space; most pages remain nonresident unless
# touched. The source retry workspace is mapped only when compiling source.
# Example: sh tools/development/rebuild_r271.sh --functions 4096 --input-mib 8 --output-mib 16 --string-bytes 65535 --locals 8192 --ssa-kib 32768 --ssa-nodes 262144 --ssa-edges 1048576
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root"
functions=4096
input=4
output=8
strings=32768
locals=4096
ssa_kib=16384
ssa_nodes=131072
ssa_edges=524288
while [ "$#" -gt 0 ]; do
  opt=$1; shift
  case "$opt" in
    --functions|--input-mib|--output-mib|--string-bytes|--locals|--ssa-kib|--ssa-nodes|--ssa-edges)
      if [ "$#" -eq 0 ]; then echo "Missing value for $opt" >&2; exit 2; fi
      value=$1; shift
      case "$value" in ''|*[!0-9]*) echo "Bad positive integer for $opt: $value" >&2; exit 2;; esac
      value=$(printf '%s' "$value" | sed 's/^0*//')
      [ -n "$value" ] || value=0
      [ "${#value}" -le 7 ] || { echo "Value too large for $opt" >&2; exit 2; }
      case "$opt" in
        --functions) functions=$value;;
        --input-mib) input=$value;;
        --output-mib) output=$value;;
        --string-bytes) strings=$value;;
        --locals) locals=$value;;
        --ssa-kib) ssa_kib=$value;;
        --ssa-nodes) ssa_nodes=$value;;
        --ssa-edges) ssa_edges=$value;;
      esac;;
    -h|--help)
      echo 'Usage: rebuild_r271.sh [--functions 256..65535] [--input-mib 4..256] [--output-mib 8..512] [--string-bytes 256..65535] [--locals 4096..8192] [--ssa-kib 2048..65536] [--ssa-nodes 131072|262144|524288] [--ssa-edges 524288|1048576|2097152]'
      exit 0;;
    *) echo "Unknown option: $opt" >&2; exit 2;;
  esac
done
if [ "$functions" -lt 256 ] || [ "$functions" -gt 65535 ] ||
   [ "$input" -lt 4 ] || [ "$input" -gt 256 ] ||
   [ "$output" -lt 8 ] || [ "$output" -gt 512 ] ||
   [ "$strings" -lt 256 ] || [ "$strings" -gt 65535 ] ||
   [ "$locals" -lt 4096 ] || [ "$locals" -gt 8192 ] ||
   [ "$ssa_kib" -lt 2048 ] || [ "$ssa_kib" -gt 65536 ] ||
   { [ "$ssa_nodes" -ne 131072 ] && [ "$ssa_nodes" -ne 262144 ] && [ "$ssa_nodes" -ne 524288 ]; } ||
   { [ "$ssa_edges" -ne 524288 ] && [ "$ssa_edges" -ne 1048576 ] && [ "$ssa_edges" -ne 2097152 ]; }; then
  echo 'Invalid resource profile. Functions=256..65535, input=4..256 MiB, output=8..512 MiB, strings=256..65535 bytes, locals=4096..8192, SSA=2048..65536 KiB, nodes=131072/262144/524288, edges=524288/1048576/2097152.' >&2
  exit 2
fi
command -v as >/dev/null
command -v ld >/dev/null
command -v sha256sum >/dev/null
command -v perl >/dev/null
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
as --64 \
  --defsym "KRU_MAX_FUNCTIONS=$functions" \
  --defsym "KRU_MAX_INPUT_MIB=$input" \
  --defsym "KRU_MAX_OUTPUT_MIB=$output" \
  --defsym "KRU_MAX_STRING_BYTES=$strings" \
  --defsym "KRU_MAX_LOCALS=$locals" \
  --defsym "KRU_SSA_BUDGET_KIB=$ssa_kib" \
  --defsym "KRU_SSA_NODES=$ssa_nodes" \
  --defsym "KRU_SSA_EDGES=$ssa_edges" \
  -I "$root" -o "$work/backend.o" compiler/machine/wide179.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack \
  -o "$work/kru-wide180" "$work/backend.o"
# Smoke the staged compiler before repinning the public CLI.
printf 'fn main()->i32 {ret 19;}\n' > "$work/smoke.kru"
"$work/kru-wide180" "$work/smoke.kru" "$work/smoke.elf"
set +e
"$work/smoke.elf"
code=$?
set -e
if [ "$code" -ne 19 ]; then echo 'Native staged compiler smoke failed' >&2; exit 1; fi
# Publish after the new compiler passes assembly, linking and execution.
install -m 755 "$work/kru-wide180" ./kru-wide180
sha256sum ./kru-wide180 | perl -ne 'print pack("H*",(split)[0])' > compiler/machine/wide180.sha256
sh tools/development/build_native_driver180.sh
printf 'functions=%s\ninput_mib=%s\noutput_mib=%s\nstring_bytes=%s\nlocals=%s\nssa_budget_kib=%s\nssa_nodes=%s\nssa_edges=%s\n' \
  "$functions" "$input" "$output" "$strings" "$locals" "$ssa_kib" "$ssa_nodes" "$ssa_edges" > compiler/machine/resource_budget_r271.txt
# Keep R239 and R238 metadata for existing scripts, no stale profiles.
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r270.txt
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r266.txt
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r261.txt
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r258.txt
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r249.txt
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r248.txt
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r244.txt
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r243.txt
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r241.txt
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r240.txt
cp compiler/machine/resource_budget_r271.txt compiler/machine/resource_budget_r239.txt
# Keep historical tool metadata truthful for external scripts using it.
printf '%s\n' "$functions" > compiler/machine/function_capacity_r238.txt
printf 'Kru R271 budgets: functions=%s input=%s MiB output=%s MiB strings=%s bytes locals=%s SSA=%s KiB, nodes=%s, edges=%s. Compiler=%s bytes CLI=%s bytes.\n' \
  "$functions" "$input" "$output" "$strings" "$locals" "$ssa_kib" "$ssa_nodes" "$ssa_edges" "$(wc -c < kru-wide180)" "$(wc -c < kru)"
