# R41 native numeric kernels. Sourced after tools/cli/pipeline.sh.
# R0/R2 restore immutable machine bytes. No GCC/as/ld/Python at runtime.
numeric41_obj_digest=5111e3dee1a8ed67b2428f12bad3018a6fdf7190ac71d50789d10c740ccfd3e1
numeric41_obj_image_digest=1af260c65d9a276e75ef4237b161bdcc8e27f6be3f0e5f70700221bf587fff05
numeric41_obj_bundle_digest=2c054111f90e3e8b756bd5a2058bf2ec993d334eb64551dfa9052cac5462a3be
numeric41_cli_digest=1f2b0f68f1c450330a2646adebaae26dd5fce82769946c02b1b7e24436d994d0
numeric41_cli_bundle_digest=cd4939c9c669c437a09344e76d4d5681c31fc5a875fcb6fba57fd71e1f4abd89
numeric41_cli_image_digest=f3e582e4c7690e1a6ef4b7d023e4f03de6846528204df8ad6b703398679e0d11

ensure_numeric41() (
  set -euo pipefail
  ensure_bootstrap
  local dir="$root/runtime/numeric41" target="$bootstrap_dir/kru-numeric41.elf" scratch
  verify_hash "$numeric41_cli_bundle_digest" "$dir/kru_numeric41_cli.bundle.hex"
  verify_hash "$numeric41_cli_image_digest" "$dir/kru_numeric41_cli.elf.hex"
  if [[ -x $target ]] && verify_hash "$numeric41_cli_digest" "$target" >/dev/null 2>&1; then return; fi
  scratch=$(mktemp -d "$root/build/.numeric41-image.XXXXXXXX")
  trap 'rm -rf -- "$scratch"' EXIT
  "$bootstrap_dir/kru-image.elf" --exec "$scratch" kru-numeric41.elf < "$dir/kru_numeric41_cli.bundle.hex"
  verify_hash "$numeric41_cli_digest" "$scratch/kru-numeric41.elf"
  chmod 755 "$scratch/kru-numeric41.elf"
  mv -fT -- "$scratch/kru-numeric41.elf" "$target"
)

numeric41_stream() (
  set -euo pipefail
  (( $# == 3 || $# == 4 )) || { echo 'Kru numeric: bad argument count' >&2;exit 2; }
  local op="$1" a="$2" b output parent scratch
  case "$op" in
    f64-add|f64-mul|f64-dot|i32-add)
      (( $# == 4 )) || exit 2
      b="$3";output="$4"
      [[ -f $b && ! -L $b ]] || { echo 'Kru numeric: invalid second input' >&2;exit 3; } ;;
    f64-sum|i32-sum)
      (( $# == 3 )) || exit 2
      output="$3" ;;
    *) echo 'Kru numeric: unsupported operation' >&2;exit 2 ;;
  esac
  [[ -f $a && ! -L $a && ! -L $output && ( ! -e $output || -f $output ) ]] || {
    echo 'Kru numeric: invalid input/output' >&2;exit 3;
  }
  parent=$(dirname -- "$output")
  [[ -d $parent ]] || { echo 'Kru numeric: output directory does not exist' >&2;exit 3; }
  ensure_numeric41
  scratch=$(mktemp -d "$parent/.numeric41-output.XXXXXXXX")
  trap 'rm -rf -- "$scratch"' EXIT
  if [[ -n ${b:-} ]];then
    "$bootstrap_dir/kru-numeric41.elf" "$op" "$a" "$b" > "$scratch/out"
  else
    "$bootstrap_dir/kru-numeric41.elf" "$op" "$a" > "$scratch/out"
  fi
  chmod 644 "$scratch/out"
  mv -fT -- "$scratch/out" "$output"
)
