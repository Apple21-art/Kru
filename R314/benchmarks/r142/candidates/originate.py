#!/usr/bin/env python3
"""Reproduce private candidates with development GNU as/ld; never changes runtime pins."""
from pathlib import Path
import hashlib,subprocess,sys
ROOT=Path(__file__).resolve().parents[3]
out=Path(sys.argv[1]).resolve();out.mkdir(parents=True,exist_ok=True)
for kind in ('first','revised'):
 source=(ROOT/'runtime/bigint53/kru_bigint53.S').read_text().replace('runtime/math52/native_base140.S',f'benchmarks/r142/candidates/{kind}-leaf.S')
 p=out/(kind+'.S');p.write_text(source);obj=out/(kind+'.o');so=out/(kind+'.so')
 subprocess.run(['as','--64','-I',ROOT,'-o',obj,p],check=True)
 assert obj.read_bytes()==(ROOT/f'benchmarks/r142/candidates/{kind}-bigint.o').read_bytes(),kind
 subprocess.run(['ld','-shared','-o',so,obj],check=True)
 assert not subprocess.check_output(['nm','-u',obj])
 print(kind,len(obj.read_bytes()),hashlib.sha256(obj.read_bytes()).hexdigest())
