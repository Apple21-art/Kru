#!/bin/sh
# R213: native revocable ownership for mmap-backed byte buffers.
# Tests syscall memory release, nested zero-copy aliases, failure modes and
# typed Machine IR.  Compiler/ELF production use only native assembly/syscalls.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R213_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail() { echo "R213 ownership FAIL: $*" >&2; exit 1; }
compile_run() {
  desired=$1; shift
  rm -f "$T/program.elf"
  "$BIN" "$T/program.kru" "$T/program.elf" "$@" || fail "compile: $*"
  set +e
  "$T/program.elf" >"$T/actual" 2>"$T/stderr"
  got=$?
  set -e
  [ "$got" -eq "$desired" ] || fail "exit $got != $desired ($*)"
  [ ! -s "$T/stderr" ] || fail "unexpected stderr"
  n=$((n+2))
}
for mode in opt debug baseline both; do
  flags=''
  case "$mode" in debug) flags='--debug';; baseline) flags='--baseline';; both) flags='--debug --baseline';; esac
  # Valid owners + nested view mutation and independent mapping survival.
  cat >"$T/program.kru" <<'KRU'
fn write_inside(a:buffer)->buffer {
 let b:buffer=subbuf(a,2,5);
 let c:buffer=subbuf(b,2,1);
 c[0]=88;
 ret c;
}
fn main()->i32 {
 let a:buffer=buf(17);
 let b:buffer=buf64(17);
 let c:buffer=write_inside(a);
 if c[0]!=88 {ret 7;}
 if a[4]!=88 {ret 8;}
 let copied:i64=copybuf64(b,a,17);
 let r:i32=releasebuf(a);
 if r!=0 {ret 9;}
 if get64(b,4)!=88 {ret 10;}
 let rr:i32=releasebuf(b);
 ret rr;
}
KRU
  compile_run 0 $flags
  # Reject every stale view route, not just ordinary indexed access.
  for expr in \
    'get(v,0)' 'buflen(v)' 'get64(v,0)' 'buflen64(v)' \
    'writebuf(v,0)' 'readbuf(v,0)' \
    'fillbuf(v,1,0)' 'copybuf(v,v,0)' \
    'writebuf64(v,0)' 'readbuf64(v,0)' \
    'fillbuf64(v,1,0)' 'copybuf64(v,v,0)' \
    'subbuf(v,0,0)' 'subbuf64(v,0,0)'; do
    # Keep the stale operation in observable return position when integer;
    # buffer-returning subbuf tests must be used by buflen to retain the op.
    case "$expr" in
      subbuf*) use="let x:buffer=$expr; ret buflen(x);" ;;
      get64*) use="let x:i32=$expr; ret 0;" ;;
      *64*) use="let x:i64=$expr; ret 0;" ;;
      *) use="let x:i32=$expr; ret 0;" ;;
    esac
    printf 'fn main()->i32 {let a:buffer=buf64(9); let v:buffer=subbuf64(a,1,5); let r:i32=releasebuf(a); %s ret 0;}\n' "$use" >"$T/program.kru"
    compile_run 101 $flags
  done
  for code in \
    'let a:buffer=buf(8); let z:i32=releasebuf(a); let again:i32=releasebuf(a);' \
    'let a:buffer=buf(8); let v:buffer=subbuf(a,0,0); let z:i32=releasebuf(v);' \
    'let a:buffer=buf64(8); let v:buffer=subbuf64(a,1,2); let z:i32=releasebuf(v);' \
    'let a:buffer=buf(8); let copy:buffer=a; let z:i32=releasebuf(copy); let x:i32=buflen(a);' ; do
    printf 'fn main()->i32 {%s ret 0;}\n' "$code" >"$T/program.kru"
    compile_run 101 $flags
  done
  # Strong ABA test: mmap may recycle data addresses, never descriptor tokens.
  cat >"$T/program.kru" <<'KRU'
fn tunnel(a:buffer)->buffer {
 let b:buffer=subbuf64(a,1,2);
 ret subbuf64(b,1,1);
}
fn main()->i32 {
 let old:buffer=buf64(8192);
 let stale:buffer=tunnel(old);
 let r:i32=releasebuf(old);
 var i:i32=0;
 while i<512 {
   let b:buffer=buf(8192);
   let c:buffer=subbuf(b,0,1);
   c[0]=i&255;
   if c[0]!=(i&255) {ret 3;}
   let z:i32=releasebuf(b);
   i+=1;
 }
 ret get64(stale,0);
}
KRU
  compile_run 101 $flags
  # A successful zero-length release must succeed without touching data.
  cat >"$T/program.kru" <<'KRU'
fn main()->i32 {let a:buffer=buf64(0); ret releasebuf(a);}
KRU
  compile_run 0 $flags
  # Source type and arity violations never publish an executable.
  for code in 'releasebuf(42)' 'releasebuf()' 'releasebuf(1,2)' 'releasebuf(buf64(8),0)'; do
    printf 'fn main()->i32 {let r:i32=%s; ret r;}\n' "$code" >"$T/program.kru"
    rm -f "$T/program.elf"
    if "$BIN" "$T/program.kru" "$T/program.elf" $flags >"$T/badlog" 2>&1; then fail "invalid source accepted: $code"; fi
    [ ! -e "$T/program.elf" ] || fail 'published rejected executable'
    n=$((n+1))
  done
done
# Verifier gates on actual typed Machine IR, independently of source parser.
for bad in 0 1 2 3 4 5; do
  as --64 --defsym BADCASE="$bad" -o "$T/raw.o" "$ROOT/tests/r213/raw_release_packet.S"
  objcopy --dump-section .rodata="$T/packet.raw" "$T/raw.o"
  rm -f "$T/packet.elf"
  if [ "$bad" -eq 0 ]; then
    "$BIN" "$T/packet.raw" "$T/packet.elf" --baseline || fail 'valid Machine packet'
    set +e; "$T/packet.elf"; rc=$?; set -e
    [ "$rc" -eq 0 ] || fail "valid raw release returned $rc"
    n=$((n+2))
  else
    if "$BIN" "$T/packet.raw" "$T/packet.elf" >/dev/null 2>&1; then fail "accepted invalid Machine packet $bad"; fi
    [ ! -e "$T/packet.elf" ] || fail 'published rejected Machine packet'
    n=$((n+1))
  fi
done
# Native CLI must bind to the newly rebuilt pinned backend.
"$ROOT/kru" build "$ROOT/tests/r213/source_cli.kru" "$T/cli.elf" || fail 'CLI build'
set +e; "$T/cli.elf"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail 'CLI release ABI'
n=$((n+1))
echo "R213 revocable buffers, stale view guards, ABA and raw verifier: $n checks passed"
