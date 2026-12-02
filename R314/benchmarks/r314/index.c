/* All intermediates fit in a signed 32-bit int. Match Kru's byte I/O and status. */
static long byte_io(int number, int fd, unsigned char *byte) {
    long result;
    __asm__ volatile ("syscall" : "=a"(result) : "0"((long)number), "D"((long)fd),
                      "S"(byte), "d"(1L) : "rcx", "r11", "memory");
    return result;
}
int main(void) {
    unsigned char byte;
    int seed = byte_io(0, 0, &byte) == 1 ? byte : -1;
    int a[4] = {17, 29, 41, 53};
    for (int i = 0; i < 500000; i++) {
        int j = (i + seed) & 3, k = (j + 1) & 3;
        a[j] = (a[j] + a[k] + i) & 65535;
    }
    int result = (a[0] + 3*a[1] + 5*a[2] + 7*a[3]) & 65535;
    byte = (unsigned char)result;
    byte_io(1, 1, &byte);
    byte = (unsigned char)(result >> 8);
    byte_io(1, 1, &byte);
    return 19;
}
