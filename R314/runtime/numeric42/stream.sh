# R42 native CPU-dispatched numerical kernels. Sourced after tools/cli/pipeline.sh.
# R0/R2 restore immutable machine bytes. No GCC/as/ld/Python at runtime.
numeric42_obj_digest=23f79c087cdcff43afc259138274eb093f83ce9dc8d900334183e6558ed7285a
numeric42_obj_image_digest=aec202de776ca5dccdd4c63c794d59463e00332d187593144e1364fc363c6ad4
numeric42_obj_bundle_digest=8a13671e6168e06a0412fae026db7a6982f3fc5dceb4311256b798b3b2d0e64e
numeric42_cli_digest=aa22e5742eb82b45edcc445fdf064fdd5f1a70dd41d211c0155081d51d679821
numeric42_cli_bundle_digest=c577335d3362da626cf64943cd033051f89bdf68a58877243e1cc0c34ed26030
numeric42_cli_image_digest=44a8fc1d4fbb74a03cb9fd379a4e8cb3a63a2f4136aba9ace5ed7d770f487658

ensure_numeric42() (
  set -euo pipefail
  ensure_bootstrap
  local dir="$root/runtime/numeric42" target="$bootstrap_dir/kru-numeric42.elf" scratch
  verify_hash "$numeric42_cli_bundle_digest" "$dir/kru_numeric42_cli.bundle.hex"
  verify_hash "$numeric42_cli_image_digest" "$dir/kru_numeric42_cli.elf.hex"
  if [[ -x $target ]] && verify_hash "$numeric42_cli_digest" "$target" >/dev/null 2>&1; then return; fi
  scratch=$(mktemp -d "$root/build/.numeric42-image.XXXXXXXX")
  trap 'rm -rf -- "$scratch"' EXIT
  "$bootstrap_dir/kru-image.elf" --exec "$scratch" kru-numeric42.elf < "$dir/kru_numeric42_cli.bundle.hex"
  verify_hash "$numeric42_cli_digest" "$scratch/kru-numeric42.elf"
  chmod 755 "$scratch/kru-numeric42.elf"
  mv -fT -- "$scratch/kru-numeric42.elf" "$target"
)

numeric42_stream() (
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
  ensure_numeric42
  scratch=$(mktemp -d "$parent/.numeric42-output.XXXXXXXX")
  trap 'rm -rf -- "$scratch"' EXIT
  if [[ -n ${b:-} ]];then
    "$bootstrap_dir/kru-numeric42.elf" "$op" "$a" "$b" > "$scratch/out"
  else
    "$bootstrap_dir/kru-numeric42.elf" "$op" "$a" > "$scratch/out"
  fi
  chmod 644 "$scratch/out"
  mv -fT -- "$scratch/out" "$output"
)
