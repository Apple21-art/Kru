# Unified native pipeline. Sourced by ./kru after the historical helpers.
# Only R0/R2 and released freestanding native images execute compiler passes.
# compiler/pins.sh is the release's explicit hash pin list.
source "$root/compiler/pins.sh"
source "$root/tools/modules/resolve.sh"
# Stage identities retain their wire-format names for compatibility.
ensure_stage37() {
  local kind=$1 stage_dir stage_name expected_bundle expected_elf target
  case "$kind" in
    source) stage_dir=frontend;stage_name=source37;expected_bundle=$source37_bundle_digest;expected_elf=$source37_elf_digest ;;
    ssa) stage_dir=ssa;stage_name=ssa37;expected_bundle=$ssa37_bundle_digest;expected_elf=$ssa37_elf_digest ;;
    machine) stage_dir=machine;stage_name=machine37;expected_bundle=$machine37_bundle_digest;expected_elf=$machine37_elf_digest ;;
    link) stage_dir=link;stage_name=elf-link37;expected_bundle=$link37_bundle_digest;expected_elf=$link37_elf_digest ;;
    object) stage_dir=object;stage_name=elf-object34;expected_bundle=$mach34_obj_bundle_digest;expected_elf=$mach34_obj_elf_digest ;;
    *) echo 'Kru: unknown native stage' >&2;return 2 ;;
  esac
  ensure_bootstrap
  local bundle="$root/compiler/$stage_dir/$stage_name.bundle.hex"
  verify_hash "$expected_bundle" "$bundle"
  target="$bootstrap_dir/kru-$stage_name.elf"
  if [[ -x $target ]] && verify_hash "$expected_elf" "$target" >/dev/null 2>&1;then return 0;fi
  (
    local scratch release_image="$root/compiler/prebuilt/kru-$stage_name.elf"
    scratch=$(mktemp -d "$root/build/.stage.XXXXXXXX")
    trap 'rm -rf -- "$scratch"' EXIT
    if [[ -f $release_image ]]; then
      # The packaged binary must be pinned: NEVER execute unverified bytes.
      verify_hash "$expected_elf" "$release_image" || exit 1
      cp -- "$release_image" "$scratch/$stage_name.elf"
    else
      # Developer checkout without prebuilt images: use the original R2 path.
      "$bootstrap_dir/kru-image.elf" --exec "$scratch" "$stage_name.elf" < "$bundle"
    fi
    verify_hash "$expected_elf" "$scratch/$stage_name.elf"
    chmod u+x -- "$scratch/$stage_name.elf"
    mv -fT -- "$scratch/$stage_name.elf" "$target"
  )
}
# Verify a warm production tree in one hash process. Relative manifest paths
# are fixed here, so spaces/backslashes/newlines in the installation directory
# never enter sha256sum's filename parser. Every new CLI process rechecks all
# bytes; on a missing or damaged cache, the normal per-stage path reconstructs
# or rejects it. This only primes invocation-local verification entries.
prime_verified_pipeline() {
  local -a paths=(
    compiler/bootstrap/seed/kru-seed.elf compiler/bootstrap/image/kru-image.elf
    build/bootstrap/kru-seed.elf build/bootstrap/kru-image.elf
    compiler/frontend/source37.bundle.hex compiler/ssa/ssa37.bundle.hex
    compiler/machine/machine37.bundle.hex compiler/object/elf-object34.bundle.hex
    compiler/link/elf-link37.bundle.hex
    build/bootstrap/kru-source37.elf build/bootstrap/kru-ssa37.elf
    build/bootstrap/kru-machine37.elf build/bootstrap/kru-elf-object34.elf
    build/bootstrap/kru-elf-link37.elf
  )
  local -a sums=(
    "$seed_digest" "$image_digest" "$seed_digest" "$image_digest"
    "$source37_bundle_digest" "$ssa37_bundle_digest" "$machine37_bundle_digest"
    "$mach34_obj_bundle_digest" "$link37_bundle_digest"
    "$source37_elf_digest" "$ssa37_elf_digest" "$machine37_elf_digest"
    "$mach34_obj_elf_digest" "$link37_elf_digest"
  )
  local index
  for index in 2 3 9 10 11 12 13;do
    [[ -x $root/${paths[$index]} ]] || return 0
  done
  if {
    for index in "${!paths[@]}";do printf '%s  %s\n' "${sums[$index]}" "${paths[$index]}";done
  } | (cd -- "$root";exec sha256sum --status -c -) 2>/dev/null;then
    for index in "${!paths[@]}";do
      kru_verified["${sums[$index]}:$root/${paths[$index]}"]=1
    done
    kru_boot_ready=1
  fi
  return 0
}
unified37_flow() (
  set -euo pipefail
  local input=$1 output=$2 from=$3 mode=$4 parent scratch current
  [[ -f $input && ! -L $input && ! -L $output && ( ! -e $output || -f $output ) ]] || { echo 'Kru: invalid/symlink input or output' >&2;exit 3; }
  [[ ! $input -ef $output ]] || { echo 'Kru: input and output refer to the same file' >&2;exit 3; }
  parent=$(dirname -- "$output")
  [[ -d $parent ]] || { echo 'Kru: output directory absent' >&2;exit 3; }
  scratch=$(mktemp -d "$parent/.kru-unified37.XXXXXXXX")
  trap 'rm -rf -- "$scratch"' EXIT
  if [[ $from == source ]]; then
    # Most small source files have no `use` declarations. Keep them in
    # their original file: an unnecessary copy costs another process/IO.
    if [[ ${KRU_STAGE_FLOW:-stream} != files ]] &&
       ! LC_ALL=C grep -qE '^[[:space:]]*use[[:space:]]' -- "$input"; then
      current="$input"
    else
      kru_resolve_source "$input" "$scratch/owned-input"
      current="$scratch/owned-input"
    fi
  else
    cp -- "$input" "$scratch/owned-input"
    current="$scratch/owned-input"
  fi
  prime_verified_pipeline "$mode"
  if [[ $from == source && ( $mode == linked || $mode == object || $mode == check || $mode == direct ) &&
        ${KRU_STAGE_FLOW:-stream} != files ]]; then
    ensure_stage37 source
    ensure_stage37 ssa
    ensure_stage37 machine
    if [[ $mode == direct ]]; then
      "$bootstrap_dir/kru-source37.elf" --typed < "$current" |
        "$bootstrap_dir/kru-ssa37.elf" |
        "$bootstrap_dir/kru-ssa37.elf" |
        "$bootstrap_dir/kru-machine37.elf" > "$scratch/program.elf"
      [[ -s $scratch/program.elf ]] || exit 79
      chmod 755 -- "$scratch/program.elf"
      mv -fT -- "$scratch/program.elf" "$output"
      exit 0
    fi
    if [[ $mode == linked || $mode == object ]]; then
      ensure_stage37 object
      "$bootstrap_dir/kru-source37.elf" --typed < "$current" |
        "$bootstrap_dir/kru-ssa37.elf" |
        "$bootstrap_dir/kru-ssa37.elf" |
        "$bootstrap_dir/kru-machine37.elf" |
        "$bootstrap_dir/kru-elf-object34.elf" > "$scratch/program.o"
      [[ -s $scratch/program.o ]] || exit 79
      if [[ $mode == object ]]; then
        mv -fT -- "$scratch/program.o" "$output"
      else
        link37_flow "$scratch/linked.elf" "$scratch/program.o"
        mv -fT -- "$scratch/linked.elf" "$output"
      fi
    else
      "$bootstrap_dir/kru-source37.elf" --typed < "$current" |
        "$bootstrap_dir/kru-ssa37.elf" |
        "$bootstrap_dir/kru-ssa37.elf" |
        "$bootstrap_dir/kru-machine37.elf" > /dev/null
    fi
    exit 0
  fi
  if [[ $from == source ]];then
    ensure_stage37 source
    # Production builds retain typed HIR/SSA; legacy source views stay stable.
    if [[ $mode == linked || $mode == object || $mode == check || ${5:-} == typed ]];then
      "$bootstrap_dir/kru-source37.elf" --typed < "$current" > "$scratch/program.khir"
    else
      "$bootstrap_dir/kru-source37.elf" < "$current" > "$scratch/program.khir"
    fi
    current="$scratch/program.khir"
    from=hir
  fi
  # Fast stream mode for the common full native path. Native processes
  # remain independent, first-party and checksum-pinned. Pipes avoid
  # materializing intermediate HIR, SSA, Machine IR, and linked-input ELF.
  # Other IR-export commands retain their precise on-disk interfaces.
  if [[ $from == hir && ( $mode == linked || $mode == object || $mode == check || $mode == direct ) &&
        ${KRU_STAGE_FLOW:-stream} != files ]]; then
    ensure_stage37 ssa
    ensure_stage37 machine
    if [[ $mode == direct ]]; then
      "$bootstrap_dir/kru-ssa37.elf" < "$current" |
        "$bootstrap_dir/kru-ssa37.elf" |
        "$bootstrap_dir/kru-machine37.elf" > "$scratch/program.elf"
      [[ -s $scratch/program.elf ]] || exit 79
      chmod 755 -- "$scratch/program.elf"
      mv -fT -- "$scratch/program.elf" "$output"
      exit 0
    fi
    if [[ $mode == linked || $mode == object ]]; then
      ensure_stage37 object
      "$bootstrap_dir/kru-ssa37.elf" < "$current" |
        "$bootstrap_dir/kru-ssa37.elf" |
        "$bootstrap_dir/kru-machine37.elf" |
        "$bootstrap_dir/kru-elf-object34.elf" > "$scratch/program.o"
      [[ -s $scratch/program.o ]] || exit 79
      if [[ $mode == object ]]; then
        mv -fT -- "$scratch/program.o" "$output"
      else
        link37_flow "$scratch/linked.elf" "$scratch/program.o"
        mv -fT -- "$scratch/linked.elf" "$output"
      fi
    else
      "$bootstrap_dir/kru-ssa37.elf" < "$current" |
        "$bootstrap_dir/kru-ssa37.elf" |
        "$bootstrap_dir/kru-machine37.elf" > /dev/null
    fi
    exit 0
  fi
  if [[ $mode == hir && $from == hir ]];then
    mv -fT -- "$current" "$output";exit 0
  fi
  if [[ $mode == fnir && $from == hir ]];then
    ensure_stage37 ssa
    "$bootstrap_dir/kru-ssa37.elf" --function-ir < "$current" > "$scratch/program.fn150"
    [[ -s $scratch/program.fn150 ]] || exit 79
    mv -fT -- "$scratch/program.fn150" "$output";exit 0
  fi
  if [[ $from == hir ]];then
    ensure_stage37 ssa
    "$bootstrap_dir/kru-ssa37.elf" < "$current" > "$scratch/program.kssa"
    current="$scratch/program.kssa"
    from=ssa
  fi
  if [[ $mode == ssa && $from == ssa ]];then
    mv -fT -- "$current" "$output";exit 0
  fi
  if [[ $from == ssa ]];then
    ensure_stage37 ssa
    "$bootstrap_dir/kru-ssa37.elf" < "$current" > "$scratch/program.kmach"
    current="$scratch/program.kmach"
    from=machine
  fi
  [[ $from == machine ]] || exit 2
  if [[ $mode == machine ]];then
    # The native backend independently checks def/use, CFG and operand legality.
    ensure_stage37 machine
    "$bootstrap_dir/kru-machine37.elf" < "$current" > "$scratch/verified.elf"
    mv -fT -- "$current" "$output";exit 0
  fi
  ensure_stage37 machine
  "$bootstrap_dir/kru-machine37.elf" < "$current" > "$scratch/program.elf"
  [[ -s $scratch/program.elf ]] || exit 79
  if [[ $mode == check ]];then exit 0;fi
  if [[ $mode == object || $mode == linked ]];then
    ensure_stage37 object
    "$bootstrap_dir/kru-elf-object34.elf" < "$scratch/program.elf" > "$scratch/program.o"
    [[ -s $scratch/program.o ]] || exit 79
    if [[ $mode == object ]];then mv -fT -- "$scratch/program.o" "$output";exit 0;fi
    link37_flow "$scratch/linked.elf" "$scratch/program.o"
    mv -fT -- "$scratch/linked.elf" "$output";exit 0
  fi
  [[ $mode == elf || $mode == direct ]] || exit 2
  chmod 755 -- "$scratch/program.elf"
  mv -fT -- "$scratch/program.elf" "$output"
)
link37_flow() (
  set -euo pipefail
  (( $# >= 2 && $# <= 9 )) || { echo 'Kru: expected output and 1..8 objects' >&2;exit 2; }
  local output=$1;shift
  local parent scratch obj size
  [[ ! -L $output && ( ! -e $output || -f $output ) ]] || { echo 'Kru: symlink output rejected' >&2;exit 3; }
  parent=$(dirname -- "$output")
  [[ -d $parent ]] || { echo 'Kru: output directory absent' >&2;exit 3; }
  ensure_stage37 link
  scratch=$(mktemp -d "$parent/.kru-link37.XXXXXXXX")
  trap 'rm -rf -- "$scratch"' EXIT
  for obj in "$@";do
    [[ -f $obj && ! -L $obj ]] || { echo 'Kru: invalid input object' >&2;exit 3; }
  done
  {
    printf KRULNK35
    link35_u32 "$#";link35_u32 0
    for obj in "$@";do
      size=$(wc -c < "$obj")
      (( size >= 64 && size <= 33554432 )) || { echo 'Kru: object size out of range' >&2;exit 3; }
      link35_u32 "$size"
    done
    for obj in "$@";do cat -- "$obj";done
  } > "$scratch/input.link"
  "$bootstrap_dir/kru-elf-link37.elf" < "$scratch/input.link" > "$scratch/program.elf"
  [[ -s $scratch/program.elf ]] || exit 79
  chmod 755 -- "$scratch/program.elf"
  mv -fT -- "$scratch/program.elf" "$output"
)
