#!/usr/bin/env python3
"""Review-only staging/frame-bound fault injection; never modifies production."""
from pathlib import Path
import json, subprocess, tempfile
from checker_faults import ROOT,PROGRAM

def main():
 rows=[]
 with tempfile.TemporaryDirectory(prefix='r136-review-checker-') as td:
  d=Path(td);source=d/'probe.kru';machine=d/'probe.mach';source.write_text(PROGRAM)
  subprocess.run([ROOT/'kru','typed-machine',source,machine],check=True,capture_output=True)
  original=(ROOT/'compiler/machine/machine37.S').read_text();needle=' call allocate_stack_slots\n';assert original.count(needle)==1
  faults={
   'incoming_staging_alias':' mov byte ptr [rip+slot_map],1\n',
   'slot_count_below_staging':' mov dword ptr [rip+slot_count],0\n',
   'slot_count_overflow':' mov dword ptr [rip+slot_count],256\n',
   'frame_too_small':' mov dword ptr [rip+frame_bytes],0\n',
   'frame_misaligned':' or dword ptr [rip+frame_bytes],8\n',
   'frame_negative_aligned':' mov dword ptr [rip+frame_bytes],-16\n',
   'frame_excessive_aligned':' mov dword ptr [rip+frame_bytes],0x7ffffff0\n'}
  for name,patch in faults.items():
   asm=d/f'{name}.S';obj=d/f'{name}.o';exe=d/f'{name}.elf'
   asm.write_text(original.replace(needle,needle+patch))
   subprocess.run(['as','--64','-I',ROOT,'-o',obj,asm],check=True,capture_output=True)
   subprocess.run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu','-o',exe,obj],check=True,capture_output=True)
   p=subprocess.run([exe],input=machine.read_bytes(),capture_output=True,timeout=5)
   row=dict(mutant=name,exit=p.returncode,published_bytes=len(p.stdout),diagnostic=p.stderr.decode(errors='replace').strip())
   row['rejected']=p.returncode>0 and not p.stdout and b'allocation' in p.stderr
   rows.append(row)
 result=dict(faults=rows,rejected=sum(r['rejected'] for r in rows),
             scope='checker fault-detection boundaries only; accepted corruptions do not establish a defect in normal allocator output')
 output=ROOT/'evidence/r136/independent_checker.json';output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2))
 if result['rejected']!=len(rows):raise SystemExit(1)
if __name__=='__main__':main()
