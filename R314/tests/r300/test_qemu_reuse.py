#!/usr/bin/env python3
"""Direct guest compiler and operand-overlap execution on baseline CPU models."""
from pathlib import Path
import importlib.util,json,os,shutil,sys,tempfile
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tests/r300'))
from test_operand_reuse import program,m
s=importlib.util.spec_from_file_location('q299',ROOT/'tests/r299/test_qemu_compat.py');q299=importlib.util.module_from_spec(s);s.loader.exec_module(q299)
def main():
 q=os.environ.get('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64');assert q,'full verification needs qemu-x86_64'
 r={'release':'R300','scope':'changed scalar allocator/emitter only; emulated integer models, not physical performance/full-language compatibility','models':{},'compiler_byte_parity_checks':0,'executions':0,'oracle_bytes':0}
 with tempfile.TemporaryDirectory(prefix='kru-r300-qemu-') as td:
  d=Path(td)
  for cpu in q299.MODELS:
   builds=runs=0
   for tag in (1,4,2,3):
    w=64 if tag in (2,3) else 32;mask=(1<<w)-1
    for op in (3,27 if w==64 else 20,29 if w==64 else 22):
     raw,oracle=program(tag,op,[((mask^127)|1),1<<(w-1)],True,0)
     src=d/f'{tag}.{op}.ir';src.write_bytes(raw)
     for stack in (False,True):
      host=d/'host';guest=d/'guest';host.unlink(missing_ok=True);guest.unlink(missing_ok=True);flags=['--stack-only'] if stack else []
      p=q299.run([ROOT/'kru','cfg-native',src,host,*flags]);assert p.returncode==0,p.stderr
      p=q299.run([q,'-cpu',cpu,ROOT/'kru-wide180',src,guest,'--cfg-native',*flags]);assert p.returncode==0 and not p.stderr,(cpu,p.stderr)
      assert host.read_bytes()==guest.read_bytes(),(cpu,tag,op,'compiler parity');r['compiler_byte_parity_checks']+=1;builds+=1
      for inp in (b'\0',b'\1',b'\xff',b''):
       want=oracle(inp);p=q299.run([q,'-cpu',cpu,guest],inp);assert (p.returncode,p.stdout)==want and not p.stderr,(cpu,tag,op,inp,p.stderr)
       r['executions']+=1;runs+=1;r['oracle_bytes']+=len(want[1])
   r['models'][cpu]={'backend_byte_parity_checks':builds,'exact_state_executions':runs,'result':'passed'}
 print(json.dumps(r,indent=2))
if __name__=='__main__':main()
