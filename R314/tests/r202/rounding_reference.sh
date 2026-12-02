#!/bin/sh
# Cross-ISA floating point differential: Kru SSE2 output vs x87 exact u64 source.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_R202_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
as --64 -o "$T/oracle.o" "$ROOT/tests/r202/x87_unsigned_reference.S"
ld -s --build-id=none -z noexecstack -o "$T/oracle" "$T/oracle.o"
perl -MDigest::SHA=sha256 -e 'binmode STDOUT; for my $i (0..2047) { print substr(sha256("Kru-R202-u64-".$i),0,8) }' > "$T/inputs.bin"
"$T/oracle" < "$T/inputs.bin" > "$T/expected.bin"
# Generate 32 cases per self-checking Kru executable and execute them all.
perl -e '
use strict; use warnings;
my ($inp,$out,$dir)=@ARGV;
open my $a,"<:raw",$inp or die $!;
open my $b,"<:raw",$out or die $!;
my $k=0;my $f;
while (read($a,my $x,8)==8) {
  read($b,my $y,8)==8 or die "short reference";
  if ($k%32==0) {close $f if $f; open $f,">","$dir/".int($k/32).".kru" or die$!;print $f "fn main()->i32 {\n";}
  my $u=unpack("Q<",$x);my $e=unpack("Q<",$y);
  print $f " let u$k:u64=$u; if bits64(float64u64(u$k))!=$e {ret 1;}\n";
  $k++;
  if ($k%32==0) {print $f "ret 81;\n}\n";close $f;undef $f;}
}
print $f "ret 81;\n}\n" if $f;
print "$k\n";
' "$T/inputs.bin" "$T/expected.bin" "$T" > "$T/count"
n=0
for src in "$T"/*.kru; do
  rm -f "$T/check.elf"
  "$WIDE" "$src" "$T/check.elf" 2>"$T/err" || { cat "$src" "$T/err" >&2; exit 1; }
  set +e; "$T/check.elf"; got=$?; set -e
  [ "$got" -eq 81 ] || { echo "x87 oracle mismatch in $src, code $got" >&2; cat "$src" >&2; exit 1; }
  n=$((n+1))
done
printf 'R202 x87/SSE2 unsigned rounding: %s values, %s native programs passed\n' "$(cat "$T/count")" "$n"
