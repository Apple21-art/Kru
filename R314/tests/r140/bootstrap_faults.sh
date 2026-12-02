#!/usr/bin/env bash
set -euo pipefail
root=${1:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)}
source "$root/tools/cli/bootstrap.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r140-faults.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
bootstrap_dir=$work
printf replacement > "$work/source"
digest=$(sha256sum < "$work/source");digest=${digest%% *}
for fault in mktemp cp chmod verify_hash mv; do
 (
 printf original > "$work/target"
 case $fault in
 mktemp) mktemp(){ return 70; };;
 cp) cp(){ printf partial > "${@: -1}"; return 70; };;
 chmod) chmod(){ return 70; };;
 verify_hash) verify_hash(){ return 70; };;
 mv) mv(){ return 70; };;
 esac
 status=0
 publish_bootstrap_cache "$work/source" "$digest" "$work/target" || status=$?
 [[ $status != 0 && $(cat "$work/target") == original ]]
 [[ $(find "$work" -name '.kru-bootstrap.*' | wc -l) == 0 ]]
 printf '%s: rejection preserves old target and cleans temp\n' "$fault"
 )
done
