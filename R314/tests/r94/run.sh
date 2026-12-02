#!/usr/bin/env bash
# R94: production native numeric launch; no developer host tool in command path.
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
printf '\1\0\0\0\2\0\0\0' > "$scratch/nums"
# Empty PATH exposes accidental attempts to call Bash, GCC, Python, sha256sum,
# host assemblers, linkers, and any other external command during compilation.
/usr/bin/env -i PATH=/nonexistent ./kru numeric41 i32-sum "$scratch/nums" "$scratch/a"
/usr/bin/env -i PATH=/nonexistent ./kru numeric i32-sum "$scratch/nums" "$scratch/b"
[[ $(od -An -tu4 "$scratch/a") == *3* ]] || exit 1
[[ $(od -An -tu4 "$scratch/b") == *3* ]] || exit 1
[[ $(./kru --version) == "Kru $(<VERSION) "* ]]
./kru bootstrap >/dev/null
printf 'R94 PASS: first-party native numeric41/42 launch, empty-PATH, R0 bootstrap\n'
