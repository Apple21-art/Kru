#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d build/.r60.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
status(){ local rc=0;"$@" >/dev/null 2>&1 || rc=$?;printf '%d' "$rc"; }
# Startup supplies argc in RDI, without mirroring it in the scratch RAX.
cat > "$work/forward.kru" <<'KRU'
fn add(x:i32)->i32 {ret x+41}
fn forward(x:i32)->i32 {ret add(x)}
pub fn main(x:i32)->i32 {ret forward(x)}
KRU
./kru build "$work/forward.kru" "$work/forward"
[[ $(status "$work/forward") == 42 ]] || { echo 'FAIL startup argument forwarding: expected 42' >&2;exit 1; }
[[ $(status "$work/forward" a b) == 44 ]] || { echo 'FAIL argc argument forwarding: expected 44' >&2;exit 1; }
cat > "$work/multicall.kru" <<'KRU'
fn add(x:i32)->i32 {ret x+2}
fn twice(x:i32)->i32 {let a:=add(x);ret add(a)+1}
pub fn main(x:i32)->i32 {ret twice(x)}
KRU
./kru build "$work/multicall.kru" "$work/multicall"
[[ $(status "$work/multicall") == 6 ]]
# A nontrivial leaf retains data across loop edges and integer division.
# Low-byte tests must address DIL, rather than the legacy no-REX BH encoding.
cat > "$work/leaf.kru" <<'KRU'
pub fn main(x:i32)->i32 {
 var a:=x;var b:=12345;var i:=0
 while i<101 {
   if (a & 1)==1 {a+=3} else {a=a*5+1}
   b=(b^a)+i
   i+=1
 }
 assert_equal(i,101)
 ret (a^b)&255
}
KRU
./kru typed-machine "$work/leaf.kru" "$work/leaf.kmach"
./kru machine-build "$work/leaf.kmach" "$work/leaf"
for argc in 0 1 2 4;do
 args=();for ((j=0;j<argc;j++));do args+=(x);done
 a=$((argc+1));b=12345
 for ((i=0;i<101;i++));do
  if ((a&1));then a=$(((a+3)&4294967295));else a=$(((a*5+1)&4294967295));fi
  b=$((((b^a)+i)&4294967295))
 done
 [[ $(status "$work/leaf" "${args[@]}") == "$(((a^b)&255))" ]]
done
if command -v objdump >/dev/null;then
 objdump -D -b binary -m i386:x86-64 --start-address=597 "$work/leaf" > "$work/disassembly"
 if grep -Eq 'push[[:space:]]+%(rbx|r12|r13|r14|r15)' "$work/disassembly";then
  echo 'FAIL leaf still saves callee-saved colors' >&2;exit 1
 fi
 cat > "$work/byte.kru" <<'KRU'
pub fn main(x:i32)->i32 {if (x&1)==1{ret 42}ret 17}
KRU
 ./kru typed-machine "$work/byte.kru" "$work/byte.kmach"
 ./kru machine-build "$work/byte.kmach" "$work/byte"
 [[ $(status "$work/byte") == 42 ]]
 [[ $(status "$work/byte" a) == 17 ]]
 objdump -D -b binary -m i386:x86-64 --start-address=597 "$work/byte" > "$work/byte.dis"
 grep -q '%dil' "$work/byte.dis"
 if grep -Eq 'push[[:space:]]+%rbp|leave' "$work/byte.dis";then
  echo 'FAIL spill-free leaf retains an unnecessary frame' >&2;exit 1
 fi
fi
printf 'R60 PASS: independent incoming ABI argument, terminal tail forwarding, repeated calls, leaf loops, byte-register selection and caller-saved code generation\n'
