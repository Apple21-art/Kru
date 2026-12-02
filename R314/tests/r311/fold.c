typedef unsigned long long U64;
U64 fold(const char *p, U64 h) {
    while (*p) h = (h ^ (unsigned char)*p++) * 1099511628211ULL;
    return h;
}
