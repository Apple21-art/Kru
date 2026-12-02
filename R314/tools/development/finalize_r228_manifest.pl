#!/usr/bin/env perl
# Development-only manifest generation. NOT invoked by the Kru compiler.
use strict; use warnings;
use Cwd qw(abs_path);
use File::Find qw(find);
use File::Basename qw(dirname);
use Digest::SHA;
use JSON::PP;
my $root=abs_path(dirname(__FILE__).'/../..');
chdir($root) or die "chdir $root: $!";
my @paths;
find({no_chdir=>1,wanted=>sub {
    return unless -f $File::Find::name;
    return if -l $File::Find::name;
    (my $r=$File::Find::name) =~ s{^\./}{};
    return if $r eq 'KIT.json' || $r eq 'SHA256SUMS';
    return if $r =~ m{(?:^|/)(?:\.git|__pycache__|\.pytest_cache)(?:/|$)};
    return if $r =~ /\.pyc$/;
    push @paths,$r;
}},'.');
@paths=sort @paths;
sub digest {
    my($path)=@_;
    open my $in,'<:raw',$path or die "$path: $!";
    my $sha=Digest::SHA->new(256);$sha->addfile($in);close $in;
    return $sha->hexdigest;
}
my (@files,$size);
$size=0;
for my $p (@paths) {
    my @s=stat($p) or die "$p: $!";
    $size+=$s[7];
    push @files,{path=>$p,bytes=>$s[7],mode=>($s[2]&07777),sha256=>digest($p)};
}
my $meta={
    release=>'R228-native-wide-HIR-CFG-and-memory-SSA',
    version=>'R228',date=>'2026-11-13',
    base=>'Kru-R227-SSA-Lowering-Working-Kit.zip',
    base_archive_sha256=>'0088059a5876f5d51b763b79349319ed5cfe8c8392bf409c74e4c8989035c62e',
    profile=>'Freestanding Linux x86-64 assembly compiler with typed HIR, value/effect/memory SSA and CFG Machine lowering',
    status=>'R228_NATIVE_WIDE_HIR_AND_CFG_SSA_VERIFIED_FULL_KRU_1_0_INCOMPLETE',
    file_count=>scalar(@files),content_bytes=>$size,files=>\@files,
};
open my $j,'>:raw','KIT.json' or die $!;
print {$j} JSON::PP->new->canonical(1)->pretty(1)->encode($meta);
close $j;
my @sums=map {[$_->{path},$_->{sha256}]} @files;
push @sums,['KIT.json',digest('KIT.json')];
@sums=sort {$a->[0] cmp $b->[0]} @sums;
open my $out,'>:raw','SHA256SUMS' or die $!;
for my $s (@sums){print {$out} "$s->[1]  $s->[0]\n";}
close $out;
print "R228 manifest ",scalar(@files)," payload files; ",scalar(@sums)," hashes, $size bytes\n";
