#!/usr/bin/env python3
"""Optional same-host and preallocated-array scheduling comparison.
Data are not loaded or allocated in the timed region.
"""
import ctypes as C,json,random,statistics,time,os
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
a=np.arange(8_388_608,dtype=np.float64)/13+1
b=np.arange(8_388_608,dtype=np.float64)/37+3
out=np.zeros_like(a)
ptr=C.c_void_p
old=C.CDLL(str(ROOT/'build/libkru_numeric44.so'))
new=C.CDLL(str(ROOT/'build/libkru_numeric45.so'))
for lib in (old,new):
    f=lib.kru_numeric43_parallel_binary
    f.argtypes=[C.c_int,ptr,ptr,ptr,C.c_size_t,C.c_uint]
    f.restype=C.c_int
f44=old.kru_numeric43_parallel_binary;f45=new.kru_numeric43_parallel_binary
calls={
    'r44_auto':lambda:f44(1,out.ctypes.data,a.ctypes.data,b.ctypes.data,a.size,0),
    'r45_auto':lambda:f45(1,out.ctypes.data,a.ctypes.data,b.ctypes.data,a.size,0),
    'r45_4':lambda:f45(1,out.ctypes.data,a.ctypes.data,b.ctypes.data,a.size,4),
    'r45_5':lambda:f45(1,out.ctypes.data,a.ctypes.data,b.ctypes.data,a.size,5),
}
for f in calls.values():assert f()==0
assert np.array_equal(out,a+b)
results={key:[] for key in calls}
for i in range(15):
    order=list(calls);random.Random(i+458913).shuffle(order)
    for key in order:
        start=time.perf_counter_ns();ret=calls[key]();diff=(time.perf_counter_ns()-start)/1e6
        assert ret==0
        results[key].append(diff)
assert np.array_equal(out,a+b)
medians={key:round(statistics.median(times),4) for key,times in results.items()}
print('R45_QUOTA_BENCH',medians)
(ROOT/'evidence'/'r45'/'benchmark_quota.json').write_text(json.dumps({'median_ms':medians,'samples_ms':results,'cgroup_cpu_max':Path('/sys/fs/cgroup/cpu.max').read_text().strip(),'affinity':len(os.sched_getaffinity(0)), 'host_note':'shared virtual CPU; performance nonportable; 15 interleaved medians'},indent=2)+'\n')
