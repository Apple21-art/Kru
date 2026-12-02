"""Check native streaming updates and concatenation against zlib and exact arithmetic."""
import argparse
from collections import Counter
import ctypes
import ctypes.util
import json
import os
from pathlib import Path
import random
import shutil
import subprocess
import tempfile
import zlib
from test_arrays import CLI, MODELS, check

PRIME = 65521


def main():
    ap=argparse.ArgumentParser();ap.add_argument("--qemu",action="store_true");opt=ap.parse_args()
    guest=(os.getenv("KRU_QEMU_X86_64") or shutil.which("qemu-x86_64")) if opt.qemu else None
    if opt.qemu and not guest:ap.error("qemu-x86_64 required")
    rng=random.Random(31432); c=Counter(); batches=[]
    def case(expr,answer):
        batches.append(f"assert_equal({expr},{answer}u32);")
    for start in [0,1,0xffffffff,0xfff0fff0,0xffff0000,0x0000ffff]+[rng.getrandbits(32) for _ in range(24)]:
        for octet in [0,1,127,254,255,256,0xffffffff,rng.getrandbits(32)]:
            answer=zlib.adler32(bytes([octet & 255]),start)
            case(f"a::update_byte({start}u32^d,{octet}u32)",answer)
            c["byte_updates"]+=1
    for n in [0,1,2,3,31,32,255,256,5552,5553,65520,65521,65522,131042]:
        data=rng.randbytes(n);answer=zlib.adler32(data)
        for split in sorted({0,min(n,1),n//2,max(0,n-1),n}):
            l,r=zlib.adler32(data[:split]),zlib.adler32(data[split:])
            case(f"a::combine({l}u32^d,{r}u32,{n-split}u64)",answer)
            c["real_chunk_splits"]+=1
    # For huge lengths, use independently computed literal-repeat checksums.
    # Weighted character sums can be calculated exactly without storing the bytes.
    lib=ctypes.CDLL(ctypes.util.find_library("z") or "libz.so.1")
    combine=lib.adler32_combine64
    combine.argtypes=(ctypes.c_ulong,ctypes.c_ulong,ctypes.c_int64);combine.restype=ctypes.c_ulong
    for n in sorted({0,1,65520,65521,65522,(1<<64)-1,*[v for b in range(1,64) for v in [(1<<b)-1,1<<b,(1<<b)+1]]}):
        prefix=rng.randbytes(31);l=zlib.adler32(prefix);x=rng.randrange(256)
        t=x*n*(n+1)//2
        r=((n+t)%PRIME)<<16 | ((1+x*n)%PRIME)
        a0,b0=l&65535,l>>16
        want=((b0+n*a0+t)%PRIME)<<16 | ((a0+x*n)%PRIME)
        if n<(1<<63):
            assert combine(l,r,n)==want
            c["zlib_combine64_crosschecks"]+=1
        case(f"a::combine({l}u32^d,{r}u32,{n}u64)",want)
        c["synthetic_length_cases"]+=1
    with tempfile.TemporaryDirectory() as tmp:
        w=Path(tmp);src=w/"adler.kru";out=w/"check"
        for first in range(0,len(batches),10):
            src.write_text("use std::bytes::adler32 as a;\npub fn main(n:i32)->i32{let d:=cast<u32>(n-1);\n"+"\n".join(batches[first:first+10])+"\nret 19;}\n")
            for mode in ("--speed","--compact"):
                p=subprocess.run([CLI,"build",mode,src,out],capture_output=True,timeout=20)
                check(p,0)
                check(subprocess.run([out],capture_output=True,timeout=5),19)
                if guest and first in (0,10*((len(batches)-1)//10)):
                    for cpu in MODELS:
                        check(subprocess.run([guest,"-cpu",cpu,out],capture_output=True,timeout=10),19)
                        c["guest_batches"]+=1
                out.unlink()
                c["native_batches"]+=1
    print(json.dumps(c,indent=2))

if __name__=="__main__":
    main()
