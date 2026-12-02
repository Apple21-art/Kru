#!/usr/bin/env python3
"""Developer-only compiler wrapper: generates auditable native AMD64 assembly.
Never used by ./kru math51-object; normal builds reproduce frozen machine bytes.
"""
from pathlib import Path
import sys,subprocess
root=Path(__file__).resolve().parents[2]
src=Path(sys.argv[1]); out=Path(sys.argv[2]); threshold=int(sys.argv[3]) if len(sys.argv)>3 else 16
assert 8<=threshold<=256
source=src.read_text().replace('#define THRESHOLD 16u',f'#define THRESHOLD {threshold}u')
source=source.replace('if(n>THRESHOLD) {','if(n>THRESHOLD) {')
tmp=out.with_suffix('.tmp.c');tmp.write_text(source)
try:
 subprocess.run(['cc','-O3','-fPIC','-ffreestanding','-fno-builtin','-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fno-tree-vectorize','-fvisibility=hidden','-S','-masm=intel','-o',str(out),str(tmp)],check=True)
finally:tmp.unlink(missing_ok=True)
s=out.read_text()
# Fast small-width dispatch to unchanged original fully checked schoolbook ASM.
s=s.replace('kru_mp51_mul:\n', 'kru_mp51_mul:\n\tcmp rcx, 32\n\tja .Lmp51_large\n\tjmp kru_mp51_schoolbook\n.Lmp51_large:\n',1)
orig=(root/'runtime/math50/kru_mp50.S').read_text()
macro=orig[orig.index('.macro check3 factor'):orig.index('.endm',orig.index('.macro check3 factor'))+len('.endm')]
part=orig[orig.index('.globl kru_mp50_mul'):orig.index('.size kru_mp50_mul,.-kru_mp50_mul')+len('.size kru_mp50_mul,.-kru_mp50_mul')]
part=part.replace('kru_mp50_mul','kru_mp51_schoolbook')
s+='\n.section .text\n/* First-party R50 fast schoolbook path for small widths. */\n'+macro+'\n'+part+'\n'
out.write_text(s)
