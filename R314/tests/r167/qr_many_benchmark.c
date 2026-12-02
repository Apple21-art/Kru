/* Development observer. Prepack equivalent layouts, then time native calls. */
#define _POSIX_C_SOURCE 200809L
#include "kru_science164.h"
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

extern __typeof__(kru_sci164_qr_apply) r166_qr_apply;
extern __typeof__(kru_sci164_qr_solve) r166_qr_solve;
extern void dormqr_(char *, char *, int *, int *, int *, double *, int *,
                    double *, double *, int *, double *, int *, int *);
extern void dtrtrs_(char *, char *, char *, int *, int *, double *, int *,
                    double *, int *, int *);

enum { LAPACK, R166, R167, R167_AA, METHODS };
enum { APPLY_Q, APPLY_QT, SOLVE, OPERATIONS };

struct panel {
    int m, n, p, lapack_lwork;
    double *qr, *lapack_qr, *tau, *b, *column_b;
    double *out, *scalar_out, *lapack_out, *work, *lapack_work;
};

static void require(int ok, const char *what) {
    if (!ok) {
        fprintf(stderr, "QR panel observer failed: %s\n", what);
        exit(2);
    }
}

static double now(void) {
    struct timespec time;
    require(clock_gettime(CLOCK_MONOTONIC_RAW, &time) == 0, "clock");
    return (double)time.tv_sec + (double)time.tv_nsec * 1e-9;
}

static double *allocate(size_t count) {
    double *array = calloc(count, sizeof(double));
    require(array != NULL, "allocation");
    return array;
}

static void columns(double *out, const double *in, int rows, int cols) {
    for (int i = 0; i < rows; ++i)
        for (int j = 0; j < cols; ++j)
            out[i + j * rows] = in[i * cols + j];
}

static void run(struct panel *s, int op, int method) {
    int m = s->m, n = s->n, p = s->p;
    int rows = op == SOLVE ? n : m;
    if (method == LAPACK) {
        int info = 0;
        char left = 'L', trans = op == APPLY_Q ? 'N' : 'T', upper = 'U', normal = 'N', nonunit = 'N';
        memcpy(s->lapack_out, s->column_b, (size_t)m * p * sizeof(double));
        dormqr_(&left, &trans, &m, &p, &n, s->lapack_qr, &m, s->tau, s->lapack_out, &m,
                s->lapack_work, &s->lapack_lwork, &info);
        require(info == 0, "DORMQR info");
        if (op == SOLVE) {
            dtrtrs_(&upper, &normal, &nonunit, &n, &p, s->lapack_qr, &m, s->lapack_out, &m, &info);
            require(info == 0, "DTRTRS info");
        }
    } else if (method == R166) {
        for (int j = 0; j < p; ++j) {
            const double *rhs = s->column_b + j * m;
            double *out = s->scalar_out + j * rows;
            int rc = op == SOLVE
                ? r166_qr_solve(s->qr, s->tau, m, n, rhs, out, n, s->work, m)
                : r166_qr_apply(s->qr, s->tau, m, n, rhs, op == APPLY_QT, out, m, s->work, m);
            require(rc == 0, "R166 status");
        }
    } else {
        int rc = op == SOLVE
            ? kru_sci164_qr_solve_many(s->qr, s->tau, m, n, s->b, p, s->out, n * p, s->work, m * p)
            : kru_sci164_qr_apply_many(s->qr, s->tau, m, n, s->b, p, op == APPLY_QT,
                                       s->out, m * p, s->work, m * p);
        require(rc == 0, "R167 status");
    }
}

static double verify(struct panel *s) {
    double maximum = 0.0;
    for (int op = 0; op < OPERATIONS; ++op) {
        for (int method = 0; method < METHODS; ++method)
            run(s, op, method);
        int rows = op == SOLVE ? s->n : s->m;
        for (int i = 0; i < rows; ++i) {
            for (int j = 0; j < s->p; ++j) {
                const double *actual = s->out + i * s->p + j;
                const double *expected = s->scalar_out + j * rows + i;
                require(memcmp(actual, expected, sizeof(double)) == 0, "R166/R167 exact output");
                double lapack = s->lapack_out[j * s->m + i];
                double error = fabs(*actual - lapack) / fmax(1.0, fabs(lapack));
                require(error < 1e-12, "LAPACK numerical agreement");
                maximum = fmax(maximum, error);
            }
        }
    }
    return maximum;
}

static int compare(const void *a, const void *b) {
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}

static void measure(struct panel *s, int iterations, int rounds) {
    static const char *names[] = {"lapack", "r166_repeated", "r167_panel", "r167_aa"};
    static const char *operations[] = {"apply_q", "apply_qt", "solve"};
    for (int op = 0; op < OPERATIONS; ++op) {
        double times[METHODS][31];
        for (int r = 0; r < rounds; ++r) {
            for (int k = 0; k < METHODS; ++k) {
                int order = (r / METHODS) & 1 ? METHODS - 1 - k : k;
                int method = (r + order) % METHODS;
                run(s, op, method);
                double start = now();
                for (int j = 0; j < iterations; ++j)
                    run(s, op, method);
                times[method][r] = (now() - start) * 1e9 / iterations;
            }
        }
        printf("%s{\"operation\":\"%s\",\"median_ns\":{", op ? "," : "", operations[op]);
        for (int i = 0; i < METHODS; ++i) {
            qsort(times[i], rounds, sizeof(double), compare);
            printf("%s\"%s\":%.9g", i ? "," : "", names[i], times[i][rounds / 2]);
        }
        printf("},\"samples_ns_sorted\":{");
        for (int i = 0; i < METHODS; ++i) {
            printf("%s\"%s\":[", i ? "," : "", names[i]);
            for (int r = 0; r < rounds; ++r)
                printf("%s%.9g", r ? "," : "", times[i][r]);
            printf("]");
        }
        printf("}}");
    }
}

int main(int argc, char **argv) {
    require(argc == 6, "m n nrhs iterations samples");
    int m = atoi(argv[1]), n = atoi(argv[2]), p = atoi(argv[3]);
    int iterations = atoi(argv[4]), rounds = atoi(argv[5]);
    require(m >= n && n > 0 && m <= 2048 && p > 0 && p <= 256, "dimensions");
    require(iterations >= 0 && iterations <= 100000 && rounds > 0 && rounds <= 31 && (rounds & 1),
            "iterations and odd sample count");
    int mn = m * n, mp = m * p;
    struct panel s = {
        .m = m, .n = n, .p = p, .lapack_lwork = p * 64 + 65 * 64,
        .qr = allocate(mn), .lapack_qr = allocate(mn), .tau = allocate(n),
        .b = allocate(mp), .column_b = allocate(mp), .out = allocate(mp), .scalar_out = allocate(mp),
        .lapack_out = allocate(mp), .work = allocate(mp), .lapack_work = allocate(p * 64 + 65 * 64),
    };
    double *a = allocate(mn), *factor_work = allocate(mn + n);
    uint64_t seed = 167;
    for (int i = 0; i < mn; ++i) {
        seed ^= seed << 13;
        seed ^= seed >> 7;
        seed ^= seed << 17;
        a[i] = (double)(seed >> 11) * 0x1p-53 - 0.5 + 3.0 * (i / n == i % n);
    }
    for (int i = 0; i < mp; ++i)
        s.b[i] = sin(i * 0.17) + cos(i * 0.03) * 0.125;
    require(kru_sci164_qr_factor(a, m, n, s.qr, mn, s.tau, n, factor_work, mn + n) == 0,
            "Kru factor setup");
    columns(s.lapack_qr, s.qr, m, n);
    columns(s.column_b, s.b, m, p);
    double error = verify(&s);
    printf("{\"m\":%d,\"n\":%d,\"nrhs\":%d,\"iterations\":%d,\"samples\":%d,"
           "\"max_lapack_scaled_difference\":%.17g,\"results\":[", m, n, p, iterations, rounds, error);
    if (iterations)
        measure(&s, iterations, rounds);
    puts("]}");
    free(a); free(factor_work); free(s.qr); free(s.lapack_qr); free(s.tau);
    free(s.b); free(s.column_b); free(s.out); free(s.scalar_out); free(s.lapack_out);
    free(s.work); free(s.lapack_work);
    return 0;
}
