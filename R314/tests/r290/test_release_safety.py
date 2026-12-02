#!/usr/bin/env python3
"""Offline R290 lock, rollback and executable-publication assertions."""
import hashlib,os,pathlib,subprocess,tempfile
R=pathlib.Path(__file__).resolve().parents[2];T=R/'tools/experimental/r290'
current=(T/'CURRENT').read_bytes()
checks=0
with tempfile.TemporaryDirectory(prefix='kru290-release-') as td:
 d=pathlib.Path(td)
 # Output collision must not overwrite an existing file.
 original=d/'protected.elf';original.write_bytes(b'NOT REPLACEABLE')
 p=subprocess.run(['sh',str(T/'build_source.sh'),str(R/'tests/r290/runtime_gt.kru'),str(original)],capture_output=True)
 assert p.returncode==17 and original.read_bytes()==b'NOT REPLACEABLE';checks+=1
 # Failed translation must not publish a candidate.
 bad=d/'unsupported.kru';bad.write_text('fn main()->i64{var v:i64=2; if getc()+1>3 {v=v+5;}else{v=v+8;}ret v;}')
 out=d/'fail.elf'
 p=subprocess.run(['sh',str(T/'build_source.sh'),str(bad),str(out)],capture_output=True)
 assert p.returncode!=0 and not out.exists();checks+=1
 # Published ELF must be complete and available, using immutable generation.
 out=d/'good.elf'
 p=subprocess.run(['sh',str(T/'build_source.sh'),str(R/'tests/r290/runtime_gt.kru'),str(out)],capture_output=True)
 assert p.returncode==0 and out.stat().st_size>500;checks+=1
 for b,expected in [(b'\x00',10),(b'\x01',7)]:
  p=subprocess.run([str(out)],input=b,capture_output=True)
  assert p.returncode==0 and int.from_bytes(p.stdout,'little')==expected;checks+=1
 # Force assembler failure; installed generation pointer remains unchanged.
 fake=d/'bin';fake.mkdir();assembler=fake/'as';assembler.write_text('#!/bin/sh\nexit 23\n');assembler.chmod(0o755)
 env=os.environ.copy();env['PATH']=str(fake)+os.pathsep+env['PATH']
 p=subprocess.run(['sh',str(T/'rebuild.sh')],env=env,capture_output=True)
 assert p.returncode==23 and (T/'CURRENT').read_bytes()==current;checks+=1
 # A writer lock held in a DIFFERENT process makes rebuild fail with 75.
 # This also confirms it leaves the current published generation unchanged.
 script='exec 9>"$1"; flock -x 9; touch "$2"; sleep 3'
 marker=d/'locked'
 hold=subprocess.Popen(['sh','-c',script,'_',str(R/'.kru-build.lock'),str(marker)])
 try:
  for _ in range(100):
   if marker.exists():break
   import time;time.sleep(.01)
  assert marker.exists()
  p=subprocess.run(['sh',str(T/'rebuild.sh')],capture_output=True,timeout=4)
  assert p.returncode==75 and (T/'CURRENT').read_bytes()==current;checks+=1
 finally:
  hold.terminate();hold.wait(timeout=4)
 assert (T/'CURRENT').read_bytes()==current;checks+=1
 print('R290 release safety:',checks,'checks passed')
