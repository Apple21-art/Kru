#!/usr/bin/env perl
use strict;use warnings;use JSON::PP;use Digest::SHA;use File::Find;
my $p='KIT.json';open my $in,'<:raw',$p or die $!;local $/;my $kit=decode_json(<$in>);close $in;
$kit->{base}='Kru-R217-Native-Compiler-Working-Kit.zip';
$kit->{base_archive_sha256}='a223d2d7f2bb56f28b98ce76367e17547cc7236c25fc8cc6daea4499cf87391c';
$kit->{release}='R218-native-multitrack-sse2-xmm-linux-syscall-cfg-correctness';
$kit->{status}='NATIVE_R218_MULTITRACK_TESTED_NOT_COMPLETE_KRU_1_0';
$kit->{profile}='Freestanding Linux x86-64-v1 compiler, native SSE2 sqrt, safe XMM0 reuse, Linux kernel syscall ABI, typed verifier and CFG correctness; R217 ownership retained';
my @paths;
find({no_chdir=>1,wanted=>sub {return unless -f $_;(my $name=$File::Find::name)=~s!^\./!!;return if $name eq 'SHA256SUMS'||$name eq 'KIT.json';push @paths,$name;}},'.');
my @files;my $bytes=0;
for my $name (sort @paths){
  open my $f,'<:raw',$name or die "$name: $!";
  my $hash=Digest::SHA->new(256)->addfile($f)->hexdigest;close $f;
  my @s=stat($name);$bytes+=$s[7];
  push @files,{path=>$name,bytes=>$s[7],mode=>($s[2]&07777),sha256=>$hash};
}
$kit->{files}=\@files;$kit->{content_bytes}=$bytes;
open my $out,'>:raw','KIT.json' or die $!;
print {$out} JSON::PP->new->canonical(1)->pretty(1)->encode($kit);close $out;
print 'KIT.json records: ',scalar(@files),' content bytes: ',$bytes,"\n";
