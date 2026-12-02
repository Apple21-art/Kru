#!/usr/bin/env python3
"""Private development candidates, never edits/pins production files."""
from pathlib import Path
import subprocess,json,hashlib
ROOT=Path(__file__).resolve().parents[2];D=ROOT/'build/r144';D.mkdir(parents=True,exist_ok=True)
s=(ROOT/'benchmarks/r144/experiments/baseline.S').read_text();rows=[]
variants={'baseline':s,'diff-children':s.replace('call\tkaratsuba_sum.part.0','call\tkaratsuba_diff')}
for key,text in variants.items():
 src=D/(key+'.S');obj=D/(key+'.o');so=D/(key+'.so');src.write_text(text)
 subprocess.run(['as','--64','-I',ROOT,'-o',obj,src],check=True);subprocess.run(['ld','-shared','-o',so,obj],check=True)
 rows.append(dict(variant=key,replaced_calls=text.count('call\tkaratsuba_diff')-s.count('call\tkaratsuba_diff'),object_sha256=hashlib.sha256(obj.read_bytes()).hexdigest(),object_bytes=obj.stat().st_size))
(ROOT/'evidence/r144/candidates.json').write_text(json.dumps(rows,indent=2)+'\n')
