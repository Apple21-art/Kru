#!/usr/bin/env python3
"""Direct guest compiler plus exact-word multiply selection on baseline CPUs."""
from pathlib import Path
import importlib.util,json,os,shutil,sys,tempfile
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tests/r302'))
from test_const_multiply import packet,choice
s=importlib.util.spec_from_file_location('q299',ROOT/'tests/r299/test_qemu_compat.py');q299=importlib.util.module_from_spec(s);s.loader.exec_module(q299)
def main():
 q=os.environ.get('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64');assert q,'full checks require qemu-x86_64'
 r={'release':'R302','scope':'scalar constant multiplication backend/ELF only; simulated CPU models, not physical performance or full-language compatibility','models':{},'compiler_byte_parity_checks':0,'executions':0,'oracle_bytes':0}
 with tempfile.TemporaryDirectory(prefix='kru-r302-qemu-') as td:
  d=Path(td)
  for cpu in q299.MODELS:
   builds=runs=0;families=set()
   for tag in (1,4,2,3):
    w=64 if tag in (2,3) else 32;mask=(1<<w)-1
    constants=[0,1,mask,2,3,5,9,33,31,1<<(w-1),(1<<(w-1))+1,(1<<(w-1))-1,(-256)&mask,(-128)&mask,6,0xdeadbeef12345678&mask]
    for j,c in enumerate(constants):
     raw,oracle,_=packet(tag,c,[0,5,16][j%3],bool(j%2),bool(j%3));families.add(choice(c,w)[0]);src=d/'input.ir';src.write_bytes(raw)
     for stack in (False,True):
      host=d/'host';guest=d/'guest';host.unlink(missing_ok=True);guest.unlink(missing_ok=True);flags=['--stack-only'] if stack else []
      p=q299.run([ROOT/'kru','cfg-native',src,host,*flags]);assert p.returncode==0 and p.stdout==b'',p.stderr
      p=q299.run([q,'-cpu',cpu,ROOT/'kru-wide180',src,guest,'--cfg-native',*flags]);assert p.returncode==0 and p.stdout==b'' and not p.stderr,(cpu,p.stderr)
      assert guest.read_bytes()==host.read_bytes(),(cpu,tag,c,'compiler byte parity');r['compiler_byte_parity_checks']+=1;builds+=1
      for inp in (b'\0'*33,bytes(range(1,34)),b'\xff'*33,b''):
       want=oracle(inp);p=q299.run([q,'-cpu',cpu,guest],inp);assert (p.returncode,p.stdout)==want and not p.stderr,(cpu,tag,c,stack,inp.hex(),p.returncode,p.stdout.hex(),want,p.stderr)
       r['executions']+=1;runs+=1;r['oracle_bytes']+=len(want[1])
   assert families==set(range(9)),families
   r['models'][cpu]={'backend_byte_parity_checks':builds,'exact_state_executions':runs,'selection_families':sorted(families),'result':'passed'}
 print(json.dumps(r,indent=2))
if __name__=='__main__':main()
