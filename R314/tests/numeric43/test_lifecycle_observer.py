#!/usr/bin/env python3
"""A task observer accepts a disappearing task but must reject a persistent leak."""
from lifecycle import wait_for_task_count

counts=iter([2,2,1])
assert wait_for_task_count(1,count=lambda:next(counts))==1
try:
    wait_for_task_count(1,timeout=0.002,count=lambda:2)
except AssertionError as error:
    assert 'persistent worker tasks' in str(error)
else:
    raise AssertionError('persistent worker task leak was ignored')
print('Task lifecycle observer PASS: transient cleanup accepted, permanent leak rejected')
