#!/bin/sh
# R292 opt-in full-language compatibility router. Every selected backend is
# the actual first-party native Kru compiler; this script is orchestration,
# not a new source frontend or a claim of Machine-SSA replacement parity.
# It NEVER silently falls back: selected route is printed on stderr.
set -eu
usage() { echo 'usage: unified_build.sh SOURCE.kru OUTPUT.elf [--auto|--require-default|--require-wide|--require-machine]' >&2; exit 2; }
[ "$#" -ge 2 ] && [ "$#" -le 3 ] || usage
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
SOURCE=$1
OUT=$2
MODE=${3:---auto}
case "$MODE" in --auto|--require-default|--require-wide|--require-machine) ;; *) usage;; esac
[ -f "$SOURCE" ] || { echo 'R292: missing source' >&2; exit 2; }
[ ! -e "$OUT" ] && [ ! -L "$OUT" ] || { echo 'R292: refusing to overwrite existing output' >&2; exit 17; }
OUTDIR=$(dirname -- "$OUT")
[ -d "$OUTDIR" ] || { echo 'R292: missing output directory' >&2; exit 2; }
TMP=$(mktemp -d "$OUTDIR/.kru-r292-unified.XXXXXXXX") || exit 74
cleanup() { rm -rf -- "$TMP"; }
trap cleanup EXIT HUP INT TERM
backend=''
if [ "$MODE" = '--require-machine' ]; then
    if sh "$ROOT/tools/experimental/r292/build_source.sh" "$SOURCE" "$TMP/candidate.elf" >"$TMP/machine.log" 2>&1; then
        backend='experimental-r292-machine'
    else
        cat "$TMP/machine.log" >&2
        echo 'R292: source rejected by strict Machine backend; no fallback' >&2
        exit 64
    fi
elif [ "$MODE" = '--require-wide' ]; then
    "$ROOT/kru" wide-native "$SOURCE" "$TMP/candidate.elf" || exit $?
    backend='wide-native'
elif [ "$MODE" = '--require-default' ]; then
    "$ROOT/kru" build "$SOURCE" "$TMP/candidate.elf" || exit $?
    backend='default-build'
else
    if "$ROOT/kru" build "$SOURCE" "$TMP/candidate.elf" >"$TMP/default.log" 2>&1; then
        backend='default-build'
    else
        rc=$?
        echo "R292: default build rejected input (status $rc); checking verified IR32 backend" >&2
        cat "$TMP/default.log" >&2
        rm -f "$TMP/candidate.elf"
        if "$ROOT/kru" wide-native "$SOURCE" "$TMP/candidate.elf" >"$TMP/wide.log" 2>&1; then
            backend='wide-native'
        else
            cat "$TMP/wide.log" >&2
            echo 'R292: no supported native compiler accepted source; no ELF published' >&2
            exit 64
        fi
    fi
fi
[ -s "$TMP/candidate.elf" ] || { echo 'R292: backend produced empty output' >&2; exit 74; }
chmod 700 "$TMP/candidate.elf"
# Hard-link publication is atomic and refuses to overwrite existing output;
# the candidate and destination are on the same file system.
ln "$TMP/candidate.elf" "$OUT" || { echo 'R292: output publication failed' >&2; exit 74; }
echo "R292: published via $backend (opt-in compatibility route; not unified Machine backend)" >&2
