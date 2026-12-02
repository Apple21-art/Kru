#!/bin/sh
# R273: compile both native release images before touching the installed pair.
# A failed assemble/link/smoke/fault injection leaves both old images unchanged.
# Rollback covers a failed publication; we do not claim atomic multi-file swap.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$ROOT"
functions=4096 input=4 output=8 strings=32768 locals=4096
ssa_kib=16384 ssa_nodes=131072 ssa_edges=524288
while [ "$#" -gt 0 ]; do
    key=$1; shift
    case "$key" in
        --functions|--input-mib|--output-mib|--string-bytes|--locals|--ssa-kib|--ssa-nodes|--ssa-edges)
            [ "$#" -gt 0 ] || { echo "Missing value for $key" >&2; exit 2; }
            value=$1; shift
            case "$value" in ''|*[!0-9]*) echo "Invalid integer: $value" >&2; exit 2;; esac
            value=$(printf '%s' "$value" | sed 's/^0*//'); [ -n "$value" ] || value=0
            [ "${#value}" -le 7 ] || exit 2
            case "$key" in
                --functions) functions=$value;; --input-mib) input=$value;;
                --output-mib) output=$value;; --string-bytes) strings=$value;;
                --locals) locals=$value;; --ssa-kib) ssa_kib=$value;;
                --ssa-nodes) ssa_nodes=$value;; --ssa-edges) ssa_edges=$value;;
            esac;;
        --help|-h) echo 'R273 budgets: --functions 256..65535 --input-mib 4..256 --output-mib 8..512 --string-bytes 256..65535 --locals 4096..8192 --ssa-kib 2048..65536 --ssa-nodes 131072|262144|524288 --ssa-edges 524288|1048576|2097152'; exit 0;;
        *) echo "Unexpected option: $key" >&2; exit 2;;
    esac
done
if [ "$functions" -lt 256 ] || [ "$functions" -gt 65535 ] ||
   [ "$input" -lt 4 ] || [ "$input" -gt 256 ] ||
   [ "$output" -lt 8 ] || [ "$output" -gt 512 ] ||
   [ "$strings" -lt 256 ] || [ "$strings" -gt 65535 ] ||
   [ "$locals" -lt 4096 ] || [ "$locals" -gt 8192 ] ||
   [ "$ssa_kib" -lt 2048 ] || [ "$ssa_kib" -gt 65536 ] ||
   { [ "$ssa_nodes" -ne 131072 ] && [ "$ssa_nodes" -ne 262144 ] && [ "$ssa_nodes" -ne 524288 ]; } ||
   { [ "$ssa_edges" -ne 524288 ] && [ "$ssa_edges" -ne 1048576 ] && [ "$ssa_edges" -ne 2097152 ]; }; then
    echo 'Invalid R273 build resource profile' >&2; exit 2
fi
for tool in as ld sha256sum od sed dd strip install cmp mktemp perl sort mkdir cut grep flock; do command -v "$tool" >/dev/null; done
# Serialize rebuilds within a source tree; release staging is otherwise race-prone.
# The persistent lockfile holds no compiler data and is omitted from the kit.
exec 9>"$ROOT/.kru-build.lock"
if ! flock -n 9; then echo "kru: another native rebuild is already active" >&2; exit 75; fi
# R274 migration guard: never replace versioned root launch symlinks with
# unrelated historical executable files. Use the generation publisher.
if [ -L "$ROOT/kru" ] || [ -L "$ROOT/kru-wide180" ]; then
    echo 'kru: versioned-root installation; use rebuild_r274.sh' >&2
    exit 75
fi
work=$(mktemp -d "$ROOT/.r273-rebuild.XXXXXX")
cp compiler/machine/wide180.sha256 "$work/original-pin"
restore=0
cleanup() {
    rc=$?
    trap - EXIT HUP INT TERM
    if [ "$restore" -eq 1 ]; then
        if [ -f "$work/old-kru-wide180" ]; then install -m 755 "$work/old-kru-wide180" "$ROOT/kru-wide180"; fi
        if [ -f "$work/old-kru" ]; then install -m 755 "$work/old-kru" "$ROOT/kru"; fi
        if [ -f "$work/metadata-list" ]; then
            while IFS= read -r path; do
                if [ -f "$work/old-meta/$path" ]; then
                    cp -p "$work/old-meta/$path" "$ROOT/$path"
                else
                    rm -f "$ROOT/$path"
                fi
            done < "$work/metadata-list"
        fi
    fi
    rm -rf "$work"
    exit "$rc"
}
trap cleanup EXIT HUP INT TERM
as --64 \
  --defsym "KRU_MAX_FUNCTIONS=$functions" \
  --defsym "KRU_MAX_INPUT_MIB=$input" \
  --defsym "KRU_MAX_OUTPUT_MIB=$output" \
  --defsym "KRU_MAX_STRING_BYTES=$strings" \
  --defsym "KRU_MAX_LOCALS=$locals" \
  --defsym "KRU_SSA_BUDGET_KIB=$ssa_kib" \
  --defsym "KRU_SSA_NODES=$ssa_nodes" \
  --defsym "KRU_SSA_EDGES=$ssa_edges" \
  -I "$ROOT" -o "$work/backend.o" compiler/machine/wide179.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack \
  -o "$work/kru-wide180" "$work/backend.o"
# Assemble the pinned CLI in an isolated source overlay. NEVER modify the
# installed digest while staging: concurrent readers must not see a candidate
# hash paired with an old backend. Only two include sites are rewritten.
sha256sum "$work/kru-wide180" | perl -ne 'print pack("H*",(split)[0])' > "$work/new-pin"
export R273_PIN_PATH="$work/new-pin"
export R273_COMMANDS_PATH="$work/commands165.S"
perl -pe 's@^n179_pin: \.incbin "compiler/machine/wide180\.sha256"$@n179_pin: .incbin "$ENV{R273_PIN_PATH}"@' \
    compiler/native_driver/commands165.S > "$work/commands165.S"
perl -pe 's@^\.include "compiler/native_driver/commands165\.S"$@.include "$ENV{R273_COMMANDS_PATH}"@' \
    compiler/native_driver/driver75.S > "$work/driver273.S"
grep -qF "n179_pin: .incbin \"$work/new-pin\"" "$work/commands165.S"
grep -qF ".include \"$work/commands165.S\"" "$work/driver273.S"
as --64 -I "$ROOT" -o "$work/driver.o" "$work/driver273.S"
ld -z noexecstack -nostdlib -o "$work/kru" "$work/driver.o"
strip -s "$work/kru"
# Candidate compiler and candidate CLI are adjacent; versioned code must
# run from staging, rather than using an old production binary inadvertently.
cat > "$work/smoke.kru" <<'KRU'
struct P{x:i32,y:i32}
fn f(n:i32)->P{ret P{x:n+1,y:n+2};}
fn main()->i32{let p:=f(7);ret p.x+p.y;}
KRU
printf 'fn main()->i32{ret 19;}\n' > "$work/scalar.kru"
"$work/kru-wide180" "$work/scalar.kru" "$work/plain.elf"
set +e
"$work/plain.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 19 ] || { echo 'R273 staged native smoke failed' >&2; exit 1; }
"$work/kru" wide-native "$work/smoke.kru" "$work/paired.elf"
set +e
"$work/paired.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 17 ] || { echo 'R273 staged public CLI smoke failed' >&2; exit 1; }
"$work/kru" --version | grep -q 'R273'
# Fault-injection check at the exact post-assembly / pre-publication point.
# The prior builder briefly changed this shared digest at this stage.
if [ "${KRU_R273_PROBE_LIVE_PIN:-0}" = 1 ]; then
    cmp -s "$work/original-pin" compiler/machine/wide180.sha256 || exit 90
    exit 76
fi
# Stage all reproducibility metadata first. The publication phase must
# never generate its metadata from files that might have changed mid-release.
pins="native75_digest=$(sha256sum "$work/kru" | cut -d ' ' -f1)"
i=0
while [ "$i" -lt 8 ]; do
    dd if="$work/kru" of="$work/chunk" bs=32768 skip="$i" count=1 2>/dev/null
    [ -s "$work/chunk" ] || break
    {
        echo '# Kru R75 native CLI seed chunk'
        od -An -tx1 -v -w32 "$work/chunk" | sed 's/^ *//'
    } > "$work/new-part$i.hex"
    digest=$(sha256sum "$work/new-part$i.hex" | cut -d ' ' -f1)
    pins="$pins
native75_part${i}_digest=$digest"
    i=$((i+1))
done
printf '%s\n' "$pins" > "$work/new-pins"
printf 'functions=%s\ninput_mib=%s\noutput_mib=%s\nstring_bytes=%s\nlocals=%s\nssa_budget_kib=%s\nssa_nodes=%s\nssa_edges=%s\n' \
    "$functions" "$input" "$output" "$strings" "$locals" "$ssa_kib" "$ssa_nodes" "$ssa_edges" > "$work/new-budget"
# Enumerate every metadata file that can be touched, including names that
# did not previously exist (so rollback deletes them if needed).
{
    echo compiler/machine/wide180.sha256
    echo compiler/native_driver/pins.sh
    echo compiler/native_driver/native165.pins
    echo compiler/machine/resource_budget_r273.txt
    echo compiler/machine/function_capacity_r238.txt
    for n in 271 270 266 261 258 249 248 244 243 241 240 239; do
        echo "compiler/machine/resource_budget_r${n}.txt"
    done
    for p in compiler/native_driver/driver75.part*.hex; do
        [ -f "$p" ] && echo "$p"
    done
    j=0
    while [ "$j" -lt "$i" ]; do
        echo "compiler/native_driver/driver75.part$j.hex"
        j=$((j+1))
    done
} | sort -u > "$work/metadata-list"
mkdir -p "$work/old-meta/compiler/native_driver" "$work/old-meta/compiler/machine"
while IFS= read -r path; do
    [ -f "$path" ] && cp -p "$path" "$work/old-meta/$path"
done < "$work/metadata-list"
# Test-only failure point: do not touch installed images on staged failures.
if [ "${KRU_R273_FAIL_BEFORE_PUBLISH:-0}" = 1 ]; then
    echo 'R273 injected pre-publication failure' >&2
    exit 77
fi
cp -p "$ROOT/kru-wide180" "$work/old-kru-wide180"
cp -p "$ROOT/kru" "$work/old-kru"
restore=1
install -m 755 "$work/kru-wide180" "$ROOT/kru-wide180"
if [ "${KRU_R273_FAIL_AFTER_BACKEND:-0}" = 1 ]; then
    echo 'R273 injected backend-publication failure' >&2
    exit 78
fi
install -m 755 "$work/kru" "$ROOT/kru"
cmp -s "$work/kru-wide180" "$ROOT/kru-wide180"
cmp -s "$work/kru" "$ROOT/kru"
# Replace SHA pin and CLI seed chunks only after both executables match.
cp "$work/new-pin" compiler/machine/wide180.sha256
cp "$work/new-pins" compiler/native_driver/pins.sh
cp "$work/new-pins" compiler/native_driver/native165.pins
for p in compiler/native_driver/driver75.part*.hex; do
    [ -f "$p" ] && rm "$p"
done
j=0
while [ "$j" -lt "$i" ]; do
    cp "$work/new-part$j.hex" "compiler/native_driver/driver75.part$j.hex"
    j=$((j+1))
done
cp "$work/new-budget" compiler/machine/resource_budget_r273.txt
for n in 271 270 266 261 258 249 248 244 243 241 240 239; do
    cp "$work/new-budget" "compiler/machine/resource_budget_r${n}.txt"
done
printf '%s\n' "$functions" > compiler/machine/function_capacity_r238.txt
if [ "${KRU_R273_FAIL_AFTER_METADATA:-0}" = 1 ]; then
    echo 'R273 injected metadata-publication failure' >&2
    exit 79
fi
cmp -s "$work/new-pin" compiler/machine/wide180.sha256
cmp -s "$work/new-pins" compiler/native_driver/pins.sh
cmp -s "$work/new-budget" compiler/machine/resource_budget_r273.txt
restore=0
printf 'R273 native images: backend=%s bytes, CLI=%s bytes, staged pair smoke passed.\n' \
    "$(wc -c < kru-wide180)" "$(wc -c < kru)"
