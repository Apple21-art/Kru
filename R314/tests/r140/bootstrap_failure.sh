#!/usr/bin/env bash
set -euo pipefail
root=${1:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)}
source "$root/tools/cli/bootstrap.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r140-failure.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
bootstrap_dir=$work
printf original > "$work/target"
printf replacement > "$work/source"
digest=$(sha256sum < "$work/source"); digest=${digest%% *}
# Reproduce caller's exact conditional context. cp fails after a partial write.
cp() { printf partial > "${@: -1}"; return 70; }
status=0
publish_bootstrap_cache "$work/source" "$digest" "$work/target" || status=$?
unset -f cp
printf 'publish_status=%s target=%s\n' "$status" "$(cat "$work/target")"
[[ $status != 0 && $(cat "$work/target") == original ]]
