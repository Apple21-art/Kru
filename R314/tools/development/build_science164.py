#!/usr/bin/env python3
"""Explicit development-only assembler/freezer for handwritten science164.
Normal builds consume the R0/R2 pinned hexadecimal object images. No C/LLVM
originator, compiler, runtime dependency, registry mutation, or network access.
"""
import hashlib,json,pathlib,struct,subprocess,tempfile
ROOT=pathlib.Path(__file__).resolve().parents[2];D=ROOT/'runtime/science164'
sha=lambda b:hashlib.sha256(b).hexdigest()
with tempfile.TemporaryDirectory() as t:
 obj=pathlib.Path(t)/'science164.o'
 subprocess.run(['as','--64','-o',str(obj),str(D/'kru_science164.S')],check=True)
 subprocess.run(['strip','--strip-unneeded',str(obj)],check=True)
 assert not subprocess.check_output(['nm','-u',str(obj)])
 raw=obj.read_bytes();assert raw[:4]==b'\x7fELF' and struct.unpack_from('<HH',raw,16)==(1,62)
 sections=subprocess.check_output(['size','-A',str(obj)],text=True)
 sizes={p[0]:int(p[1]) for l in sections.splitlines() if len(p:=l.split())==3 and p[0].startswith('.')}
 assert sizes.get('.data',0)==sizes.get('.bss',0)==0
 exports=subprocess.check_output(['nm','-g','--defined-only',str(obj)],text=True).splitlines()
 assert {line.split()[-1] for line in exports}=={'kru_sci164_qr_'+s for s in ['factor','solve','apply','thin_q','solve_many','apply_many']}
 assert len(raw)<16384
 header=b'KRUIMG1\0'+struct.pack('<IIIIII',len(raw)+64,len(raw),1,0,0,0)+struct.pack('<IIIIQQ',0,0,len(raw),4096,0,64)
 paths=[]
 for name,blob in [('libkru_science164.o.hex',raw),('libkru_science164.bundle.hex',header+raw)]:
  path=D/name;path.write_text(''.join(blob[i:i+32].hex(' ')+'\n' for i in range(0,len(blob),32)));paths.append(path)
 row=' '.join(['science164',*[str(p.relative_to(ROOT)) for p in paths],*[sha(p.read_bytes()) for p in paths],sha(raw)])
 manifest={'origin':'handwritten x86-64 SysV/SSE2 assembly; GNU as developer assembler only','assembler':subprocess.check_output(['as','--version'],text=True).splitlines()[0],'assembly_sha256':sha((D/'kru_science164.S').read_bytes()),'header_sha256':sha((ROOT/'include/kru_science164.h').read_bytes()),'object_sha256':sha(raw),'object_bytes':len(raw),'sections':sizes,'exports':exports,'undefined_symbols':[],'static_stack_bytes':568,'maximum_stack_bytes_including_internal_call':576,'registry_row':row}
 (D/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n');print(row);print(json.dumps({'object_bytes':len(raw),'sections':sizes,'exports':len(exports)}))
