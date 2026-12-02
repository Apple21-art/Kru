#!/usr/bin/env python3
"""Explicit development candidates only. Never modifies images or pins."""
from pathlib import Path
import subprocess,hashlib,json
ROOT=Path(__file__).resolve().parents[2];D=ROOT/'build/r145';D.mkdir(parents=True,exist_ok=True)
BASE=ROOT.parent/'Kru-R144'
flags=['-O3','-march=x86-64','-mtune=generic','-fno-ident','-ffreestanding','-fno-builtin','-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fPIC','-DKRU_NATIVE_BASE140','-DKRU_RADIX144','-DKRU_NATIVE_EVAL145']
rows=[]
for family,name,source in [('math52','kru_mp52','toom52.c'),('bigint53','kru_bigint53','kru_bigint53.c')]:
 baseline=D/(family+'-baseline.o');subprocess.run([BASE/'kru',family+'-object',baseline],cwd=BASE,capture_output=True,check=True)
 subprocess.run(['ld','-shared','-o',baseline.with_suffix('.so'),baseline],check=True)
 asm=D/(family+'-candidate.S');obj=asm.with_suffix('.o');so=asm.with_suffix('.so')
 subprocess.run(['gcc',*flags,*(['-DKRU_MP52_SUM_PROFILE'] if family=='math52' else []),'-S',ROOT/'runtime'/family/source,'-o',asm],check=True)
 asm.write_text(asm.read_text()+'\n.include "runtime/math52/native_base140.S"\n.include "runtime/math52/radix144.S"\n.include "runtime/math52/eval145.S"\n.section .note.GNU-stack,"",@progbits\n')
 subprocess.run(['as','--64','-I',ROOT,'-o',obj,asm],check=True)
 assert not subprocess.check_output(['nm','-u',obj])
 subprocess.run(['ld','-shared','-o',so,obj],check=True)
 rows.append(dict(family=family,bytes=obj.stat().st_size,sha256=hashlib.sha256(obj.read_bytes()).hexdigest(),baseline_bytes=baseline.stat().st_size))
print(json.dumps(rows,indent=2));(ROOT/'evidence/r145/candidates.json').write_text(json.dumps(rows,indent=2)+'\n')
