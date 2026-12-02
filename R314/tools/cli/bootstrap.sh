# Shared native bootstrap and atomic byte-image publication.
# Cache verification only within this CLI invocation, never across processes.
seed="$root/compiler/bootstrap/seed/kru-seed.elf"
image="$root/compiler/bootstrap/image/kru-image.elf"
bootstrap_dir="$root/build/bootstrap"
seed_digest=8d5899274197a805e5a8e93337acd3b147ade4559e71a5bd768d14ac5bc7a291
image_digest=c4ac64895f0db05c009131c3eb60b0b2ca8694da07cdeb0592303cbbc701bc5f
declare -A kru_verified=()
verify_hash() {
  local expected=$1 target=$2 got key="$1:$2"
  [[ ${kru_verified[$key]:-} == 1 ]] && return 0
  got=$(sha256sum < "$target") || return
  if [[ ${got%% *} != "$expected" ]]; then
    printf 'Kru: bootstrap hash mismatch: %s\n' "$target" >&2
    return 1
  fi
  kru_verified[$key]=1
}
bootstrap_native() (
  set -euo pipefail
  verify_hash "$seed_digest" "$seed"
  verify_hash "$image_digest" "$image"
  chmod u+x -- "$seed" "$image"
  mkdir -p -- "$bootstrap_dir"
  local tmp
  tmp=$(mktemp -d "$root/build/.bootstrap.XXXXXXXX")
  trap 'rm -rf -- "$tmp"' EXIT
  "$seed" --exec "$tmp" seed.elf < "$root/compiler/bootstrap/seed/kru-seed.hex"
  cmp -s -- "$tmp/seed.elf" "$seed"
  "$tmp/seed.elf" --exec "$tmp" image-r1.elf < "$root/compiler/bootstrap/image/kru-image.hex"
  cmp -s -- "$tmp/image-r1.elf" "$image"
  "$tmp/image-r1.elf" --exec "$tmp" image-r2.elf < "$root/compiler/bootstrap/image/self.bundle.hex"
  cmp -s -- "$tmp/image-r2.elf" "$image"
  "$tmp/image-r2.elf" --exec "$tmp" image-r3.elf < "$root/compiler/bootstrap/image/self.bundle.hex"
  cmp -s -- "$tmp/image-r3.elf" "$image"
  mv -fT -- "$tmp/seed.elf" "$bootstrap_dir/kru-seed.elf"
  mv -fT -- "$tmp/image-r3.elf" "$bootstrap_dir/kru-image.elf"
  printf 'Kru native bootstrap verified: R0 regeneration and R2 self-link generations\n'
)
publish_bootstrap_cache() (
  set -euo pipefail
  local src=$1 expected=$2 target=$3 tmp
  tmp=$(mktemp "$bootstrap_dir/.kru-bootstrap.XXXXXXXX") || exit 1
  trap 'rm -f -- "$tmp"' EXIT
  cp -- "$src" "$tmp" || exit 1
  chmod u+x -- "$tmp" || exit 1
  verify_hash "$expected" "$tmp" || exit 1
  # Replace the cached name, never truncate a possibly executing inode.
  mv -fT -- "$tmp" "$target" || exit 1
)
ensure_bootstrap() {
  [[ ${kru_boot_ready:-0} == 1 ]] && return 0
  verify_hash "$seed_digest" "$seed"
  verify_hash "$image_digest" "$image"
  mkdir -p -- "$bootstrap_dir"
  # The packaged R0/R2 outputs are pinned and byte-for-byte identical to
  # their verified rebuilds. Ordinary compilation restores missing cached
  # images from those exact release bytes; explicit `kru bootstrap` still
  # executes the complete R0/R2 source bootstrap and fixed-point proof.
  local src name expected target
  for name in seed image; do
    if [[ $name == seed ]]; then src=$seed;expected=$seed_digest
    else src=$image;expected=$image_digest;fi
    target="$bootstrap_dir/kru-$name.elf"
    if [[ -x $target ]] && verify_hash "$expected" "$target" >/dev/null 2>&1; then
      continue
    fi
    verify_hash "$expected" "$src" || return 1
    publish_bootstrap_cache "$src" "$expected" "$target" || return 1
    verify_hash "$expected" "$target" || return 1
  done
  kru_boot_ready=1
}
native_construct() (
  set -euo pipefail
  local builder=$1 input=$2 output=$3 parent scratch
  [[ -f $input && ! -L $input && ! -L $output && ( ! -e $output || -f $output ) ]] || exit 3
  parent=$(dirname -- "$output")
  [[ -d $parent ]] || exit 3
  scratch=$(mktemp -d "$parent/.kru-image.XXXXXXXX")
  trap 'rm -rf -- "$scratch"' EXIT
  "$builder" --exec "$scratch" program < "$input"
  mv -fT -- "$scratch/program" "$output"
)
link35_u32() {
  local val=$1 i oct
  for ((i=0;i<4;i++)); do
    printf -v oct '%03o' "$(( (val >> (i*8)) & 255 ))"
    printf '%b' "\\$oct"
  done
}
