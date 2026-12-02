#!/usr/bin/env python3
"""Development-only private native image build; does not change release pins."""
from pathlib import Path
import subprocess
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'build/r164-wide'
def build():
 OUT.mkdir(parents=True,exist_ok=True)
 for name,folder in [('source37','frontend'),('ssa37','ssa'),('machine37','machine')]:
  obj=OUT/(name+'.o');exe=OUT/(name+'.elf')
  subprocess.run(['as','--64','-I',str(ROOT),'-o',str(obj),str(ROOT/'compiler'/folder/(name+'.S'))],check=True)
  subprocess.run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu','-o',str(exe),str(obj)],check=True)
 parts={'front':'compiler/frontend/source37.S','ssa':'compiler/ssa/ssa37.S','machine':'compiler/machine/machine37.S'}
 for name,rel in parts.items():
  source=(ROOT/rel).read_text().replace('.global _start',f'.global kru_{name}_start',1).replace('_start:',f'kru_{name}_start:',1).replace(' syscall\n',' call kru_stage_syscall\n')
  if name=='ssa':
   source='.set KRU_FUSED_ONEPASS,1\n'+source
   source=source.replace('.section .bss\n','.section .bss.kru_ssa,"aw",@nobits\n.balign 4096\n.global kru_ssa_reset_begin\nkru_ssa_reset_begin:\n',1)
   source+='\n.section .bss.kru_ssa,"aw",@nobits\n.balign 4096\n.global kru_ssa_reset_end\nkru_ssa_reset_end:\n'
  path=OUT/(name+'.S');path.write_text(source)
  subprocess.run(['as','--64','-I',str(ROOT),'-o',str(OUT/(name+'.o')),str(path)],check=True)
 subprocess.run(['as','--64','-o',str(OUT/'driver.o'),str(ROOT/'compiler/fused/driver.S')],check=True)
 subprocess.run(['ld','-s','-z','noexecstack','-o',str(OUT/'fused.elf'),*[str(OUT/(n+'.o')) for n in ('driver','front','ssa','machine')]],check=True)
 return OUT
if __name__=='__main__':print(build())
