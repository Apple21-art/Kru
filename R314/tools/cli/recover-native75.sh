#!/usr/bin/env bash
# Explicit exceptional recovery when the native `kru` command itself is absent.
# Not run by normal builds; reconstructs image from the original first-party R0.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
source "$root/compiler/native_driver/pins.sh"
seed="$root/compiler/bootstrap/seed/kru-seed.elf"
hex="$root/compiler/native_driver/driver75.part0.hex"
[[ -f $seed && ! -L $seed && -f $hex && ! -L $hex && ! -L $root/kru ]] || exit 78
printf '%s  %s\n' '8d5899274197a805e5a8e93337acd3b147ade4559e71a5bd768d14ac5bc7a291' "$seed" | sha256sum --status --check - || exit 78
printf '%s  %s\n' "$native75_part0_digest" "$hex" | sha256sum --status --check - || exit 78
scratch=$(mktemp -d "$root/.kru-native-recovery.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
"$seed" --exec "$scratch" kru < "$hex"
printf '%s  %s\n' "$native75_digest" "$scratch/kru" | sha256sum --status --check - || exit 78
chmod 755 "$scratch/kru"
mv -fT -- "$scratch/kru" "$root/kru"
echo 'Kru R75 first-party native CLI reconstructed and verified from R0'
