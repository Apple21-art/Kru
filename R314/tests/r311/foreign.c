/* A freestanding C caller supplies ordinary compiler-generated literal sections. */
typedef unsigned long long U64;
extern U64 fold(const char *, U64);
static unsigned char work[8193];
static unsigned int advance = 37;
U64 entry(unsigned long n) {
    const char *label = (n & 1) ? "compiler literal one" : "constant pool two";
    unsigned int i = (unsigned int)n & 7;
    if (work[0] || work[8192]) return 0;
    work[i * 1024] = (unsigned char)(n + 81);
    advance += work[i * 1024];
    return fold(label, ((U64)advance << 40) ^ n);
}
