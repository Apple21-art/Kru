#!/usr/bin/env perl
# Reproducible *development-only* SHA256SUMS/KIT.json generation.
# No part of production Kru compilation executes Perl or this script.
use strict;
use warnings;
use Cwd qw(abs_path);
use File::Find qw(find);
use File::Basename qw(dirname);
use Digest::SHA qw(sha256_hex);
use JSON::PP;

my $root = abs_path(dirname(__FILE__) . '/../..');
chdir $root or die "chdir $root: $!";
my @paths;
find({ no_chdir => 1, wanted => sub {
    return unless -f $File::Find::name;
    return if -l $File::Find::name;
    my $rel = $File::Find::name;
    $rel =~ s{^\./}{};
    return if $rel eq 'KIT.json' || $rel eq 'SHA256SUMS';
    return if $rel =~ m{(?:^|/)(?:__pycache__|\.git|\.pytest_cache)(?:/|$)};
    return if $rel =~ /\.pyc$/;
    push @paths,$rel;
}}, '.');
@paths=sort @paths;
sub digest {
    my ($path)=@_;
    open my $fh,'<:raw',$path or die "open $path: $!";
    my $h=Digest::SHA->new(256);
    $h->addfile($fh);
    return $h->hexdigest;
}
my @entries;
my $size=0;
for my $path (@paths) {
    my @st=stat($path) or die "stat $path: $!";
    push @entries,{path=>$path,sha256=>digest($path),bytes=>$st[7],mode=>($st[2]&07777)};
    $size += $st[7];
}
my $meta={
    base=>'Kru-R203-Integrated-CPU-Dispatch-DWARF-Compiler-Kit.zip',
    base_archive_sha256=>'5d96700ed7f7982cd33700f220b450537f7701b142c1d4320fc24c741c5dde93',
    release=>'R204-experimental', date=>'2026-11-13',
    profile=>'Linux x86-64 assembly-native compiler working kit',
    status=>'VERIFIED_PROCESS_CPU_CACHE_ANONYMOUS_RW_SEGMENT_AND_SOURCE_NAMED_DWARF_NOT_COMPLETE_GENERAL_COMPILER',
    content_bytes=>$size, files=>\@entries,
};
open my $kit,'>:raw','KIT.json' or die $!;
print {$kit} JSON::PP->new->utf8->canonical->pretty->encode($meta);
close $kit;
my @manifest=(map { [$_->{path},$_->{sha256}] } @entries);
push @manifest,['KIT.json',digest('KIT.json')];
@manifest=sort {$a->[0] cmp $b->[0]} @manifest;
open my $sums,'>:raw','SHA256SUMS' or die $!;
for my $e (@manifest) { print {$sums} "$e->[1]  $e->[0]\n"; }
close $sums;
print "R204 manifest: ",scalar(@entries)," payloads, ",scalar(@manifest)," checked files, $size bytes\n";
