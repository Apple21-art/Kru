#!/usr/bin/env python3
"""R244 allocator parity against immediate R243 predecessor, runtime vs R219.
The historical R236->R235 debug ELF assertion already fails on R243 and
cannot be reported as a passing R244 gate.
"""
from pathlib import Path
import sys,tempfile
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests'))
from r236_allocator_compat import source,compile_,run
NEW=ROOT/'kru-wide180'
PREV=ROOT/'tests/r244/r243-reference'
R219=ROOT/'tests/r220/r219-reference'

def main():
    with tempfile.TemporaryDirectory(prefix='kru-r244-alloc-') as td:
        t=Path(td); n=0
        for seed in (0,7,14,22):
            src=t/'test.kru';src.write_text(source(seed))
            for flags in ((),('--debug',),('--baseline',),('--debug','--baseline')):
                a=t/'new.elf';b=t/'prev.elf';c=t/'r219.elf'
                for path in (a,b,c):path.unlink(missing_ok=True)
                compile_(NEW,src,a,flags)
                compile_(PREV,src,b,flags)
                compile_(R219,src,c,flags)
                assert a.read_bytes()==b.read_bytes(),(seed,flags,'R243 exact-output mismatch')
                assert run(a)==run(b)==run(c),(seed,flags,'R219 runtime mismatch')
                n+=1
        print(f'PASS {n} byte-exact R243 allocator pairs and {n} R219 runtime parity pairs')
if __name__=='__main__':main()
