#!/usr/bin/env perl
# Offline-only native SSA scalar fixture from a real Kru PHI manifest.
use strict; use warnings; use bytes;
@ARGV == 3 or die "usage: r284_ssa_fixture.pl source.ksed cfg-prefix out-prefix\n";
sub readfile { my $p=shift;open my $f,'<:raw',$p or die "$p: $!";local $/;my $v=<$f>;close $f;$v }
sub writefile { my ($p,$v)=@_;open my $f,'>:raw',$p or die "$p: $!";print {$f} $v;close $f }
my ($manifest,$oldprefix,$newprefix)=@ARGV;
my $k=readfile($manifest);
substr($k,0,8) eq 'KSED280!' or die 'invalid manifest';
my $rows=unpack('V',substr($k,12,4));
my @records=map{[unpack('V7',substr($k,16+28*$_,28))]}0..$rows-1;
my @sources;
my %has;
for my $row (@records) { my $src=$row->[5];push @sources,$src unless $has{$src}++ }
for my $case (0,1) {
 my $in=readfile("$oldprefix.$case.kcfg");
 substr($in,0,8) eq 'KCFG283!' or die 'invalid old CFG';
 my ($ver,$cond,$obs,$count,$al,$bl)=unpack('V6',substr($in,8,24));
 $ver==1 or die 'bad version';
 my $values=substr($in,32,8*$count);
 my $a=substr($in,32+8*$count,$al);
 my $b=substr($in,32+8*$count+$al,$bl);
 length($a)==$al && length($b)==$bl or die 'truncated input';
 my %slot;
 for my $i (0..$count-1) {
  my ($id,$bank)=unpack('VV',substr($a,48+8*$i,8));
  $slot{$id}=$i+1 if $bank==1;
 }
 my ($true,$false);
 for my $x (@records) {
  next unless $x->[1] == unpack('V',substr($a,16,4));
  for my $y (@records) {
   next unless $y->[1] == unpack('V',substr($b,16,4));
   if ($x->[4]==$y->[4] && $x->[5]!=$y->[5] && $slot{$x->[5]} && $slot{$y->[5]}) {
    ($true,$false)=($x->[5],$y->[5]);last;
   }
  }
  last if defined $true;
 }
 defined($true) or die 'missing variable input to true/false PHI';
 my @inputs=grep { $_!=$true && $_!=$false && exists $slot{$_} } @sources;
 @inputs>=4 or die 'not enough independent SSA source inputs';
 my @args=map { $slot{$_} } @inputs[0..3];
 my @v=unpack('Q<*',$values);
 @v== $count or die 'bad initial count';
 $v[$args[0]-1]=100; $v[$args[1]-1]=11;
 $v[$args[2]-1]=111; $v[$args[3]-1]=2;
 # true = 100+11; false = 111*2. The preinitialized true/false
 # source slots from R283 are overwritten by real emitted Machine instructions.
 my $ta=pack('V4',2,$slot{$true},$args[0],$args[1]);
 my $fa=pack('V4',7,$slot{$false},$args[2],$args[3]);
 my $out='KCFG284!'.pack('V8',2,$cond,$obs,$count,$al,$bl,1,1).
         pack('Q<*',@v).$ta.$fa.$a.$b;
 writefile("$newprefix.$case.kcfg",$out);
}
