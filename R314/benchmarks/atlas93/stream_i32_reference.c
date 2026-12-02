/* Independent streaming reference; development benchmark only. */
#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#define ELEMS (262144u)
static uint32_t a[ELEMS], b[ELEMS], out[ELEMS];
static int full_read(int fd, void *v, size_t count) {
    size_t done = 0;
    while (done < count) {
        ssize_t n = read(fd, (char *)v + done, count - done);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) return -1;
        done += (size_t)n;
    }
    return 0;
}
static int full_write(int fd, const void *v, size_t count) {
    size_t done = 0;
    while (done < count) {
        ssize_t n = write(fd, (const char *)v + done, count - done);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) return -1;
        done += (size_t)n;
    }
    return 0;
}
int main(int argc, char **argv) {
    if (argc != 4 && argc != 5) return 2;
    int atomic = (argc == 5 && strcmp(argv[4], "--atomic") == 0);
    if (argc == 5 && !atomic) return 2;
    int fa = open(argv[1], O_RDONLY);
    int fb = open(argv[2], O_RDONLY);
    if (fa < 0 || fb < 0) return 3;
    struct stat sa, sb;
    if (fstat(fa, &sa) || fstat(fb, &sb) || sa.st_size != sb.st_size ||
        sa.st_size < 0 || (sa.st_size % 4) != 0) return 4;
    char *tmp = NULL;
    int fo;
    if (atomic) {
        size_t len = strlen(argv[3]);
        tmp = malloc(len+16);
        if (!tmp) return 5;
        memcpy(tmp, argv[3], len);
        memcpy(tmp+len, ".tmpXXXXXX", 11);
        fo = mkstemp(tmp);
    } else {
        fo = open(argv[3], O_WRONLY | O_CREAT | O_TRUNC, 0644);
    }
    if (fo < 0) return 5;
    off_t rem = sa.st_size;
    while (rem > 0) {
        size_t bytes = rem > (off_t)sizeof(a) ? sizeof(a) : (size_t)rem;
        if (full_read(fa, a, bytes) || full_read(fb, b, bytes)) return 6;
        size_t n = bytes / 4;
        for (size_t i = 0; i < n; i++) out[i] = a[i] + b[i];
        if (full_write(fo, out, bytes)) return 7;
        rem -= (off_t)bytes;
    }
    if (close(fo) || close(fa) || close(fb)) return 8;
    if (atomic && rename(tmp,argv[3])) return 9;
    free(tmp);
    return 0;
}
