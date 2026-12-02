#!/usr/bin/env perl
# Offline/rebuild-only end-to-end branch oracle using real SSA edge records.
use strict; use warnings; use bytes;
@ARGV == 4 or die "usage: r283_cfg_fixture.pl edges.ksed true.kmcf false.kmcf outprefix\n";
sub bytes { my $p=shift; open my $f,'<:raw',$p or die "$p: $!";local $/; my $v=<$f>;close $f; $v }
my ($manifest,$tr,$fl,$prefix)=@ARGV;
my $raw=bytes($manifest); my $a=bytes($tr);my $b=bytes($fl);
substr($raw,0,8) eq 'KSED280!' or die 'bad KSED';
substr($a,0,8) eq 'KMCF282!' or die 'bad true KMCF';
substr($b,0,8) eq 'KMCF282!' or die 'bad false KMCF';
my $n=unpack('V',substr($a,32,4));
my %slot;
for my $i (0..$n-1) {
  my ($id,$bank)=unpack('VV',substr($a,48+8*$i,8));
  $slot{$id}=$i+1;
}
my $count=unpack('V',substr($raw,12,4));
my @rows=map { [unpack('V7',substr($raw,16+28*$_,28))] } 0..$count-1;
my ($first,$second)=@rows[0,1];
my ($dest,$s1,$s2);
for my $x (@rows) {
 next unless $x->[0]==$first->[0] && $x->[1]==$first->[1] && $x->[2]==$first->[2];
 for my $y (@rows) {
  next unless $y->[0]==$second->[0] && $y->[1]==$second->[1] && $y->[2]==$second->[2];
  if ($x->[4]==$y->[4] && $x->[5]!=$y->[5]) {
    ($dest,$s1,$s2)=($x->[4],$x->[5],$y->[5]);last;
  }
 }
 last if defined $dest;
}
defined($dest) or die "fixture lacks differing SSA PHI inputs\n";
my ($obs,$one,$two)=@slot{$dest,$s1,$s2};
defined($obs) && defined($one) && defined($two) or die 'slot map inconsistent';
my $cond=$n-1; # typed GPR scratch, not touched by this non-cyclic fixture
for my $case (0,1) {
 my @values=(0)x$n;
 $values[$cond-1]=$case;
 $values[$one-1]=111;
 $values[$two-1]=222;
 my $cfg='KCFG283!'.pack('V6',1,$cond,$obs,$n,length($a),length($b)).
         pack('Q<*',@values).$a.$b;
 my $dst="$prefix.$case.kcfg";
 open my $out,'>:raw',$dst or die "$dst: $!";print {$out} $cfg;close $out;
 my $expected=$case ? 111 : 222;
 open my $e,'>:raw',"$prefix.$case.expected" or die $!;print {$e} pack('Q<',$expected);close $e;
}
