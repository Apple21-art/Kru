#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

extern char **environ;

static long long ns(struct timespec t) {
    return (long long)t.tv_sec * 1000000000LL + t.tv_nsec;
}

static long long us(struct timeval t) {
    return (long long)t.tv_sec * 1000000LL + t.tv_usec;
}

int main(int argc, char **argv) {
    if (argc < 5) return 64;
    char *output = argv[2], *input = argv[3];
    int repetitions = atoi(argv[1]);
    posix_spawn_file_actions_t files;
    if (posix_spawn_file_actions_init(&files)) return 65;
    posix_spawn_file_actions_addopen(&files, STDIN_FILENO, input, O_RDONLY, 0);
    posix_spawn_file_actions_addopen(&files, STDOUT_FILENO, "/dev/null", O_WRONLY, 0);
    posix_spawn_file_actions_addopen(&files, STDERR_FILENO, "/dev/null", O_WRONLY, 0);
    puts("wall_ns,user_us,system_us,maxrss_kib,minflt,majflt,exit");
    for (int i = 0; i < repetitions; i++) {
        if (strcmp(output, "-") != 0 && unlink(output) && errno != ENOENT) return 66;
        pid_t child;
        int status;
        struct timespec start, end;
        struct rusage usage;
        clock_gettime(CLOCK_MONOTONIC, &start);
        int err = posix_spawn(&child, argv[4], &files, NULL, argv+4, environ);
        if (err) {
            fprintf(stderr, "posix_spawn: %s\n", strerror(err));
            return 67;
        }
        while (wait4(child, &status, 0, &usage) < 0) {
            if (errno != EINTR) return 68;
        }
        clock_gettime(CLOCK_MONOTONIC, &end);
        printf("%lld,%lld,%lld,%ld,%ld,%ld,%d\n", ns(end)-ns(start), us(usage.ru_utime),
               us(usage.ru_stime), usage.ru_maxrss, usage.ru_minflt, usage.ru_majflt,
               WIFEXITED(status) ? WEXITSTATUS(status) : 128+WTERMSIG(status));
    }
    return posix_spawn_file_actions_destroy(&files) != 0;
}
