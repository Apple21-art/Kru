#!/usr/bin/env python3
"""Reproduce discarded callers from their frozen development assembly; never pins."""
from pathlib import Path
import subprocess,hashlib,json
ROOT=Path(__file__).resolve().parents[2];D=ROOT/'build/r144';D.mkdir(parents=True,exist_ok=True)
rows=[]
for name in ('chains','combined'):
 src=ROOT/f'benchmarks/r144/experiments/{name}.S';obj=D/(name+'.o');so=D/(name+'.so')
 subprocess.run(['as','--64','-I',ROOT,'-o',obj,src],check=True)
 subprocess.run(['ld','-shared','-o',so,obj],check=True)
 rows.append(dict(candidate=name,sha256=hashlib.sha256(obj.read_bytes()).hexdigest(),bytes=obj.stat().st_size))
print(json.dumps(rows))
