#!/usr/bin/env bash
# Integration path intentionally invokes no development compiler/oracle.
set -euo pipefail
cd "$(dirname "$0")/../.."
n=${1:-12}
[[ $n =~ ^[0-9]+$ && $n -ge 1 && $n -le 200 ]] || exit 2
scratch=$(mktemp -d build/.unified37-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
status(){ local rc;set +e;"$@" >/dev/null 2>&1;rc=$?;set -e;printf '%d' "$rc"; }
fail(){ echo "Unified R37 FAIL: $*" >&2;exit 1; }
cat > "$scratch/all.kru" <<'KRU'
fn fib(n: i32) -> i32 {
  if n < 2 { ret n; }
  ret fib(n-1) + fib(n-2);
}
fn add(a: i32, b: i32) -> i32 { ret a+b; }
pub fn main() -> i32 {
  var i: i32 := 0;
  var sum: i32 := 0;
  while i < 5 {
    if i < 3 { sum = sum+add(i, 1); } else { sum = sum+2; }
    i = i+1;
  }
  ret fib(8)+sum;
}
KRU
./kru source-hir "$scratch/all.kru" "$scratch/all.khir"
[[ $(head -c8 "$scratch/all.khir") == KRHIR037 ]] || fail HIR-magic
./kru hir-ssa "$scratch/all.khir" "$scratch/all.kssa"
[[ $(head -c8 "$scratch/all.kssa") == KRSSA058 ]] || fail SSA-magic
./kru ssa-machine "$scratch/all.kssa" "$scratch/all.kmach"
[[ $(head -c8 "$scratch/all.kmach") == KRMACH31 ]] || fail Machine-magic
./kru source-ssa "$scratch/all.kru" "$scratch/direct.kssa"
cmp "$scratch/all.kssa" "$scratch/direct.kssa"
./kru source-machine "$scratch/all.kru" "$scratch/direct.kmach"
cmp "$scratch/all.kmach" "$scratch/direct.kmach"
./kru machine-build "$scratch/all.kmach" "$scratch/direct.elf"
[[ $(status "$scratch/direct.elf") == 31 ]] || fail 'functions + loop PHIs + recursion'
./kru unified-build "$scratch/all.kru" "$scratch/linked.elf"
[[ $(status "$scratch/linked.elf") == 31 ]] || fail native-linked
./kru unified-object "$scratch/all.kru" "$scratch/all.o"
./kru link37 "$scratch/serial.elf" "$scratch/all.o"
cmp "$scratch/linked.elf" "$scratch/serial.elf"
./kru unified-check "$scratch/all.kru"
./kru build "$scratch/all.kru" "$scratch/default.elf"
cmp "$scratch/default.elf" "$scratch/linked.elf"
./kru check "$scratch/all.kru"
[[ $(status ./kru run "$scratch/all.kru") == 31 ]] || fail 'default run exit status'

# Loop-carried swap requires parallel PHI copies, not serial overwrites.
cat > "$scratch/swap.kru" <<'KRU'
pub fn main() -> i32 {
  var a: i32 := 1; var b: i32 := 2; var i: i32 := 0;
  while i < 5 { var tmp: i32 := a; a = b; b = tmp; i = i+1; }
  ret a*10+b;
}
KRU
./kru unified-build "$scratch/swap.kru" "$scratch/swap.elf"
[[ $(status "$scratch/swap.elf") == 21 ]] || fail 'parallel PHI swap'
# Lexical restoration after nested branch and same-scope shadowing.
cat > "$scratch/scope.kru" <<'KRU'
pub fn main() -> i32 {
  var x: i32 := 7;
  { let x := x+3; if x == 10 { let x := 90; } }
  var x := x+1;
  ret x;
}
KRU
./kru unified-build "$scratch/scope.kru" "$scratch/scope.elf"
[[ $(status "$scratch/scope.elf") == 8 ]] || fail scopes
checks=0
for ((t=1;t<=n;t++));do
  limit=$((1+t%14)); initial=$((t%23-11)); plus=$((t%5+1))
  cat > "$scratch/loop.kru" <<KRU
pub fn main() -> i32 {
  var i: i32 := 0; var sum: i32 := $initial;
  while i < $limit {
    if i < 3 { sum = sum+$plus; } else { sum = sum+1; }
    i = i+1;
  }
  if sum >= 0 { sum = sum+2; } else { sum = sum-2; }
  ret sum;
}
KRU
  ./kru unified-build "$scratch/loop.kru" "$scratch/loop.elf"
  want=$initial
  for ((j=0;j<limit;j++));do if (( j<3 ));then want=$((want+plus));else want=$((want+1));fi;done
  if (( want>=0 ));then want=$((want+2));else want=$((want-2));fi
  want=$((want&255)); got=$(status "$scratch/loop.elf")
  [[ $got == "$want" ]] || fail "loop $t got=$got expected=$want"
  ((checks+=1))
done
# Native source ABI with six register and six stack arguments after SSA renaming.
cat > "$scratch/args.kru" <<'KRU'
fn add12(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32)->i32 {
 ret a+b+c+d+e+f+g+h+i+j+k+l;
}
pub fn main()->i32 { ret add12(1,2,3,4,5,6,7,8,9,10,11,12); }
KRU
./kru unified-build "$scratch/args.kru" "$scratch/args.elf"
[[ $(status "$scratch/args.elf") == 78 ]] || fail '12 argument SSA ABI'
# A failed stage must leave prior destination untouched, for every published IR.
for stage in source-hir source-ssa source-machine unified-build unified-object;do
  cp "$scratch/linked.elf" "$scratch/keep"
  printf 'pub fn main()->i32 { ret missing; }\n' > "$scratch/invalid.kru"
  [[ $(status ./kru "$stage" "$scratch/invalid.kru" "$scratch/keep") != 0 ]] || fail "$stage invalid source accepted"
  cmp "$scratch/linked.elf" "$scratch/keep"
done
cp "$scratch/all.kssa" "$scratch/bad.kssa"
printf X | dd of="$scratch/bad.kssa" bs=1 seek=8 conv=notrunc status=none
cp "$scratch/linked.elf" "$scratch/keep"
[[ $(status ./kru ssa-machine "$scratch/bad.kssa" "$scratch/keep") != 0 ]] || fail 'malformed SSA accepted'
cmp "$scratch/linked.elf" "$scratch/keep"
ln -s "$PWD/$scratch/keep" "$scratch/symlink"
[[ $(status ./kru unified-build "$scratch/all.kru" "$scratch/symlink") != 0 ]] || fail 'symlink accepted'
mkdir "$scratch/directory"
printf SENTINEL > "$scratch/directory/program.khir"
for stage in source-hir source-ssa source-machine unified-build unified-object;do
  [[ $(status ./kru "$stage" "$scratch/all.kru" "$scratch/directory") != 0 ]] || fail "$stage directory output accepted"
  [[ $(cat "$scratch/directory/program.khir") == SENTINEL ]] || fail 'directory child overwritten'
done
[[ $(status ./kru link37 "$scratch/directory" "$scratch/all.o") != 0 ]] || fail 'link directory accepted'
./kru unified-build "$scratch/all.kru" "$scratch/repeat.elf"
cmp "$scratch/linked.elf" "$scratch/repeat.elf"
printf 'Unified R37 PASS: %d independent shell-oracle cases; functions/loop PHIs/recursion; PHI swaps; scopes; 12-arg calls; HIR/SSA/Machine serialization; native object/link; determinism; atomic failures\n' "$checks"
