#!/usr/bin/env python3
"""Explicit developer origination; normal Kru reconstruction does not invoke GCC/as.
Maintained caller/reference ledgers regenerate the Toom phase layout and query;
the new point evaluator is handwritten eval145.S. Existing native_base140.S and
radix144.S remain. GCC/as are development origination tools, never normal builds.
"""
from pathlib import Path
import subprocess,hashlib,tempfile
ROOT=Path(__file__).resolve().parents[2]
FLAGS=['-O3','-march=x86-64','-mtune=generic','-fno-ident','-ffreestanding','-fno-builtin','-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fPIC','-DKRU_NATIVE_BASE140','-DKRU_RADIX144','-DKRU_NATIVE_EVAL145','-DKRU_NTT146','-DKRU_NATIVE_SUBMUL148']
with tempfile.TemporaryDirectory() as td:
 for folder,name,source in [('bigint53','kru_bigint53','kru_bigint53.c')]:
  asm=ROOT/'runtime'/folder/(name+'.S');flags=FLAGS+['-DKRU_NATIVE_DIV155']
  subprocess.run(['gcc',*flags,'-S',ROOT/'runtime'/folder/source,'-o',asm],check=True)
  asm.write_text(asm.read_text()+'\n.include "runtime/math52/native_base140.S"\n.include "runtime/math52/radix144.S"\n.include "runtime/math52/eval145.S"\n.include "runtime/math52/ntt146.S"\n.section .note.GNU-stack,"",@progbits\n' + ('\n.include "runtime/bigint53/submul148.S"\n.include "runtime/bigint53/submul157.S"\n.include "runtime/bigint53/div155.S"\n' if folder=='bigint53' else ''))
  obj=Path(td)/(name+'.o');subprocess.run(['as','--64','-I',ROOT,'-o',obj,asm],check=True)
  subprocess.run(['strip','--strip-unneeded',obj],check=True)
  assert not subprocess.check_output(['nm','-u',obj])
  subprocess.run(['python3',ROOT/'runtime'/folder/'development_images.py',obj],check=True)
 p=ROOT/'runtime/objects.tsv';lines=[]
 for line in p.read_text().splitlines():
  a=line.split()
  if a and a[0] in ('math52','bigint53'):
   a[3]=hashlib.sha256((ROOT/a[1]).read_bytes()).hexdigest();a[4]=hashlib.sha256((ROOT/a[2]).read_bytes()).hexdigest();a[5]=hashlib.sha256(bytes.fromhex((ROOT/a[1]).read_text())).hexdigest();line=' '.join(a)
  lines.append(line)
 p.write_text('\n'.join(lines)+'\n')
