# One implementation for every pinned native library object.
runtime_list() {
  local name image bundle ih bh oh
  while read -r name image bundle ih bh oh;do
    [[ $name == \#* || -z $name ]] || printf '%s\n' "$name"
  done < "$root/runtime/objects.tsv"
}
runtime_object() (
  set -euo pipefail
  [[ $# == 2 ]] || { echo 'Kru runtime: expected NAME OUTPUT.o' >&2;exit 2; }
  local wanted=$1 target=$2 parent scratch name img bundle ih bh oh found=0
  while read -r name img bundle ih bh oh;do
    if [[ $name == "$wanted" ]];then found=1;break;fi
  done < "$root/runtime/objects.tsv"
  [[ $found == 1 ]] || { echo "Kru runtime: unknown library: $wanted" >&2;exit 2; }
  parent=$(dirname -- "$target")
  [[ -d $parent && ! -L $target && ( ! -e $target || -f $target ) ]] || {
    echo 'Kru runtime: invalid output path' >&2;exit 3;
  }
  ensure_bootstrap
  verify_hash "$ih" "$root/$img"
  verify_hash "$bh" "$root/$bundle"
  scratch=$(mktemp -d "$parent/.kru-object.XXXXXXXX")
  trap 'rm -rf -- "$scratch"' EXIT
  "$bootstrap_dir/kru-seed.elf" --exec "$scratch" r0.o < "$root/$img"
  "$bootstrap_dir/kru-image.elf" --exec "$scratch" r2.o < "$root/$bundle"
  cmp -s -- "$scratch/r0.o" "$scratch/r2.o" || { echo 'Kru runtime: R0/R2 mismatch' >&2;exit 4; }
  verify_hash "$oh" "$scratch/r2.o"
  chmod 644 -- "$scratch/r2.o"
  mv -fT -- "$scratch/r2.o" "$target"
)
runtime_dispatch() {
  local command=$1;shift
  case "$command" in
    runtime)
      (( $# >= 1 )) || return 2
      local action=$1;shift
      case "$action" in
        list) [[ $# == 0 ]] || return 2;runtime_list ;;
        object) runtime_object "$@" ;;
        *) echo 'Kru runtime: expected list or object' >&2;return 2 ;;
      esac ;;
    numeric|numeric41)
      local family=numeric42
      [[ $command != numeric41 ]] || family=numeric41
      source "$root/runtime/$family/stream.sh"
      "${family}_stream" "$@" ;;
    numeric-object) [[ $# == 1 ]] || return 2;runtime_object numeric42 "$1" ;;
    *-object)
      [[ $# == 1 ]] || return 2
      runtime_object "${command%-object}" "$1" ;;
    *-test)
      [[ $# == 0 ]] || return 2
      local family=${command%-test}
      [[ $family != numeric ]] || family=numeric42
      [[ -f $root/tests/$family/run.sh ]] || return 2
      bash "$root/tests/$family/run.sh" ;;
    *) return 2 ;;
  esac
}
