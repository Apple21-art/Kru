#!/usr/bin/env perl
# Offline release manifest generator; never invoked in native compilation.
use strict;
use warnings;
use Cwd qw(abs_path);
use File::Find qw(find);
use File::Basename qw(dirname);
use Digest::SHA qw(sha256_hex);
use JSON::PP;

my $root=abs_path(dirname(__FILE__) . '/../..');
chdir $root or die "chdir $root: $!";
my @paths;
find({no_chdir=>1,wanted=>sub {
    return unless -f $File::Find::name;
    return if -l $File::Find::name;
    my $p=$File::Find::name;
    $p=~s{^\./}{};
    return if $p eq 'KIT.json' || $p eq 'SHA256SUMS';
    return if $p=~m{(?:^|/)(?:__pycache__|\.git|\.pytest_cache)(?:/|$)};
    return if $p=~/\.pyc$/;
    push @paths,$p;
}},'.');
@paths=sort @paths;
sub digest {
    my $p=shift;
    open my $fh,'<:raw',$p or die "$p: $!";
    my $sha=Digest::SHA->new(256);$sha->addfile($fh);close $fh;
    return $sha->hexdigest;
}
my @entries;
my $size=0;
for my $p (@paths) {
    my @s=stat($p) or die "$p: $!";
    push @entries,{path=>$p,bytes=>$s[7],mode=>($s[2]&07777),sha256=>digest($p)};
    $size+=$s[7];
}
my $meta={
    base=>'Kru-R230-Vector-Working-Kit(1).zip',
    base_archive_sha256=>'caa6c1e1f75aa1682ec69cbe86ce271dda818dfbd4fb5c6a828a01ccf3b6965d',
    release=>'R231-native-multi-loop-scheduler',date=>'2026-11-16',
    profile=>'Freestanding Linux x86-64 compiler, assembly-native independent SIMD and scalar loop scheduling',
    status=>'TESTED_NATIVE_R231_UPGRADE_NOT_COMPLETE_KRU_1_0',
    content_bytes=>$size,file_count=>scalar(@entries),files=>\@entries
};
open my $kit,'>:raw','KIT.json' or die $!;
print {$kit} JSON::PP->new->canonical->pretty->encode($meta);
close $kit;
my @sums=(map {[$_->{path},$_->{sha256}]} @entries);
push @sums,['KIT.json',digest('KIT.json')];
@sums=sort {$a->[0] cmp $b->[0]} @sums;
open my $out,'>:raw','SHA256SUMS' or die $!;
for my $e (@sums) {print {$out} "$e->[1]  $e->[0]\n";}
close $out;
print 'R231 manifest: ',scalar(@entries),' payload files; ',scalar(@sums),' sha256 entries; ', $size," bytes\n";
