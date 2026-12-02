#!/usr/bin/env python3
"""Development-only fault injection into allocator outputs, not executable code.
The altered stage is never pinned/shipped; valid IR must fail closed before ELF.
"""
from pathlib import Path
import argparse,json,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
PROGRAM='''fn f(x:u64)->u64{let a0:=x^1u64;let a1:=x^2u64;let a2:=x^3u64;let a3:=x^4u64;let a4:=x^5u64;let a5:=x^6u64;let a6:=x^7u64;let a7:=x^8u64;let a8:=x^9u64;let a9:=x^10u64;let a10:=x^11u64;let a11:=x^12u64;ret a0+a1+a2+a3+a4+a5+a6+a7+a8+a9+a10+a11}pub fn main()->i32{ret cast<i32>(f(0u64))-78}'''
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path);a=ap.parse_args();rows=[]
 with tempfile.TemporaryDirectory(prefix='kru-r136-fault-') as td:
  d=Path(td);src=d/'case.kru';wire=d/'case.mach';src.write_text(PROGRAM)
  p=subprocess.run([ROOT/'kru','typed-machine',src,wire],capture_output=True);assert p.returncode==0,p.stderr
  original=(ROOT/'compiler/machine/machine37.S').read_text();needle=' call allocate_stack_slots\n';assert original.count(needle)==1
  # Corrupt outputs *after* the allocator completes, before its validator.
  mutations={'all_colors_alias':' lea rdi,[rip+colors]\n xor eax,eax\n mov ecx,256\n rep stosb\n',
             'all_slots_alias':' lea rdi,[rip+slot_map]\n xor eax,eax\n mov ecx,256\n rep stosb\n',
             'spill_conflict_in_range':' lea rdi,[rip+slot_map]\n mov eax,1\n mov ecx,256\n rep stosb\n mov byte ptr [rip+slot_map],0\n',
             'invalid_color':' lea rdi,[rip+colors]\n mov eax,5\n mov ecx,256\n rep stosb\n'}
  for name,patch in mutations.items():
   asm=d/(name+'.S');obj=d/(name+'.o');exe=d/(name+'.elf');asm.write_text(original.replace(needle,needle+patch))
   subprocess.run(['as','--64','-I',ROOT,'-o',obj,asm],capture_output=True,check=True)
   subprocess.run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu','-o',exe,obj],capture_output=True,check=True)
   p=subprocess.run([exe],input=wire.read_bytes(),capture_output=True,timeout=5)
   assert p.returncode>0 and not p.stdout and b'allocation' in p.stderr,(name,p.returncode,len(p.stdout),p.stderr)
   rows.append({'mutant':name,'exit':p.returncode,'published_bytes':len(p.stdout),'diagnostic':p.stderr.decode().strip()})
 result={'mutants_rejected':len(rows),'results':rows,'failures':[],'scope':'faults in native coloring/spill tables; not a symbolic dataflow proof'}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result))
if __name__=='__main__':main()
