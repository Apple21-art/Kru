#!/usr/bin/env python3
"""R262/R263 end-to-end paired IR32 lowering latency and artifact size.
Set KRU_R262_REFERENCE to the untouched R262 `kru-wide180` executable.
No C/LLVM/Python is required by either native compiler or generated program.
"""
import os,statistics,struct,subprocess,tempfile,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
from sys import path as sys_path
sys_path.insert(0,str(ROOT/'tests/r263'))
from test_native_encoding import rec,packet
REFERENCE=os.environ.get('KRU_R262_REFERENCE')
if not REFERENCE: raise SystemExit('Set KRU_R262_REFERENCE=/path/to/original/R262/kru-wide180')
OLD=Path(REFERENCE); NEW=ROOT/'kru-wide180'

def execute(command,src,dest):
    dest.unlink(missing_ok=True)
    t=time.perf_counter_ns()
    p=subprocess.run([str(command),str(src),str(dest),'--wide-native'],capture_output=True,input=b'',timeout=30)
    duration=(time.perf_counter_ns()-t)/1e6
    if p.returncode:raise RuntimeError((p.returncode,p.stderr[-300:]))
    return duration, dest.read_bytes()

def main():
    cases=[]
    for rid in (0,16,255):
        for n in (1000,12000):
            registers=[1]*(rid+2)
            operations=[rec(1,rid,imm=0),rec(1,rid+1,imm=1)]
            operations.extend([rec(2,rid,rid,rid+1)]*n)
            operations.append(rec(6,d=rid))
            cases.append((f'add_r{rid}_{n}',packet(operations,registers)))
    with tempfile.TemporaryDirectory(prefix='kru-r263-bench-') as tmp:
        d=Path(tmp)
        for name,src in cases:
            inp=d/'input.krir32';inp.write_bytes(src)
            t0=[];t1=[];x=y=None
            for i in range(25):
                pair=(OLD,NEW) if i%2 else (NEW,OLD)
                for target in pair:
                    t,blob=execute(target,inp,d/('new.elf' if target==NEW else 'old.elf'))
                    if target==NEW:t1.append(t);y=blob
                    else:t0.append(t);x=blob
            assert x is not None and y is not None
            assert subprocess.run([d/'old.elf'],capture_output=True).returncode==subprocess.run([d/'new.elf'],capture_output=True).returncode
            print(f'{name:15} R262={statistics.median(t0[5:]):.3f} ms R263={statistics.median(t1[5:]):.3f} ms size={len(x)}->{len(y)} ({(len(x)-len(y))*100/len(x):.1f}% smaller)')
if __name__=='__main__':main()
