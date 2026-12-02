#!/usr/bin/env bash
# One maintained native source -> HIR -> SSA -> Machine IR -> ELF pipeline.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
usage() {
cat <<'HELP'
Kru R164 — first-party native toolchain (demand-sized workspace)
Usage: ./kru COMMAND [arguments]
  build SOURCE.kru [OUTPUT]       Compile a freestanding static PIE
  fast-build SOURCE.kru [OUTPUT]  Pinned zero-cache direct native ELF fast path
  run SOURCE.kru [OUTPUT] [-- ARGS...]  Build and execute; preserve exit status
  fast-run SOURCE.kru [OUTPUT] [-- ARGS...]  Direct ELF build and run
  check SOURCE.kru                Verify typed source, SSA and Machine IR
  bootstrap | native-bootstrap   Verify/reconstruct current R0/R2 and native stages
  typed-hir SOURCE OUT            Emit type-witnessed HIR
  typed-ssa SOURCE OUT            Emit typed SSA or large-program replay receipt
  typed-fnir SOURCE OUT           Emit checked function-local SSA/replay receipt
  fnir-machine IN OUT | fnir-build IN OUT
  typed-machine SOURCE OUT        Emit verified typed Machine IR
  source-hir|source-ssa|source-machine SOURCE OUT  Compatibility IR views
  hir-ssa IN OUT | ssa-machine IN OUT | machine-build IN OUT
  object SOURCE OUT.o             Emit native relocatable object
  link OUT.elf IN.o [IN2.o...]     Native static link, up to eight objects
  runtime list                   List preserved native ABI library images
  runtime object NAME OUT.o      Reconstruct a pinned library with R0 and R2
  numeric OP IN [IN2] OUT         Pinned native streaming/atomic output (R42)
  numeric41 OP IN [IN2] OUT       Pinned portable numerical kernels (R41)
  examples                       Run all maintained feature examples
  test [--full|--runtime|--dev]    Current native regressions; optional dev oracles
  bench [OPTIONS]                GCC/Clang/Python comparison (development Python)
  conformance [OPTIONS]          R6 Appendix R inventory and L0..L6 witnesses (development Python)
  audit ELF [ELF...]             Independent GNU/LLVM x86 instruction audit (development)
  doctor | --version | help

Compiler/bootstrap require Bash/coreutils and Linux x86-64, with no host C,
Python, assembler or linker. Benchmarks and development oracles are optional.
Bounded i32/u32/i64/u64 language; full Revised 6 implementation is unfinished.
Retired compiler commands and original release files: archive/Kru-R58.14-original.zip
HELP
}
command=${1:-help}; (( $# == 0 )) || shift
case "$command" in
  help|-h|--help) usage;exit 0 ;;
  --version|version) read -r release < "$root/VERSION"; printf 'Kru %s (native x86-64 compiler, compact deployment profiles)\n' "$release";exit 0 ;;
  test) exec bash "$root/tests/run.sh" "$@" ;;
  examples) exec bash "$root/examples/showcase/run.sh" "$@" ;;
  bench) exec python3 "$root/benchmarks/run.py" "$@" ;;
  conformance) exec python3 "$root/tests/conformance/run.py" "$@" ;;
  audit) exec python3 "$root/tools/development/audit_x86.py" "$@" ;;
esac
# R74: pinned fused native compiler fast path. Normal compilation runs the already
# released first-party images, independent of the R0/R2 reconstruction cache.
# The explicit `bootstrap` command still proves the full source/bootstrap chain.
# Each invocation validates exactly the three executable images it will run.
# A corrupted image fails closed even when a formerly valid cache exists.
if [[ ( $command == fast-build || $command == fast-run || $command == build || $command == object || $command == run ) && ${KRU_STAGE_FLOW:-stream} != files ]]; then
  (( $# >= 1 )) && [[ $1 == *.kru ]] || { usage >&2;exit 2; }
  input=$1;shift
  [[ -f $input && ! -L $input ]] || { echo 'Kru: invalid/symlink input' >&2;exit 3; }
  if (( $# > 0 )) && [[ $1 != -- ]];then
    output=$1;shift
  elif [[ $command == fast-run || $command == run ]];then
    temporary_dir=$(mktemp -d "${TMPDIR:-/tmp}/kru-fast-run.XXXXXXXX")
    trap 'rm -rf -- "$temporary_dir"' EXIT
    output="$temporary_dir/program"
  else
    output=${input%.kru}
  fi
  if [[ $command == fast-build || $command == build || $command == object ]];then
    (( $# == 0 )) || { usage >&2;exit 2; }
  else
    if (( $# > 0 ));then [[ $1 == -- ]] || exit 2;shift;fi
  fi
  [[ ! $input -ef $output ]] || { echo 'Kru: input and output refer to the same file' >&2;exit 3; }
  [[ ! -L $output && ( ! -e $output || -f $output ) ]] || { echo 'Kru: unsafe output' >&2;exit 3; }
  parent=${output%/*}
  [[ $parent != "$output" ]] || parent=.
  [[ -d $parent ]] || { echo 'Kru: output directory absent' >&2;exit 3; }
  source "$root/compiler/pins.sh"
  source "$root/compiler/fused/pins.sh"
  fused_bin="$root/compiler/prebuilt/kru-fused74.elf"
  use_fused=1
  [[ ${KRU_FUSED:-1} == 0 ]] && use_fused=0
  if (( use_fused )) && [[ -L $fused_bin ]];then
    echo 'Kru: unsafe symlinked pinned fused compiler' >&2;exit 78
  fi
  if (( use_fused )) && [[ ! -f $fused_bin ]];then
    # Missing release image: reconstruct with the independently pinned R0
    # literal-byte materializer, NOT GCC/Clang or the stage reconstruction cache.
    seed_bin="$root/compiler/bootstrap/seed/kru-seed.elf"
    [[ -f $seed_bin && ! -L $seed_bin ]] || { echo 'Kru: missing R0 seed' >&2;exit 78; }
    if ! {
      printf '%s  %s\n' '8d5899274197a805e5a8e93337acd3b147ade4559e71a5bd768d14ac5bc7a291' "$seed_bin"
      printf '%s  %s\n' "$fused74_part0_digest" "$root/compiler/fused/fused74.part0.hex"
      printf '%s  %s\n' "$fused74_part1_digest" "$root/compiler/fused/fused74.part1.hex"
    } | sha256sum --status --check -;then
      echo 'Kru: fused image reconstruction pin mismatch' >&2;exit 78
    fi
    scratch=$(mktemp -d "$root/compiler/prebuilt/.fused74.XXXXXXXX")
    trap 'rm -rf -- "$scratch"' EXIT
    "$seed_bin" --exec "$scratch" part0 < "$root/compiler/fused/fused74.part0.hex"
    "$seed_bin" --exec "$scratch" part1 < "$root/compiler/fused/fused74.part1.hex"
    cat -- "$scratch/part0" "$scratch/part1" > "$scratch/kru-fused74.elf"
    [[ $(sha256sum < "$scratch/kru-fused74.elf") == "$fused74_digest  -" ]] || { echo 'Kru: reconstructed fused image mismatch' >&2;exit 78; }
    chmod u+x "$scratch/kru-fused74.elf"
    mv -f -- "$scratch/kru-fused74.elf" "$fused_bin"
    rm -rf -- "$scratch"
    trap - EXIT
  fi
  source_bin="$root/compiler/prebuilt/kru-source37.elf"
  ssa_bin="$root/compiler/prebuilt/kru-ssa37.elf"
  machine_bin="$root/compiler/prebuilt/kru-machine37.elf"
  object_bin="$root/compiler/prebuilt/kru-elf-object34.elf"
  link_bin="$root/compiler/prebuilt/kru-elf-link37.elf"
  mode=direct
  if [[ $command == build || $command == run ]];then mode=linked;fi
  if [[ $command == object ]];then mode=object;fi
  if (( use_fused ));then
    stage_bins=("$fused_bin")
  else
    stage_bins=("$source_bin" "$ssa_bin" "$machine_bin")
  fi
  if [[ $mode == linked || $mode == object ]];then stage_bins+=("$object_bin");fi
  if [[ $mode == linked ]];then stage_bins+=("$link_bin");fi
  missing_image=0
  needs_execute_bit=0
  for stage_bin in "${stage_bins[@]}";do
    [[ ! -L $stage_bin ]] || { echo "Kru: unsafe symlinked pinned compiler stage: $stage_bin" >&2;exit 78; }
    [[ -f $stage_bin ]] || { missing_image=1;continue; }
    [[ -x $stage_bin ]] || needs_execute_bit=1
  done
  # Some ZIP extractors discard Unix file modes. Restoring only the execute
  # permission is safe because the bytewise SHA-256 gate still precedes exec.
  if (( ! missing_image && needs_execute_bit ));then
    chmod u+x -- "${stage_bins[@]}" 2>/dev/null || missing_image=1
  fi
  if (( missing_image ));then
    # Source-only development checkout: never treat absent release images as
    # trusted. Use the original seed/R2 reconstruction and independent pins.
    source "$root/tools/cli/bootstrap.sh"
    source "$root/tools/cli/pipeline.sh"
    unified37_flow "$input" "$output" source "$mode"
    if [[ $command == fast-run || $command == run ]];then
      [[ $output == */* ]] || output="./$output"
      "$output" "$@"
    fi
    exit $?
  fi
  if ! {
    if (( use_fused ));then
      printf '%s  %s\n' "$fused74_digest" "$fused_bin"
    else
      printf '%s  %s\n' "$source37_elf_digest" "$source_bin"
      printf '%s  %s\n' "$ssa37_elf_digest" "$ssa_bin"
      printf '%s  %s\n' "$machine37_elf_digest" "$machine_bin"
    fi
    if [[ $mode == linked || $mode == object ]];then
      printf '%s  %s\n' "$mach34_obj_elf_digest" "$object_bin"
    fi
    if [[ $mode == linked ]];then
      printf '%s  %s\n' "$link37_elf_digest" "$link_bin"
    fi
    # Check the actual first-party compiler source bundles too, preserving
    # the existing CLI's fail-closed behavior on corrupted compiler source.
    printf '%s  %s\n' "$source37_bundle_digest" "$root/compiler/frontend/source37.bundle.hex"
    printf '%s  %s\n' "$ssa37_bundle_digest" "$root/compiler/ssa/ssa37.bundle.hex"
    printf '%s  %s\n' "$machine37_bundle_digest" "$root/compiler/machine/machine37.bundle.hex"
    if [[ $mode == linked || $mode == object ]];then
      printf '%s  %s\n' "$mach34_obj_bundle_digest" "$root/compiler/object/elf-object34.bundle.hex"
    fi
    if [[ $mode == linked ]];then
      printf '%s  %s\n' "$link37_bundle_digest" "$root/compiler/link/elf-link37.bundle.hex"
    fi
  } | sha256sum --status --check -;then
    echo 'Kru: pinned compiler stage hash mismatch' >&2;exit 78
  fi
  # Imports use the existing, maintained first-party source resolver; ordinary
  # sources bypass its Bash/module scanning entirely.
  temporary_source=''
  if LC_ALL=C grep -qE '^[[:space:]]*use[[:space:]]' -- "$input";then
    source "$root/tools/modules/resolve.sh"
    temporary_source=$(mktemp "$parent/.kru-source.XXXXXXXX")
    kru_resolve_source "$input" "$temporary_source"
    input=$temporary_source
  fi
  tmp=$(mktemp "$parent/.kru-output.XXXXXXXX")
  object_tmp=''
  fast_cleanup() { [[ -z $tmp ]] || rm -f -- "$tmp"; [[ -z $object_tmp ]] || rm -f -- "$object_tmp"; [[ -z $temporary_source ]] || rm -f -- "$temporary_source"; [[ -z ${temporary_dir:-} ]] || rm -rf -- "$temporary_dir"; }
  trap fast_cleanup EXIT
  if [[ $mode == direct ]];then
    if (( use_fused ));then
      "$fused_bin" < "$input" > "$tmp"
    else
      "$source_bin" --typed < "$input" | "$ssa_bin" | "$ssa_bin" | "$machine_bin" > "$tmp"
    fi
  else
    # The normal linked/object path uses pinned native stage binaries too;
    # cached reconstructed stages and the R0/R2 bootstrap are not involved.
    if [[ $mode == object ]];then object_tmp=$tmp
    else object_tmp=$(mktemp "$parent/.kru-object.XXXXXXXX");fi
    if (( use_fused ));then
      "$fused_bin" < "$input" | "$object_bin" > "$object_tmp"
    else
      "$source_bin" --typed < "$input" | "$ssa_bin" | "$ssa_bin" | \
        "$machine_bin" | "$object_bin" > "$object_tmp"
    fi
    [[ -s $object_tmp ]] || { echo 'Kru: empty native object' >&2;exit 79; }
    if [[ $mode == linked ]];then
      size=$(wc -c < "$object_tmp")
      (( size >= 64 && size <= 33554432 )) || { echo 'Kru: object size out of range' >&2;exit 3; }
      fast_u32() {
        local val=$1 i oct
        for (( i=0;i<4;i++ ));do
          printf -v oct '%03o' "$(( (val >> (i*8)) & 255 ))"
          printf '%b' "\\$oct"
        done
      }
      {
        printf KRULNK35
        fast_u32 1;fast_u32 0;fast_u32 "$size"
        cat -- "$object_tmp"
      } | "$link_bin" > "$tmp"
    fi
  fi
  [[ -s $tmp ]] || { echo 'Kru: empty native compiler output' >&2;exit 79; }
  if [[ $mode != object ]];then chmod 755 -- "$tmp";fi
  mv -fT -- "$tmp" "$output"
  tmp=''
  if [[ $command == fast-run || $command == run ]];then
    [[ $output == */* ]] || output="./$output"
    "$output" "$@"
  fi
  exit $?
fi
source "$root/tools/cli/bootstrap.sh"
source "$root/tools/cli/pipeline.sh"
case "$command" in
  bootstrap|native-bootstrap)
    [[ $# == 0 ]] || exit 2
    if [[ $command == bootstrap ]];then bootstrap_native;fi
    for stage in source ssa machine object link; do ensure_stage37 "$stage";done
    source "$root/compiler/native_driver/pins.sh"
    verify_hash "$native75_digest" "$root/kru"
    verify_hash "$native75_part0_digest" "$root/compiler/native_driver/driver75.part0.hex"
    scratch75=$(mktemp -d "$root/build/.native75.XXXXXXXX")
    trap 'rm -rf -- "$scratch75"' EXIT
    "$seed" --exec "$scratch75" kru < "$root/compiler/native_driver/driver75.part0.hex"
    cmp -s "$scratch75/kru" "$root/kru" || { echo 'Kru: R75 R0 native driver image mismatch' >&2; exit 78; }
    echo 'Kru current native source/SSA/Machine/object/link and R75 CLI stages verified' ;;
  build|fast-build|unified-build|object|unified-object)
    (( $# >= 1 && $# <= 2 )) && [[ $1 == *.kru ]] || { usage >&2;exit 2; }
    output=${2:-${1%.kru}}
    mode=linked
    [[ $command != *object ]] || mode=object
    [[ $command != fast-build ]] || mode=direct
    unified37_flow "$1" "$output" source "$mode" ;;
  run|fast-run)
    (( $# >= 1 )) && [[ $1 == *.kru ]] || exit 2
    input=$1;shift
    if (( $# > 0 )) && [[ $1 != -- ]];then output=$1;shift
    else
      temporary_dir=$(mktemp -d "${TMPDIR:-/tmp}/kru-run.XXXXXXXX")
      trap 'rm -rf -- "$temporary_dir"' EXIT
      output="$temporary_dir/program"
    fi
    if (( $# > 0 ));then [[ $1 == -- ]] || exit 2;shift;fi
    mode=linked
    [[ $command != fast-run ]] || mode=direct
    unified37_flow "$input" "$output" source "$mode"
    [[ $output == */* ]] || output="./$output"
    "$output" "$@" ;;
  check|unified-check)
    [[ $# == 1 && $1 == *.kru ]] || exit 2
    mkdir -p -- "$root/build"
    scratch=$(mktemp -d "$root/build/.check.XXXXXXXX")
    trap 'rm -rf -- "$scratch"' EXIT
    unified37_flow "$1" "$scratch/checked" source check
    printf 'Kru source/SSA/Machine checks passed: %s\n' "$1" ;;
  source-hir|source-ssa|source-machine|typed-hir|typed-ssa|typed-machine|typed-fnir)
    [[ $# == 2 && $1 == *.kru ]] || exit 2
    mode=${command#*-}
    unified37_flow "$1" "$2" source "$mode" "${command%%-*}" ;;
  hir-ssa|ssa-machine|machine-build|fnir-machine|fnir-build)
    [[ $# == 2 ]] || exit 2
    case "$command" in
      hir-ssa) unified37_flow "$1" "$2" hir ssa ;;
      ssa-machine|fnir-machine) unified37_flow "$1" "$2" ssa machine ;;
      fnir-build) unified37_flow "$1" "$2" ssa elf ;;
      machine-build) unified37_flow "$1" "$2" machine elf ;;
    esac ;;
  link|link37) link37_flow "$@" ;;
  seed-build|image-build)
    [[ $# == 2 ]] || exit 2
    ensure_bootstrap
    builder="$bootstrap_dir/kru-seed.elf"
    [[ $command != image-build ]] || builder="$bootstrap_dir/kru-image.elf"
    native_construct "$builder" "$1" "$2" ;;
  runtime|science160-object|science164-object|linalg*-object|numeric*|math*-object|bigint53-object|lowmul109-object|math*-test|bigint53-test)
    source "$root/tools/cli/runtime.sh"
    runtime_dispatch "$command" "$@" ;;
  unified-test)
    (( $# <= 1 )) || exit 2
    exec bash "$root/tests/unified37/run.sh" "${1:-12}" ;;
  capacity-test)
    [[ $# == 0 ]] || exit 2
    exec python3 "$root/tests/r40/development_capacity.py" ;;
  doctor)
    [[ $# == 0 ]] || exit 2
    ensure_bootstrap
    echo 'Platform: Linux x86-64; first-party R0/R2 bootstrap verified'
    echo 'Current pipeline: typed HIR -> verified SSA -> Machine IR -> native object/link'
    echo 'Native source types: i32, u32, i64, u64; static struct/array layout reflection'
    echo 'Limits: 16 MiB source/module; 256 functions, 65535 module IR records, 511 per body; 12 source arguments'
    echo 'Runtime libraries: separate native ABIs; not source array/float/BigInt syntax'
    echo 'Pending: runtime aggregates, pointers/ownership, floats, memory SSA, full ABI, self-hosting' ;;
  *) printf 'Kru: unknown or retired command: %s (see help and archive/)\n' "$command" >&2;exit 2 ;;
esac
