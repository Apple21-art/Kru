/* Benchmark-only elapsed time from immediately before spawn through blocking wait.
   Child stdout/stderr pass through so the harness detects unexpected output. */
#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <spawn.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/wait.h>
#include <time.h>
extern char **environ;

int main(int argc, char **argv) {
    if (argc < 2) return 125;
    struct timespec start, finish;
    pid_t child;
    if (clock_gettime(CLOCK_MONOTONIC, &start) != 0) return 125;
    if (posix_spawnp(&child, argv[1], NULL, NULL, argv + 1, environ) != 0) return 125;
    int status;
    while (waitpid(child, &status, 0) < 0) {
        if (errno != EINTR) return 125;
    }
    if (clock_gettime(CLOCK_MONOTONIC, &finish) != 0) return 125;
    int64_t ns = (int64_t)(finish.tv_sec - start.tv_sec) * 1000000000 +
                 finish.tv_nsec - start.tv_nsec;
    printf("%lld\n", (long long)ns);
    return WIFEXITED(status) ? WEXITSTATUS(status) : 125;
}
