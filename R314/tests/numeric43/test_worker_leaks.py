#!/usr/bin/env python3
"""R43 native worker-stack lifecycle test, isolated from NumPy allocations.

All buffers are allocated *before* taking the /proc mapping baseline. Calls
are made from one Python thread. This checks mapping and kernel task counts,
not whole-program heap leak freedom or ownership of caller-provided memory.
"""
from __future__ import annotations
import ctypes as C
import mmap
import os
from lifecycle import wait_for_task_count
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
lib = C.CDLL(str(ROOT / os.environ.get('KRU_NUMERIC_SO', 'build/libkru_numeric43.so')))
P, N, U = C.c_void_p, C.c_size_t, C.c_uint
func = lib.kru_f64_add_mt
func.argtypes = (P, P, P, N, U)
func.restype = C.c_int


def maps():
    with Path('/proc/self/maps').open() as stream:
        return sum(1 for _ in stream)


def tasks():
    return len(list(Path('/proc/self/task').iterdir()))


# 1.4m elements allow up to five workers under the R43 elements/thread policy.
n = 1_400_003
size = n * C.sizeof(C.c_double)
mapping = mmap.mmap(-1, size * 3, access=mmap.ACCESS_WRITE)
values = [(C.c_double * n).from_buffer(mapping, size * i) for i in range(3)]
dest, a, b = values
for i in (0, n // 2, n - 1):
    a[i], b[i] = i + 1.5, i * 0.25 - 3.0
pointers = [C.cast(v, P) for v in values]
out, pa, pb = pointers

# Record pre-existing interpreter/tooling threads; some hosts start 9
# persistent futex-waiting helper threads before this test imports the native ABI.
# Only a change relative to that baseline can be attributed to native calls.
initial_tasks = tasks()

# Warm all native init and library lazy mapping effects before the baseline.
for threads in (1, 0, 2, 3, 5, 32):
    if func(out, pa, pb, n, threads):
        raise AssertionError(f'warm-up failed for threads={threads}')
    for i in (0, n // 2, n - 1):
        if dest[i] != a[i] + b[i]:
            raise AssertionError('incorrect output during warm-up')

# The environment may have pre-existing helper threads, but native calls must
# restore the pre-warm task count. CLONE_CHILD_CLEARTID joins native workers.
wait_for_task_count(initial_tasks)
base_maps, base_tasks = maps(), tasks()
count = int(os.getenv('KRU43_LEAK_STRESS_ITERS', '2000'))
if not 1 <= count <= 100000:
    raise ValueError('KRU43_LEAK_STRESS_ITERS must be between 1 and 100000')
thread_counts = (0, 2, 3, 5, 32)
for iteration in range(count):
    threads = thread_counts[iteration % len(thread_counts)]
    if func(out, pa, pb, n, threads):
        raise AssertionError(f'Kru call failed at {iteration}, threads={threads}')
    if iteration % 25 == 0 or iteration == count - 1:
        now_maps = maps()
        now_tasks = wait_for_task_count(base_tasks)
        if now_tasks != base_tasks:
            raise AssertionError(f'worker task leak: iter={iteration} tasks={now_tasks} baseline={base_tasks}')
        if now_maps != base_maps:
            raise AssertionError(f'worker mapping leak: iter={iteration} maps={now_maps} baseline={base_maps}')
        for i in (0, n // 2, n - 1):
            if dest[i] != a[i] + b[i]:
                raise AssertionError(f'incorrect result at iteration={iteration}, index={i}')
print(f'R43_FIXED_BUFFER_LEAK_PASS calls={count} maps={base_maps}->{maps()} '
      f'tasks={base_tasks}->{tasks()} affinity={len(os.sched_getaffinity(0))}')
