#!/usr/bin/env python3
"""Simulated CPU correctness, NOT physical cross-generation performance.
Invoke the backend directly so a guest CLI exec cannot escape into native
host execution. Both compilation and emitted words are tested per model.
"""
from pathlib import Path
import importlib.util,json,os,shutil,struct,subprocess,sys,tempfile,time
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tests/r298'))
from loop_packets import program
MODELS=['qemu64,-avx,-avx2,-bmi1,-bmi2,-popcnt,-abm,-ssse3,-sse4.1,-sse4.2','Conroe','Nehalem','Haswell-noTSX','Opteron_G3,-misalignsse']

def run(args,data=b''):return subprocess.run([str(x) for x in args],input=data,capture_output=True,timeout=30)
def main():
 q=os.environ.get('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')
 if not q:raise RuntimeError('full R299 verification requires qemu-x86_64 or KRU_QEMU_X86_64; quick mode explicitly omits this gate')
 r={'release':'R299','qemu_version':run([q,'--version']).stdout.decode().splitlines()[0],'scope':'new matrix backend/ELF only; simulated CPU models, not physical performance or full-language compatibility','models':{},'compiler_byte_parity_checks':0,'executions':0,'oracle_bytes':0}
 with tempfile.TemporaryDirectory(prefix='kru-r299-qemu-') as td:
  d=Path(td)
  for model in MODELS:
   warnings=set();builds=runs=0
   for tag in (1,2,3,4):
    w=64 if tag in (2,3) else 32;mask=(1<<w)-1;ks=[13,7,17] if w==64 else [13,17,5]
    raw,oracle=program(tag,[mask,1<<(w-1)],-17,370,'xorshift_const',ks+[0xdeadbeef],pressure=16,exit_first=True,step=3)
    src=d/(str(tag)+'.ir');src.write_bytes(raw)
    for stack in (False,True):
     host=d/f'{tag}.{stack}.host';host.unlink(missing_ok=True);p=run([ROOT/'kru','cfg-native',src,host,*(['--stack-only'] if stack else [])]);assert p.returncode==0,p.stderr
     guest=d/f'{tag}.{stack}.guest';guest.unlink(missing_ok=True)
     p=run([q,'-cpu',model,ROOT/'kru-wide180',src,guest,'--cfg-native',*(['--stack-only'] if stack else [])]);assert p.returncode==0,(model,tag,'compile',p.stderr)
     if p.stderr:warnings.add(p.stderr.decode(errors='replace'))
     assert host.read_bytes()==guest.read_bytes(),(model,tag,'backend codegen changed');builds+=1;r['compiler_byte_parity_checks']+=1
     for data in (b'\0'+bytes(range(1,25)),b'\1'+bytes(range(255,230,-1)),b'',b'\xff\0'):
      want=oracle(data);p=run([q,'-cpu',model,guest],data);assert (p.returncode,p.stdout)==want,(model,tag,stack,'execution',p.returncode,p.stdout.hex(),want,p.stderr)
      if p.stderr:warnings.add(p.stderr.decode(errors='replace'))
      runs+=1;r['executions']+=1;r['oracle_bytes']+=len(want[1])
   r['models'][model]={'backend_byte_parity_checks':builds,'exact_state_executions':runs,'qemu_feature_warnings':sorted(warnings),'result':'passed'}
 print(json.dumps(r,indent=2))
if __name__=='__main__':main()
