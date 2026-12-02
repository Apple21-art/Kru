use strict;
use warnings;
my @names;
my @digests;
while (<>) {
    chomp;
    /\A([0-9a-f]{64})  ([A-Za-z0-9_]+(?:\/[A-Za-z0-9_]+)*\.kru)\z/ or die "Invalid library inventory line $.\n";
    die "Unsorted or duplicate module $2\n" if @names && $names[-1] ge $2;
    push @digests, $1;
    push @names, $2;
}
die "Empty module inventory\n" unless @names;
print ".set stdlib_count,",scalar @names,"\n.section .rodata\n.balign 8\nstdlib_table:\n";
for my $i (0..$#names) { print ".quad stdlib_name_$i,stdlib_digest_$i\n"; }
for my $i (0..$#names) {
    print "stdlib_name_$i: .asciz \"$names[$i]\"\n";
    print "stdlib_digest_$i: .byte ",join(',',unpack('C*',pack('H*',$digests[$i]))),"\n";
}
