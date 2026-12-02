#!/bin/sh
# R308 — build a complete independently verifiable release generation and
# atomically change ONE pointer. Root migration is explicit and offline-only.
# No mutation of root installed executable, SHA pin or CLI seed metadata in
# the default workflow. Old generations remain for already-running readers.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$ROOT"
functions=4096 input=4 output=8 strings=32778 locals=4096
ssa_kib=16384 ssa_nodes=131072 ssa_edges=524288
migrate=0
while [ "$#" -gt 0 ]; do
  key=$1; shift
  case "$key" in
    --migrate-root) migrate=1;;
    --functions|--input-mib|--output-mib|--string-bytes|--locals|--ssa-kib|--ssa-nodes|--ssa-edges)
      [ "$#" -gt 0 ] || { echo "Missing value for $key" >&2; exit 2; }
      value=$1;shift
      case "$value" in ''|*[!0-9]*) echo "Invalid integer: $value" >&2;exit 2;; esac
      value=$(printf '%s' "$value" | sed 's/^0*//'); [ -n "$value" ] || value=0
      [ "${#value}" -le 7 ] || exit 2
      case "$key" in
        --functions) functions=$value;; --input-mib) input=$value;;
        --output-mib) output=$value;; --string-bytes) strings=$value;;
        --locals) locals=$value;; --ssa-kib) ssa_kib=$value;;
        --ssa-nodes) ssa_nodes=$value;; --ssa-edges) ssa_edges=$value;;
      esac;;
    --help|-h)
      echo 'R308 generation publisher: [--migrate-root (offline once)] [--functions 256..65535] [--input-mib 4..256] [--output-mib 8..512] [--string-bytes 256..65535] [--locals 4096..8192] [--ssa-kib 2048..65536] [--ssa-nodes 131072|262144|524288] [--ssa-edges 524288|1048576|2097152]'
      exit 0;;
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
  echo 'Invalid R284 build resource profile' >&2; exit 2
fi
for tool in python3 as ld sha256sum perl grep cmp mktemp mkdir ln mv rm install sed flock cut strip chmod diff; do
  command -v "$tool" >/dev/null || exit 2
done
exec 9>"$ROOT/.kru-build.lock"
if ! flock -n 9; then echo 'kru: another native rebuild is already active' >&2; exit 75;fi
# Fail closed on a malformed half-migrated installation.
if [ -L "$ROOT/kru" ] && [ ! -L "$ROOT/kru-wide180" ]; then exit 75;fi
if [ ! -L "$ROOT/kru" ] && [ -L "$ROOT/kru-wide180" ]; then exit 75;fi
work=$(mktemp -d "$ROOT/.r314-rebuild.XXXXXXXX")
stage=
cleanup() {
  code=$?
  trap - EXIT HUP INT TERM
  [ -z "$stage" ] || rm -rf -- "$stage"
  rm -rf -- "$work"
  exit "$code"
}
trap cleanup EXIT HUP INT TERM
as --64 \
  --defsym KRU_R314_ARRAYS=1 --defsym KRU_R313_DIV=1 \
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
sha256sum "$work/kru-wide180" | perl -ne 'print pack("H*",(split)[0])' > "$work/new-pin"
# R282 machine PHI copy scheduler: a separate native assembly executable.
# It is NOT wired into the production emitter until edge-split, ABI and
# register-allocation contracts are verified. Version alongside the compiler.
as --64 -o "$work/phi279.o" compiler/machine/tools/phi_copies279.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack \
  -o "$work/kru-phi-copies" "$work/phi279.o"
# R282: native SSA-edge to ordered-machine-location scheduler. This
# independently validates and converts each selected real predecessor edge.
as --64 --defsym KRU_R280_EDGE_MODE=1 -o "$work/edge280.o" \
  compiler/machine/tools/phi_copies279.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack \
  -o "$work/kru-phi-edge-lower" "$work/edge280.o"
# R282: independently versioned spill-backed Machine CFG edge emitter.
# It converts real verified SSA PHI copy edges into relocatable x86-64 code.
as --64 --defsym KRU_R280_EDGE_MODE=1 --defsym KRU_R282_MACHINE_MODE=1 \
  -o "$work/phi_machine282.o" compiler/machine/tools/phi_machine282.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack \
  -o "$work/kru-phi-machine" "$work/phi_machine282.o"
# R284: a separate syscall-only linker for two validated Machine PHI edges.
# It materializes executable branch targets, critical-edge blocks and the
# shared successor, without modifying the established full-function emitter.
as --64 -o "$work/phi_cfg283.o" compiler/machine/tools/phi_cfg_link283.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack \
  -o "$work/kru-phi-cfg-link" "$work/phi_cfg283.o"
# R284: syscall-only, opt-in typed SSA scalar Machine block emitter.
# It accepts explicit machine-SSA packets and executes typed definitions
# in their predecessor basic blocks before the verified R282 PHI edges.
as --64 -o "$work/ssa284.o" compiler/machine/tools/ssa_machine284.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack \
  -o "$work/kru-ssa-machine" "$work/ssa284.o"
"$work/kru-phi-copies" < tests/r279/fixtures/swap.in > "$work/swap.out"
cmp tests/r279/fixtures/swap.out "$work/swap.out"
set +e
"$work/kru-phi-copies" < tests/r279/fixtures/invalid.in > "$work/invalid.out"
status=$?
set -e
[ "$status" -eq 64 ] && [ ! -s "$work/invalid.out" ] || {
  echo 'R282 native PHI copy invalid-packet gate failed' >&2;exit 1;
}
# Build the generation-specific import resolver from the checked module
# inventory. Each digest is checked against the actual staged source below.
export R308_STDLIB_TABLE="$work/stdlib308.inc"
perl tools/development/stdlib308_table.pl compiler/resolver165/stdlib314.sha256 > "$R308_STDLIB_TABLE"
perl -pe 's@^\.include "compiler/resolver165/stdlib169\.inc"$@.include "$ENV{R308_STDLIB_TABLE}"@' compiler/resolver165/resolve.S > "$work/resolver.S"
grep -qF ".include \"$work/stdlib308.inc\"" "$work/resolver.S"
as --64 -I "$ROOT" -o "$work/resolver.o" "$work/resolver.S"
ld -s --build-id=none -z noexecstack -e _start -o "$work/kru-stdlib-resolver" "$work/resolver.o"
export R308_RESOLVER_PIN="$work/resolver-pin"
sha256sum "$work/kru-stdlib-resolver" | perl -ne 'print pack("H*",(split)[0])' > "$R308_RESOLVER_PIN"
# Build both source routes with the same frontend and capacity policy.
python3 tools/development/build_fused.py --speed-release "$work"
as --64 --defsym KRU_R309_CAPACITY=1 --defsym KRU_R310_ACCUMULATOR=1 -I "$ROOT" -o "$work/source.o" compiler/frontend/source37.S
ld -s --build-id=none -z noexecstack -o "$work/kru-source" "$work/source.o"
as --64 --defsym KRU_R312_SPARSE=1 --defsym KRU_R309_CAPACITY=1 -I "$ROOT" -o "$work/ssa.o" compiler/ssa/ssa37.S
ld -s --build-id=none -z noexecstack -o "$work/kru-ssa" "$work/ssa.o"
as --64 --defsym KRU_R313_SPEED=1 --defsym KRU_R312_SPARSE=1 --defsym KRU_R311_LAYOUT=1 --defsym KRU_R310_ACCUMULATOR=1 -I "$ROOT" -o "$work/machine.o" compiler/machine/machine37.S
ld -s --build-id=none -z noexecstack -o "$work/kru-machine" "$work/machine.o"
as --64 --defsym KRU_R311_LAYOUT=1 -I "$ROOT" -o "$work/link311.o" compiler/link/elf-link37.S
ld -s --build-id=none -z noexecstack -o "$work/kru-link" "$work/link311.o"
for name in source fused ssa machine link; do
  sha256sum "$work/kru-$name" | perl -ne 'print pack("H*",(split)[0])' > "$work/$name.pin"
  printf 'r309_%s_pin: .incbin "%s/%s.pin"\n' "$name" "$work" "$name"
done > "$work/r309-stage-pins.inc"
# Candidate CLI is assembled with a PRIVATE pin overlay.
export R308_PIN_PATH="$work/new-pin"
export R308_COMMANDS_PATH="$work/commands165.S"
perl -pe 's@Kru R308 native compiler \(bounded integer loop evaluation and mature full-language paths\)@Kru R314 native compiler (fixed-size scalar arrays)@; s@^n179_pin: \.incbin "compiler/machine/wide180\.sha256"$@n179_pin: .incbin "$ENV{R308_PIN_PATH}"@; s@^r308_resolver_pin: \.incbin "compiler/resolver165/r308-resolver\.sha256"$@r308_resolver_pin: .incbin "$ENV{R308_RESOLVER_PIN}"@' \
    compiler/native_driver/commands165.S > "$work/commands165.S"
perl -pe 's@^\.include "compiler/native_driver/commands165\.S"$@.include "$ENV{R308_COMMANDS_PATH}"@; s@\QKru R284 native compiler (opt-in typed SSA Machine ALU/PHI blocks)\E@Kru R314 native compiler (fixed-size scalar arrays)@' \
    compiler/native_driver/driver75.S > "$work/driver283.S"
grep -qF "n179_pin: .incbin \"$work/new-pin\"" "$work/commands165.S"
grep -qF ".include \"$work/commands165.S\"" "$work/driver283.S"
as --64 --defsym KRU_R314_BOOT=1 --defsym KRU_R313_SPEED=1 --defsym KRU_R311_LAYOUT=1 --defsym KRU_R310_ACCUMULATOR=1 --defsym KRU_R308_STDLIB=1 --defsym KRU_R309_CAPACITY=1 -I "$work" -I "$ROOT" -o "$work/driver.o" "$work/driver283.S"
ld -z noexecstack -nostdlib -o "$work/kru" "$work/driver.o"
strip -s "$work/kru"
cat > "$work/pair.kru" <<'KRU'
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
[ "$status" -eq 19 ] || { echo 'R282 backend scalar smoke failed' >&2;exit 1; }
"$work/kru" wide-native "$work/pair.kru" "$work/direct.elf"
"$work/kru" ssa-pair-native "$work/pair.kru" "$work/ssa.elf"
cmp -s "$work/direct.elf" "$work/ssa.elf" || exit 1
set +e
"$work/ssa.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 17 ] || { echo 'R282 native SSA pair smoke failed' >&2;exit 1; }
cat > "$work/branch.kru" <<'KRU'
struct P{x:i32,y:i32}
fn f(n:i32)->P{var x:i32=5;if n<0{x=7;}else{x=17;}ret P{x:x,y:x+2};}
fn main()->i32{let p:=f(-1);ret p.x+p.y;}
KRU
"$work/kru" wide-native "$work/branch.kru" "$work/branch.direct.elf"
"$work/kru" ssa-pair-native "$work/branch.kru" "$work/branch.ssa.elf"
cmp -s "$work/branch.direct.elf" "$work/branch.ssa.elf" || exit 1
set +e
"$work/branch.ssa.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 16 ] || { echo 'R282 native acyclic CFG/PHI smoke failed' >&2;exit 1; }
cat > "$work/loop.kru" <<'KRU'
struct P{x:i32,y:i32}
fn f(n:i32)->P{var a:i32=0;for i in 0..n{a=a+i;}ret P{x:a,y:3};}
fn main()->i32{let p:=f(4);ret p.x+p.y;}
KRU
"$work/kru" wide-native "$work/loop.kru" "$work/loop.direct.elf"
"$work/kru" ssa-pair-native "$work/loop.kru" "$work/loop.elf"
cmp -s "$work/loop.direct.elf" "$work/loop.elf" || { echo 'R282 loop SSA output mismatch' >&2;exit 1; }
set +e
"$work/loop.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 9 ] || { echo 'R282 loop smoke failed' >&2;exit 1; }
# R282 additional release gate: the opt-in optimizer must preserve output
# and actually remove at least one dead pure scalar definition.
cat > "$work/dead.kru" <<'KRU'
struct P{x:i32,y:i32}
fn f(n:i32)->P{var x:i32=1;for i in 0..n{var unused:i32=(i+3)*(i+9);x=x+i;}ret P{x:x,y:4};}
fn main()->i32{let p:=f(4);ret p.x+p.y;}
KRU
"$work/kru" ssa-pair-native "$work/dead.kru" "$work/dead.base.elf"
"$work/kru" ssa-dce-native "$work/dead.kru" "$work/dead.dce.elf"
[ "$(wc -c < "$work/dead.dce.elf")" -lt "$(wc -c < "$work/dead.base.elf")" ] || { echo 'R282 SSA DCE did not reduce dead-code ELF' >&2; exit 1; }
set +e
"$work/dead.dce.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 11 ] || { echo 'R282 SSA DCE changed program result' >&2; exit 1; }
# R282-specific gate: reads before a pure overwritten/dead definition may
# not permanently pin that later definition in a strictly forward CFG.
# R277 cannot elide the final assignment in this fixture, whereas the new
# backwards suffix guard can. This is independently checked at run time.
cat > "$work/forward.kru" <<'KRU'
struct P{x:i32,y:i32}
fn f(n:i32)->P{var x:i32=n+1;var y:i32=x+1;x=x+3;ret P{x:y,y:7};}
fn main()->i32{let p:=f(3);ret p.x+p.y;}
KRU
"$work/kru" ssa-pair-native "$work/forward.kru" "$work/forward.base.elf"
"$work/kru" ssa-dce-native "$work/forward.kru" "$work/forward.dce.elf"
[ "$(wc -c < "$work/forward.dce.elf")" -lt "$(wc -c < "$work/forward.base.elf")" ] || {
  echo 'R282 forward-only read-after-def DCE smoke failed' >&2;exit 1;
}
set +e
"$work/forward.dce.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 12 ] || { echo 'R282 forward-only DCE changed program result' >&2;exit 1; }
# Native, source-proven SSA predecessor-edge export must be published only
# after a correct ELF and must feed the native PHI copy scheduler.
cat > "$work/critical.kru" <<'KRU'
struct P{x:i32,y:i32}
fn f(n:i32)->P{var a:i32=2;if(n>0){a=9;}ret P{x:a,y:a+1};}
fn main()->i32{let p:=f(1);ret p.x+p.y;}
KRU
"$work/kru" wide-native "$work/critical.kru" "$work/critical.direct.elf"
"$work/kru" ssa-edge-native "$work/critical.kru" "$work/critical.edge.elf" > "$work/critical.ksed"
cmp "$work/critical.direct.elf" "$work/critical.edge.elf"
[ "$(wc -c < "$work/critical.ksed")" -gt 16 ] || exit 1
"$work/kru-phi-edge-lower" 0 < "$work/critical.ksed" > "$work/critical.kpmv"
printf 'KPMV279!' > "$work/expected-magic"
head -c 8 "$work/critical.kpmv" | cmp - "$work/expected-magic"
"$work/kru-phi-machine" 0 < "$work/critical.ksed" > "$work/critical.kmcf"
printf 'KMCF282!' > "$work/expected-machine-magic"
head -c 8 "$work/critical.kmcf" | cmp - "$work/expected-machine-magic"
"$work/kru-phi-machine" 1 < "$work/critical.ksed" > "$work/critical.false.kmcf"
perl tools/development/r283_cfg_fixture.pl "$work/critical.ksed" \
  "$work/critical.kmcf" "$work/critical.false.kmcf" "$work/cfg-smoke"
for case in 0 1; do
  "$work/kru-phi-cfg-link" < "$work/cfg-smoke.$case.kcfg" > "$work/cfg-smoke.$case.elf"
  chmod +x "$work/cfg-smoke.$case.elf"
  "$work/cfg-smoke.$case.elf" > "$work/cfg-smoke.$case.actual"
  cmp "$work/cfg-smoke.$case.expected" "$work/cfg-smoke.$case.actual" || {
    echo 'R284 CFG branch/PHI machine-link stop-ship failure' >&2;exit 1;
  }
done
# Stop-ship integrated codegen smoke: use actual source-derived PHI edges
# but define both incoming values through R284 native arithmetic before
# transferring them. Assert observable full-width outputs on both paths.
perl tools/development/r284_ssa_fixture.pl \
  "$work/critical.ksed" "$work/cfg-smoke" "$work/ssa-smoke"
for case in 0 1; do
  "$work/kru-ssa-machine" < "$work/ssa-smoke.$case.kcfg" > "$work/ssa-smoke.$case.elf"
  chmod +x "$work/ssa-smoke.$case.elf"
  "$work/ssa-smoke.$case.elf" > "$work/ssa-smoke.$case.actual"
  cmp "$work/cfg-smoke.$case.expected" "$work/ssa-smoke.$case.actual" || {
    echo 'R284 SSA arithmetic/PHI execution gate failed' >&2;exit 1;
  }
done
[ "$(wc -c < "$work/critical.kmcf")" -gt 80 ] || {
  echo 'R282 Machine-CFG emitted no code' >&2; exit 1;
}
set +e
"$work/critical.edge.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 19 ] || exit 1
# Invalid selected-edge index is rejected with no output.
set +e
"$work/kru-phi-edge-lower" 4095 < "$work/critical.ksed" > "$work/bad-edge.out"
status=$?
set -e
[ "$status" -eq 64 ] && [ ! -s "$work/bad-edge.out" ] || exit 1
# R282 stop-ship gate: primary floating-point value returned in RAX must
# retain all 64 bits through CALL's destination store (and through a PHI).
cat > "$work/fp-primary.kru" <<'KRU'
struct FP{x:f64,y:i32}
fn make(n:i32)->FP{var x:f64=float64(4);if n>0{x=float64(8);}ret FP{x:x,y:7};}
fn main()->i32{let p:=make(2);ret p.y+(p.x==float64(8));}
KRU
"$work/kru" wide-native "$work/fp-primary.kru" "$work/fp-primary.ref.elf"
"$work/kru" ssa-edge-native "$work/fp-primary.kru" "$work/fp-primary.ssa.elf" > "$work/fp-primary.ksed"
cmp "$work/fp-primary.ref.elf" "$work/fp-primary.ssa.elf"
set +e
"$work/fp-primary.ssa.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 8 ] || { echo 'R282 loss of primary f64 call result' >&2; exit 1; }
cat > "$work/u64-primary.kru" <<'KRU'
struct Wide{x:u64,y:i32}
fn make()->Wide{ret Wide{x:18446744073709551615,y:7};}
fn main()->i32{let p:=make();ret p.y+(p.x>0);}
KRU
"$work/kru" wide-native "$work/u64-primary.kru" "$work/u64-primary.elf"
set +e
"$work/u64-primary.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 8 ] || { echo 'R282 loss of primary u64 call result' >&2; exit 1; }
"$work/kru" --version | grep -q 'R314'  

# A release generation is an immutable executable pair with a shared view of
# the read-only source/library tree. Use .kru-current/kru to read a complete
# generation. Never overwrite a generation in-place or delete the predecessor.
mkdir -p "$ROOT/.kru-releases"
id="r314-$(sha256sum "$work/kru-wide180" |cut -c1-12)-$(sha256sum "$work/kru" |cut -c1-12)-$(sha256sum "$work/kru-phi-copies" |cut -c1-12)-$(sha256sum "$work/kru-phi-edge-lower" |cut -c1-12)-$(sha256sum "$work/kru-phi-machine" |cut -c1-12)-$(sha256sum "$work/kru-phi-cfg-link" |cut -c1-12)-$(sha256sum "$work/kru-ssa-machine" |cut -c1-12)"
final="$ROOT/.kru-releases/$id"
stage=$(mktemp -d "$ROOT/.kru-releases/.r314-stage.XXXXXXXX")
for name in kru-source kru-fused kru-ssa kru-machine kru-link; do install -m 755 "$work/$name" "$stage/$name"; done
install -m 755 "$work/kru-stdlib-resolver" "$stage/kru-stdlib-resolver"
mkdir "$stage/stdlib"
while read -r digest module;do
  mkdir -p "$stage/stdlib/${module%/*}"
  install -m 644 "$ROOT/stdlib/$module" "$stage/stdlib/$module"
done < compiler/resolver165/stdlib314.sha256
(cd "$stage/stdlib" && sha256sum -c "$ROOT/compiler/resolver165/stdlib314.sha256") >/dev/null
install -m 755 "$work/kru" "$stage/kru"
install -m 755 "$work/kru-wide180" "$stage/kru-wide180"
install -m 755 "$work/kru-phi-copies" "$stage/kru-phi-copies"
install -m 755 "$work/kru-phi-edge-lower" "$stage/kru-phi-edge-lower"
install -m 755 "$work/kru-phi-machine" "$stage/kru-phi-machine"
install -m 755 "$work/kru-phi-cfg-link" "$stage/kru-phi-cfg-link"
install -m 755 "$work/kru-ssa-machine" "$stage/kru-ssa-machine"
cp "$work/new-pin" "$stage/backend.sha256"
(
  cd "$stage"
  sha256sum kru kru-wide180 kru-phi-copies kru-phi-edge-lower kru-phi-machine kru-phi-cfg-link kru-ssa-machine kru-stdlib-resolver kru-source kru-fused kru-ssa kru-machine kru-link > RELEASE.SHA256SUMS
  printf 'functions=%s\ninput_mib=%s\noutput_mib=%s\nstring_bytes=%s\nlocals=%s\nssa_budget_kib=%s\nssa_nodes=%s\nssa_edges=%s\n' \
    "$functions" "$input" "$output" "$strings" "$locals" "$ssa_kib" "$ssa_nodes" "$ssa_edges" > resource-budget.txt
)
# The native seed verifier requires a physical cache and reconstructs this
# exact generation's driver. Never edit the retained root's seed descriptors.
mkdir "$stage/build"
python3 tools/development/driver_seed314.py "$stage/kru" "$stage/bootstrap-input"
for source in "$ROOT"/*;do
  base=${source##*/}
  case "$base" in kru|kru-wide180|stdlib|build|bootstrap-input) continue;; esac
  ln -s "../../$base" "$stage/$base"
done
"$stage/kru" native-bootstrap
# Recheck in the final directory shape: /proc/self/exe resolves to this
# immutable generation so the CLI selects ITS OWN pinned backend, not root.
"$stage/kru-phi-copies" < tests/r279/fixtures/swap.in > "$work/stage-swap.out"
cmp tests/r279/fixtures/swap.out "$work/stage-swap.out"
"$stage/kru" ssa-edge-native "$work/critical.kru" "$work/critical.stage.elf" > "$work/critical.stage.ksed"
cmp "$work/critical.ksed" "$work/critical.stage.ksed"
"$stage/kru-phi-edge-lower" 0 < "$work/critical.stage.ksed" > "$work/critical.stage.kpmv"
cmp "$work/critical.kpmv" "$work/critical.stage.kpmv"
"$stage/kru-phi-machine" 0 < "$work/critical.stage.ksed" > "$work/critical.stage.kmcf"
cmp "$work/critical.kmcf" "$work/critical.stage.kmcf"
"$stage/kru-phi-cfg-link" < "$work/cfg-smoke.1.kcfg" > "$work/cfg-smoke.stage.elf"
cmp "$work/cfg-smoke.1.elf" "$work/cfg-smoke.stage.elf"
"$stage/kru-ssa-machine" < "$work/ssa-smoke.1.kcfg" > "$work/ssa-smoke.stage.elf"
cmp "$work/ssa-smoke.1.elf" "$work/ssa-smoke.stage.elf"
# Check all R313 library families using the staged, pinned resolver.
"$stage/kru" build tests/r312/library_smoke.kru "$work/r313-library.elf"
status=0
"$work/r313-library.elf" || status=$?
[ "$status" -eq 19 ]
# Strict division must execute in both physical allocation modes before activation.
for policy in registers stack; do
  if [ "$policy" = stack ]; then set -- --stack-only; else set --; fi
  "$stage/kru" cfg-native tests/r313/u64_div.kru "$work/div-$policy" "$@"
  status=0
  "$work/div-$policy" || status=$?
  [ "$status" -eq 19 ]
done
# Publish only after fast fused/standalone entry lowering and CRC composition agree.
"$stage/kru" build --speed tests/r313/combine.kru "$work/combine.elf"
KRU_FUSED=0 "$stage/kru" build --speed tests/r313/combine.kru "$work/combine.stage"
cmp "$work/combine.elf" "$work/combine.stage"
status=0
"$work/combine.elf" || status=$?
[ "$status" -eq 19 ]
# Require new compiler and module paths to work before switching generations.
"$stage/kru" cfg-native tests/r314/arrays.kru "$work/array.elf"
"$stage/kru" build --speed tests/r314/adler.kru "$work/adler.elf"
for probe in array adler; do
  status=0
  "$work/$probe.elf" || status=$?
  [ "$status" -eq 19 ]
done
# Exercise both compact emitters and the versioned linker before activation.
"$stage/kru" build --compact tests/r310/integer_mix.kru "$work/compact.elf"
KRU_FUSED=0 "$stage/kru" build --compact tests/r310/integer_mix.kru "$work/compact.separate"
"$stage/kru" object tests/r310/integer_mix.kru "$work/compact.o"
"$stage/kru" link --compact "$work/compact.linked" "$work/compact.o"
cmp "$work/compact.elf" "$work/compact.separate"
cmp "$work/compact.elf" "$work/compact.linked"
[ "$(wc -c < "$work/compact.elf")" -eq 1191 ]
status=0
"$work/compact.elf" x || status=$?
[ "$status" -eq 19 ]
# The Machine optimizer must work in the fused and standalone public paths.
"$stage/kru" build tests/r310/integer_mix.kru "$work/accumulator.elf"
KRU_FUSED=0 "$stage/kru" build tests/r310/integer_mix.kru "$work/standalone.elf"
cmp "$work/accumulator.elf" "$work/standalone.elf"
status=0
"$work/accumulator.elf" || status=$?
[ "$status" -eq 19 ] || exit 1
# Exercise a public import rejected for capacity by R308.
"$stage/kru" build tests/r309/original.kru "$work/capacity.elf"
status=0
"$work/capacity.elf" || status=$?
[ "$status" -eq 19 ] || exit 1
# Test public imports through the actual pinned stage and generation layout.
"$stage/kru" build tests/r308/imports.kru "$work/imports.elf"
"$work/imports.elf"
# R308 stop-ship: the first-party unified CLI must select the pinned IR32
# compiler for source pair-return loops, without changing standard `build`.
"$stage/kru" unified-build "$work/pair.kru" "$work/r308.unified.elf" 2>"$work/r308.route.log"
"$stage/kru" wide-native "$work/pair.kru" "$work/r308.direct.elf"
cmp "$work/r308.unified.elf" "$work/r308.direct.elf"
grep -q 'verified wide-native IR32 source route selected' "$work/r308.route.log"
# Invalid source must not publish, and output cannot be overwritten.
if "$stage/kru" unified-build "$work/pair.kru" "$work/r308.unified.elf" >/dev/null 2>&1; then
  echo 'R308 no-overwrite output gate failed' >&2;exit 1
fi
# R308 stop-ship: this generation must accept and execute a new loop summary.
"$stage/kru" emit-cfg-loops tests/r298/stride_smoke.kru "$work/r308-loops.klop"
printf 'KLOP297!' > "$work/r308-loop-magic"
head -c 8 "$work/r308-loops.klop" | cmp - "$work/r308-loop-magic"
[ "$(wc -c < "$work/r308-loops.klop")" -eq 96 ] || exit 1
[ ! -x "$work/r308-loops.klop" ] || exit 1
"$stage/kru" cfg-native tests/r298/stride_smoke.kru "$work/r308-summary.elf"
set +e
"$work/r308-summary.elf" </dev/null > "$work/r308-summary.out"
status=$?
set -e
[ "$status" -eq 19 ] && [ ! -s "$work/r308-summary.out" ] || exit 1
# R308: an old backend must not pass the new bit-matrix stop-ship gate.
"$stage/kru" emit-cfg-loops tests/r299/gf_smoke.kru "$work/r308-matrix.klop"
[ "$(wc -c < "$work/r308-matrix.klop")" -eq 608 ] || exit 1
"$stage/kru" cfg-native tests/r299/gf_smoke.kru "$work/r308-matrix.elf"
set +e
"$work/r308-matrix.elf" </dev/null > "$work/r308-matrix.out"
status=$?
set -e
[ "$status" -eq 19 ] && [ ! -s "$work/r308-matrix.out" ] || exit 1
# R308 stop-ship: a nonlinear loop must have a conditional backedge.
"$stage/kru" cfg-native tests/r301/layout_smoke.kru "$work/r308-layout.elf"
perl -0777 -e '$b=<>; exit(($b =~ /\x0f\x8c(.{4})/s && unpack("l<",$1)<0) ? 0 : 1);' "$work/r308-layout.elf"
set +e
"$work/r308-layout.elf" </dev/null > "$work/r308-layout.out"
status=$?
set -e
[ "$status" -eq 19 ] && [ ! -s "$work/r308-layout.out" ] || exit 1
# R308 stop-ship: a runtime-selected wide multiply must use SHL/ADD.
"$stage/kru" cfg-native tests/r302/multiply_smoke.kru "$work/r308-multiply.elf"
perl -0777 -e '$b=<>; exit(($b =~ /[\x48\x49]\xc1[\xe0-\xe7]\x3f[\x48\x49]\x01[\xc8-\xcf]/s) ? 0 : 1);' "$work/r308-multiply.elf"
set +e
"$work/r308-multiply.elf" </dev/null > "$work/r308-multiply.out"
status=$?
set -e
[ "$status" -eq 19 ] && [ ! -s "$work/r308-multiply.out" ] || exit 1
# R308 stop-ship: direct SSA CFG codegen must execute a nested source loop.
"$stage/kru" cfg-native tests/r294/cfg_loop.kru "$work/r308-cfg.elf"
"$stage/kru" emit-cfg-ssa tests/r294/cfg_loop.kru "$work/r308-cfg.kssa"
"$stage/kru" emit-cfg-alloc tests/r294/cfg_loop.kru "$work/r308-cfg.kreg"
printf 'KREG295!' > "$work/r308-reg-magic"
head -c 8 "$work/r308-cfg.kreg" | cmp - "$work/r308-reg-magic"
[ ! -x "$work/r308-cfg.kreg" ] || exit 1
# R308 allocation packets must advertise phased read/write lifetimes.
[ "$(od -An -tu4 -j8 -N4 "$work/r308-cfg.kreg" | tr -d ' ')" = 3 ] || exit 1
"$stage/kru" cfg-native tests/r294/cfg_loop.kru "$work/r308-cfg-stack.elf" --stack-only
set +e
"$work/r308-cfg-stack.elf" </dev/null > "$work/r308-cfg-stack.out"
status=$?
set -e
[ "$status" -eq 10 ] && [ ! -s "$work/r308-cfg-stack.out" ] || exit 1

printf 'KSSA294!' > "$work/r308-ssa-magic"
head -c 8 "$work/r308-cfg.kssa" | cmp - "$work/r308-ssa-magic"
[ ! -x "$work/r308-cfg.kssa" ] || exit 1
set +e
"$work/r308-cfg.elf" </dev/null > "$work/r308-cfg.out"
status=$?
set -e
[ "$status" -eq 10 ] && [ ! -s "$work/r308-cfg.out" ] || {
  echo 'R308 direct CFG/SSA native execution gate failed' >&2;exit 1;
}
# Verify the staged compiler emitted the expected register-to-return leaf.
"$stage/kru" cfg-native tests/r306/affine_leaf.kru "$work/leaf.elf"
perl -0777 -ne 'die "unexpected affine return" unless substr($_,-12) eq pack("H*","69c703dc921505114e6037c3")' "$work/leaf.elf"
status=0
printf A | "$work/leaf.elf" || status=$?
[ "$status" -eq 212 ]
# Check that the staged compiler handles a full-width recursive input.
"$stage/kru" cfg-native tests/r307/recurrence.kru "$work/recurrence.elf"
status=0
timeout 3 "$work/recurrence.elf" || status=$?
[ "$status" -eq 19 ] || { echo 'R308 wide recurrence smoke failed' >&2; exit 1; }
# Confirm the installed backend emitted a word table and executed it correctly.
"$stage/kru" cfg-native tests/r308/loop.kru "$work/lookup.elf"
perl -0777 -ne 'die "missing guarded table" unless /\x83\xff\x1f\x0f\x87.{4}\x89\xf8\x48\x8d\x0d.{4}\x8b\x04\x81\xc3/s' "$work/lookup.elf"
status=0
"$work/lookup.elf" || status=$?
[ "$status" -eq 19 ] || exit 1
"$stage/kru" cfg-native tests/r308/masked.kru "$work/masked.elf"
perl -0777 -ne 'die "missing complete-domain table" unless /\x83\xe7\x0f\x89\xf8\x48\x8d\x0d/s' "$work/masked.elf"
status=0
"$work/masked.elf" || status=$?
[ "$status" -eq 19 ] || exit 1
# A 258-register graph must survive a real edge and return the high slot.
perl -e 'print "KRMIR242",pack("V6",1,3,0,3,0,0),
    pack("V5",1,257,0,0,19),pack("V5",7,0,0,0,2),pack("V5",6,257,0,0,0),
    "KRMTYP42",pack("V2",1,3),chr(1),chr(0)x16,pack("V",258),chr(1)x258,chr(0)' > "$work/packed.ir"
"$stage/kru" cfg-native "$work/packed.ir" "$work/packed.elf"
status=0
"$work/packed.elf" || status=$?
[ "$status" -eq 19 ]
# Require a verified cyclic call to disappear in the first function.
"$stage/kru" emit-cfg-ssa tests/r304/inline_smoke.kru "$work/inline.ssa"
perl -0777 -ne '
  die "bad module" unless substr($_,0,8) eq "KSMD303!";
  $p=unpack("V",substr($_,28,4));
  die "bad graph" unless substr($_,$p,8) eq "KSSA294!";
  ($n,$v,$b)=unpack("V3",substr($_,$p+12,12));
  die "bad graph sizes" unless $n>0 && $b>1;
  for ($i=0;$i<$n;$i++) {
    die "cyclic call still present" if unpack("V",substr($_,$p+40+20*($b+$i),4))==242;
  }' "$work/inline.ssa"
"$stage/kru" cfg-native tests/r304/inline_smoke.kru "$work/inline.elf"
status=0
"$work/inline.elf" || status=$?
[ "$status" -eq 19 ]
# Require recursive execution through the direct SSA emitter before activation.
"$stage/kru" cfg-native tests/r303/recursive.kru "$work/r308-recursive.elf"
set +e
"$work/r308-recursive.elf"
status=$?
set -e
[ "$status" -eq 55 ] || exit 1
"$stage/kru" ssa-pair-native "$work/pair.kru" "$work/release.elf"
"$stage/kru" ssa-pair-native "$work/loop.kru" "$work/loop.release.elf"
"$stage/kru" ssa-dce-native "$work/dead.kru" "$work/dead.stage.elf"
cmp -s "$work/dead.dce.elf" "$work/dead.stage.elf" || { echo "R282 staged optimizer differed" >&2; exit 1; }
cmp -s "$work/loop.direct.elf" "$work/loop.release.elf" || { echo 'R282 staged loop SSA mismatch' >&2;exit 1; }
set +e
"$work/release.elf" </dev/null >/dev/null 2>&1
status=$?
set -e
[ "$status" -eq 17 ] || { echo 'R282 generation relative-path smoke failed' >&2; exit 1; }
if [ ! -e "$final" ]; then
  chmod 755 "$stage"
  mv -T -- "$stage" "$final"
  stage=
else
  for name in kru-source kru-fused kru-ssa kru-machine kru-link; do cmp "$final/$name" "$work/$name" || exit 1; done
  cmp "$final/kru-stdlib-resolver" "$work/kru-stdlib-resolver" || exit 1
  [ ! -L "$final/stdlib" ] || exit 1
  diff -qr --no-dereference "$stage/bootstrap-input" "$final/bootstrap-input" >/dev/null || exit 1
  "$final/kru" native-bootstrap
  diff -qr --no-dereference "$stage/stdlib" "$final/stdlib" >/dev/null || exit 1
  cmp "$final/kru" "$work/kru" || exit 1
  cmp "$final/kru-wide180" "$work/kru-wide180" || exit 1
  cmp "$final/kru-phi-copies" "$work/kru-phi-copies" || exit 1
  cmp "$final/kru-phi-edge-lower" "$work/kru-phi-edge-lower" || exit 1
  cmp "$final/kru-phi-machine" "$work/kru-phi-machine" || exit 1
  cmp "$final/kru-phi-cfg-link" "$work/kru-phi-cfg-link" || exit 1
  cmp "$final/kru-ssa-machine" "$work/kru-ssa-machine" || exit 1
fi
if [ "${KRU_R284_FAIL_BEFORE_POINTER:-0}" = 1 ];then
  echo 'R282 injected pre-pointer failure (installed generation unchanged)' >&2
  exit 77
fi
next="$ROOT/.kru-next.$$"
rm -f "$next"
ln -s ".kru-releases/$id" "$next"
# Same-filesystem rename atomically selects BOTH executables for new readers.
mv -Tf -- "$next" "$ROOT/.kru-current"
if [ "${KRU_R284_FAIL_AFTER_POINTER:-0}" = 1 ];then
  echo 'R282 injected post-pointer exit (new generation is complete)' >&2
  exit 78
fi
if [ "$migrate" -eq 1 ];then
  # One-time migration requires no external concurrent readers. The first
  # conversion of two historical root filenames is NOT atomic. Subsequent
  # rebuilds need only the single pointer rename above.
  if [ ! -L "$ROOT/kru" ];then
    [ -f "$ROOT/kru" ] && [ -f "$ROOT/kru-wide180" ] || exit 75
    [ ! -e "$ROOT/.kru-before-r283" ] || exit 75
    mkdir "$ROOT/.kru-before-r283"
    mv "$ROOT/kru" "$ROOT/.kru-before-r283/kru"
    ln -s '.kru-current/kru' "$ROOT/kru"
    mv "$ROOT/kru-wide180" "$ROOT/.kru-before-r283/kru-wide180"
    ln -s '.kru-current/kru-wide180' "$ROOT/kru-wide180"
  fi
fi
(cd "$final" && sha256sum -c RELEASE.SHA256SUMS) >/dev/null
printf 'R314 versioned generation: %s; thirteen native images verified; pointer switched atomically.\n' "$id"
if [ ! -L "$ROOT/kru" ]; then
  echo 'Root launchers remain unchanged; use ./.kru-current/kru or explicitly migrate offline with --migrate-root.'
fi
