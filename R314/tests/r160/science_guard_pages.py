#!/usr/bin/env python3
"""Exact-size read/write spans end at PROT_NONE pages for every science export.

Test-only libc mmap/mprotect is not a native science runtime dependency.
"""
import argparse
import ctypes as C
import os
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
import test_science as t

COUNTS={
    'lu':{0:4,2:4,4:2,6:6},
    'lu_solve':{0:4,1:2,3:2,4:2,6:2},
    'cholesky':{0:4,2:4,4:4},
    'cholesky_solve':{0:4,2:2,3:2,5:2},
    'triangular_solve':{0:4,2:2,6:2,8:2},
    'tridiagonal_solve':{0:1,1:2,2:1,4:2,5:2,7:4},
    'csr_matvec':{0:3,1:3,2:3,6:2,7:2,9:2},
    'csr_tmatvec':{0:3,1:3,2:3,6:2,7:2,9:4},
    'fft_twiddles':{1:4},
    'fft':{0:4,2:2,5:4},
    'convolve':{0:2,2:2,4:3,6:3},
    'sum':{0:2,2:1},'dot':{0:2,1:2,3:1},'norm2':{0:2,2:1},
    'moments':{0:2,2:4},'covariance':{0:2,1:2,3:5},
    'moments_merge':{0:4,2:4,4:4},'covariance_merge':{0:5,2:5,4:5},
    'axpy':{1:2,2:2,4:2,6:2},'gemv':{0:4,3:2,4:2,6:2},
    'gemm':{0:4,1:4,5:4,7:4},
}

libc=C.CDLL(None,use_errno=True)
libc.mmap.argtypes=[C.c_void_p,C.c_size_t,C.c_int,C.c_int,C.c_int,C.c_long]
libc.mmap.restype=C.c_void_p
libc.mprotect.argtypes=[C.c_void_p,C.c_size_t,C.c_int]
libc.munmap.argtypes=[C.c_void_p,C.c_size_t]
PAGE=os.sysconf('SC_PAGE_SIZE')

class Protected:
    def __init__(self,initial,writable,at_end):
        self.base=libc.mmap(None,3*PAGE,3,0x22,-1,0)
        assert self.base not in [None,C.c_void_p(-1).value],C.get_errno()
        self.address=self.base+2*PAGE-len(initial) if at_end else self.base+PAGE
        C.memmove(self.address,initial,len(initial))
        self.size=len(initial)
        assert libc.mprotect(self.base,PAGE,0)==0
        assert libc.mprotect(self.base+2*PAGE,PAGE,0)==0
        if not writable:assert libc.mprotect(self.base+PAGE,PAGE,1)==0
    def close(self):assert libc.munmap(self.base,3*PAGE)==0

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--library');opts=parser.parse_args()
    t.LIB=t.load_library(opts.library);case=t.Science()
    for at_end in [False,True]:
        for name,counts in COUNTS.items():
            args,inputs,outputs,caps,wi,first=case.contract_case(name)
            writable={op for op,_ in outputs}
            if wi is not None:writable.add(wi)
            allocations={}
            for i,n in counts.items():
                memory=Protected(C.string_at(args[i],8*n),i in writable,at_end)
                allocations[i]=memory
                args[i]=C.cast(C.c_void_p(memory.address),t.ARGS[name][i])
            status=t.f(name,*args)
            assert status==0,(name,status,at_end)
            for memory in allocations.values():memory.close()
    print('science160 protected-page exact-capacity checks PASS: 21 exports x 2 edges')

if __name__=='__main__':main()
