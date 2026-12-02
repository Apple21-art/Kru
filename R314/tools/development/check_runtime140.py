#!/usr/bin/env python3
"""Development-only byte reproduction; never called by normal Kru commands.
Requires GCC13.3-compatible output and GNU as/nm. Does not update release pins.
"""
from pathlib import Path
import hashlib,json,re,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
FLAGS=['-O3','-march=x86-64','-mtune=generic','-fno-ident','-ffreestanding','-fno-builtin','-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fPIC','-DKRU_RADIX144','-DKRU_NATIVE_EVAL145','-DKRU_NTT146','-DKRU_NATIVE_SUBMUL148']
rows=[]
with tempfile.TemporaryDirectory(prefix='kru-r140-reproduce-') as td:
 d=Path(td)
 for folder,name,source in [('math52','kru_mp52','toom52.c'),('bigint53','kru_bigint53','kru_bigint53.c')]:
  flags=FLAGS+(['-DKRU_MP52_SUM_PROFILE'] if folder=='math52' else ['-DKRU_NATIVE_DIV155'])+['-DKRU_NATIVE_BASE140'];s=d/(name+'.S');o=d/(name+'.o')
  subprocess.run(['gcc',*flags,'-S',ROOT/'runtime'/folder/source,'-o',s],check=True)
  text=s.read_text()+'\n.include "runtime/math52/native_base140.S"\n.include "runtime/math52/radix144.S"\n.include "runtime/math52/eval145.S"\n.include "runtime/math52/ntt146.S"\n.section .note.GNU-stack,"",@progbits\n' + ('\n.include "runtime/bigint53/submul148.S"\n.include "runtime/bigint53/submul157.S"\n.include "runtime/bigint53/div155.S"\n' if folder=='bigint53' else '')
  # GCC inline-asm #APP line comments embed the checkout path. These are
  # comments, not assembler directives; retain every opcode/directive and
  # line number. Complete object-byte equality is still checked below.
  def canonical_comments(value):
   return re.sub(r'(?m)^(# [0-9]+ )"[^"\n]*"( [12])$',r'\1"<source>"\2',value)
  assert canonical_comments(text)==canonical_comments((ROOT/'runtime'/folder/(name+'.S')).read_text()),(folder,'C-to-assembly differs beyond path comments; check compiler version/flags')
  subprocess.run(['as','--64','-I',ROOT,'-o',o,ROOT/'runtime'/folder/(name+'.S')],check=True)
  if folder=='bigint53': subprocess.run(['strip','--strip-unneeded',o],check=True)
  filename='libkru_mp52' if folder=='math52' else 'libkru_bigint53';image=bytes.fromhex((ROOT/'runtime'/folder/(filename+'.o.hex')).read_text());bundle=bytes.fromhex((ROOT/'runtime'/folder/(filename+'.bundle.hex')).read_text())
  assert o.read_bytes()==image==bundle[64:],folder
  assert not subprocess.check_output(['nm','-u',o]),folder
  rows.append(dict(family=folder,bytes=len(image),sha256=hashlib.sha256(image).hexdigest(),c_to_assembly_exact_except_path_comments=True,assembly_to_image_exact=True,no_imports=True))
print(json.dumps(dict(compiler=subprocess.check_output(['gcc','--version'],text=True).splitlines()[0],profiles=rows)))
