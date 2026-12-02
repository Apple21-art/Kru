#!/usr/bin/env python3
"""R284 writer isolation, immutable versioned four-executable publication gates."""
import fcntl
import hashlib
import os
import subprocess
import tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
BUILDER=ROOT/'tools/development/rebuild_r284.sh'
P='''struct P{x:i32,y:i32}
fn f(n:i32)->P{var a:i32=2;if n>0{a=9;}ret P{x:a,y:a+1};}
fn main()->i32{let p:=f(1);ret p.x+p.y;}
'''
CHECKS=0

def check(x,why):
 global CHECKS
 CHECKS+=1
 if not x:raise AssertionError(why)

def run(*args,env=None):
 return subprocess.run([str(x) for x in args],cwd=ROOT,capture_output=True,timeout=90,env=env)

def pinned_state():
 def fp(path):
  p=ROOT/path
  return 'link:'+str(p.readlink()) if p.is_symlink() else hashlib.sha256(p.read_bytes()).hexdigest()
 return tuple(fp(x) for x in ('kru','kru-wide180','compiler/machine/wide180.sha256'))

def check_septet(which):
 name=which.name
 check(name.startswith('r284-'),('wrong generation',name))
 for binary in ('kru','kru-wide180','kru-phi-copies','kru-phi-edge-lower','kru-phi-machine','kru-phi-cfg-link','kru-ssa-machine'):
  check((which/binary).is_file(),('missing generation binary',binary))
 checks=run('sha256sum','-c','RELEASE.SHA256SUMS') if False else subprocess.run(['sha256sum','-c','RELEASE.SHA256SUMS'],cwd=which,capture_output=True)
 check(checks.returncode==0,'generation image hash mismatch')

def program(cli,lower,machine,linker,ssa):
 with tempfile.TemporaryDirectory(prefix='kru-r284-publisher-') as td:
  td=Path(td);src=td/'src.kru';exe=td/'out.elf';src.write_text(P)
  p=run(cli,'ssa-edge-native',src,exe)
  check(p.returncode==0 and p.stdout.startswith(b'KSED280!'),('native SSA edge compile failure',p.stderr[-200:]))
  result=run(exe)
  check(result.returncode==19,('program result',result.returncode))
  q=run(lower,'0') if False else subprocess.run([str(lower),'0'],input=p.stdout,capture_output=True,timeout=15)
  check(q.returncode==0 and q.stdout.startswith(b'KPMV279!'),'native edge lowering failed')
  m=subprocess.run([str(machine),'0'],input=p.stdout,capture_output=True,timeout=15)
  check(m.returncode==0 and m.stdout.startswith(b'KMCF282!'),'native Machine PHI block failed')
  false=subprocess.run([str(machine),'1'],input=p.stdout,capture_output=True,timeout=15)
  check(false.returncode==0 and false.stdout.startswith(b'KMCF282!'),'false Machine PHI block failed')
  truep=td/'true.kmcf'; falsep=td/'false.kmcf'; manifest=td/'source.ksed'
  truep.write_bytes(m.stdout);falsep.write_bytes(false.stdout);manifest.write_bytes(p.stdout)
  fix=subprocess.run(['perl',str(ROOT/'tools/development/r283_cfg_fixture.pl'),manifest,truep,falsep,td/'cfg'],capture_output=True,timeout=15)
  check(fix.returncode==0,('CFG smoke fixture missing',fix.stderr[-300:]))
  results=[]
  for decision,want in ((0,222),(1,111)):
   packet=(td/f'cfg.{decision}.kcfg').read_bytes()
   code=subprocess.run([str(linker)],input=packet,capture_output=True,timeout=15)
   check(code.returncode==0 and code.stdout[:4]==b'\x7fELF','linker rejected CFG')
   exe=td/f'linked{decision}.elf';exe.write_bytes(code.stdout);exe.chmod(0o700)
   result=run(exe)
   check(result.returncode==0 and result.stdout==want.to_bytes(8,'little'),('CFG executed wrong branch',decision))
   results.append(code.stdout)
  # Independently test new arithmetic/PHI Machine blocks using the *same*
  # verified source and predecessor layout as the inherited CFG smoke.
  ssa_fixture=subprocess.run(['perl',str(ROOT/'tools/development/r284_ssa_fixture.pl'),manifest,td/'cfg',td/'ssa'],capture_output=True,timeout=15)
  check(ssa_fixture.returncode==0,('SSA fixture generation',ssa_fixture.stderr[-300:]))
  for decision,want in ((0,222),(1,111)):
   code=subprocess.run([str(ssa)],input=(td/f'ssa.{decision}.kcfg').read_bytes(),capture_output=True,timeout=15)
   check(code.returncode==0 and code.stdout[:4]==b'\x7fELF','SSA Machine rejected CFG')
   exe=td/f'ssa{decision}.elf';exe.write_bytes(code.stdout);exe.chmod(0o700)
   result=run(exe)
   check(result.returncode==0 and result.stdout==want.to_bytes(8,'little'),('wrong SSA Machine branch',decision))
   results.append(code.stdout)
  return p.stdout,q.stdout,m.stdout,*results

def main():
 old_pin=pinned_state()
 original=(ROOT/'.kru-current').readlink()
 original_dir=ROOT/original
 check_septet(original_dir)
 baseline=program(original_dir/'kru',original_dir/'kru-phi-edge-lower',original_dir/'kru-phi-machine',original_dir/'kru-phi-cfg-link',original_dir/'kru-ssa-machine')
 env=dict(os.environ,KRU_R284_FAIL_BEFORE_POINTER='1')
 p=run('sh',BUILDER,env=env)
 check(p.returncode==77,('pre-commit rollback wrong',p.returncode,p.stderr[-300:]))
 check((ROOT/'.kru-current').readlink()==original,'rollback switched pointer')
 check(pinned_state()==old_pin,'rollback changed root image or pin')
 with (ROOT/'.kru-build.lock').open('a+b') as lock:
  fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
  p=run('sh',BUILDER)
  check(p.returncode==75,'concurrent writer not blocked')
 p=run('sh',BUILDER,'--functions','512')
 check(p.returncode==0,('version switch failed',p.returncode,p.stderr[-300:]))
 other=(ROOT/'.kru-current').readlink()
 check(other!=original,'different profile reused image')
 check_septet(ROOT/other)
 check(program(ROOT/other/'kru',ROOT/other/'kru-phi-edge-lower',ROOT/other/'kru-phi-machine',ROOT/other/'kru-phi-cfg-link',ROOT/other/'kru-ssa-machine')==baseline,'cross-generation PHI schedule changed')
 check(program(original_dir/'kru',original_dir/'kru-phi-edge-lower',original_dir/'kru-phi-machine',original_dir/'kru-phi-cfg-link',original_dir/'kru-ssa-machine')==baseline,'old readers lost pinned generation')
 check(pinned_state()==old_pin,'generation switch rewrote root or pin')
 env=dict(os.environ,KRU_R284_FAIL_AFTER_POINTER='1')
 p=run('sh',BUILDER,env=env)
 check(p.returncode==78,'post-pointer injected exit not observed')
 check((ROOT/'.kru-current').readlink()==original,'post-pointer generation not restored')
 check(program(ROOT/'.kru-current/kru',ROOT/'.kru-current/kru-phi-edge-lower',ROOT/'.kru-current/kru-phi-machine',ROOT/'.kru-current/kru-phi-cfg-link',ROOT/'.kru-current/kru-ssa-machine')==baseline,'restored generation changed behavior')
 check(pinned_state()==old_pin,'post-pointer exit rewrote root or pin')
 print('R284 versioned septet publication:',CHECKS,'assertions passed')

if __name__=='__main__':main()
