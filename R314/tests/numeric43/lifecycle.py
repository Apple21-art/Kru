"""Observe kernel task removal after clear-child-TID completion, with a deadline."""
from pathlib import Path
import time


def wait_for_task_count(expected, timeout=0.25, count=None):
    """Reject persistent extra tasks; tolerate the kernel's post-TID-clear cleanup.

    clear_child_tid wakeup precedes exit_notify/release_task in Linux. This is
    only a /proc observation boundary, never a substitute for native worker
    synchronization or for checking mappings and results.
    """
    if count is None:
        count = lambda: len(list(Path('/proc/self/task').iterdir()))
    deadline = time.monotonic() + timeout
    while True:
        observed = count()
        if observed == expected:
            return observed
        if time.monotonic() >= deadline:
            raise AssertionError(f'persistent worker tasks: {observed}, expected {expected}')
        time.sleep(0.001)
