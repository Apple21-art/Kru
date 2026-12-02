#!/usr/bin/env python3
"""Development only: originate caller ledger and assemble handwritten kernels."""
from pathlib import Path
import subprocess as S,json,hashlib
R=Path(__file__).resolve().parents[2];D=R/'build/r147';D.mkdir(parents=True,exist_ok=True)
flags=['-O3','-march=x86-64','-mtune=generic','-fno-ident','-ffreestanding','-fno-builtin','-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fPIC','-DKRU_NATIVE_BASE140','-DKRU_RADIX144','-DKRU_NATIVE_EVAL145','-DKRU_NTT146']
rows=[]
for fam,source in [('math52','toom52.c'),('bigint53','kru_bigint53.c')]:
 p=D/(fam+'-candidate');asm=p.with_suffix('.S');obj=p.with_suffix('.o');so=p.with_suffix('.so')
 S.run(['gcc',*flags,*(['-DKRU_MP52_SUM_PROFILE'] if fam=='math52' else []),'-S',R/'runtime'/fam/source,'-o',asm],check=True)
 asm.write_text(asm.read_text()+'\n'+''.join('.include "runtime/math52/%s.S"\n'%n for n in ['native_base140','radix144','eval145','ntt146'])+'\n.section .note.GNU-stack,"",@progbits\n')
 S.run(['as','--64','--defsym','KRU_NTT146_TEST_EXPORT=1','-I',R,'-o',obj,asm],check=True)
 assert not S.check_output(['nm','-u',obj])
 S.run(['ld','-shared','-o',so,obj],check=True)
 rows.append(dict(family=fam,object_bytes=obj.stat().st_size,sha256=hashlib.sha256(obj.read_bytes()).hexdigest()))
(R/'evidence/r147/candidates.json').write_text(json.dumps(rows,indent=2)+'\n');print(json.dumps(rows,indent=2))
