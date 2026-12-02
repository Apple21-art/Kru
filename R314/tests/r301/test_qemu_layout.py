#!/usr/bin/env python3
"""Emulate the actual backend and layout outputs, including effects/traps."""
from pathlib import Path
import importlib.util,json,os,shutil,sys,tempfile
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tests/r301'))
from test_layout import packet,multi_entry
s=importlib.util.spec_from_file_location('q299',ROOT/'tests/r299/test_qemu_compat.py');q299=importlib.util.module_from_spec(s);s.loader.exec_module(q299)
def main():
 q=os.environ.get('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64');assert q,'full checks require qemu-x86_64'
 r={'release':'R301','scope':'scalar layout backend and generated ELF; simulated models, not physical performance/full-language coverage','models':{},'compiler_byte_parity_checks':0,'executions':0,'oracle_bytes':0}
 with tempfile.TemporaryDirectory(prefix='kru-r301-qemu-') as td:
  d=Path(td)
  for cpu in q299.MODELS:
   builds=runs=0
   for tag in (1,4,2,3):
    for shape in ('simple','counter_diamond','diamond','effect','trap','multi'):
     for n in (0,9):
      raw,oracle=multi_entry(tag,n) if shape=='multi' else packet(tag,n,shape,7)
      src=d/'input.ir';src.write_bytes(raw)
      for stack in (False,True):
       host=d/'host';guest=d/'guest';host.unlink(missing_ok=True);guest.unlink(missing_ok=True);flags=['--stack-only'] if stack else []
       p=q299.run([ROOT/'kru','cfg-native',src,host,*flags]);assert p.returncode==0,p.stderr
       p=q299.run([q,'-cpu',cpu,ROOT/'kru-wide180',src,guest,'--cfg-native',*flags]);assert p.returncode==0 and not p.stderr,(cpu,p.stderr)
       assert guest.read_bytes()==host.read_bytes(),(cpu,tag,shape,n,'compiler parity');r['compiler_byte_parity_checks']+=1;builds+=1
       for inp in (b'\0'*33,bytes(range(1,34)),b'\xff'*33,b''):
        want=oracle(inp);p=q299.run([q,'-cpu',cpu,guest],inp);assert (p.returncode,p.stdout)==want and not p.stderr,(cpu,tag,shape,n,stack,inp.hex(),p.returncode,p.stdout.hex(),want,p.stderr)
        r['executions']+=1;runs+=1;r['oracle_bytes']+=len(want[1])
   r['models'][cpu]={'backend_byte_parity_checks':builds,'exact_state_executions':runs,'result':'passed'}
 print(json.dumps(r,indent=2))
if __name__=='__main__':main()
