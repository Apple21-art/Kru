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
    release=>'R230-native-loop-vectorization',
    version=>'R230',date=>'2026-11-14',
    base=>'Kru-R228-Native-HIR-SSA-Working-Kit.zip',
    base_archive_sha256=>'9a830cb4133d246eca6690e54f268c95df4119a3e734b954986110d17856c57d',
    profile=>'Freestanding Linux x86-64 assembly compiler with typed HIR, verified SSA, SSE2 loop vectorization and bounded scalar unrolling',
    status=>'R230_NATIVE_LOOP_VECTORIZATION_VERIFIED',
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
print "R230 manifest ",scalar(@files)," payload files; ",scalar(@sums)," hashes, $size bytes\n";
