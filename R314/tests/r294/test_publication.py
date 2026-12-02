#!/usr/bin/env python3
"""Atomic anonymous-inode publication, no-clobber races and abort behavior."""
from pathlib import Path
import concurrent.futures,json,os,shutil,signal,subprocess,tempfile,time
ROOT=Path(__file__).resolve().parents[2];CLI=ROOT/'kru';checks=0

def check(c,m='assertion'):
 global checks;checks+=1
 if not c:raise AssertionError(m)

def run(src,out,mode='cfg-native',**kw):
 return subprocess.run([str(CLI),mode,str(src),str(out)],capture_output=True,timeout=10,**kw)

with tempfile.TemporaryDirectory(prefix='kru-r294-publish-') as td:
 d=Path(td);src=d/'source.kru';src.write_text('fn main()->i32{var x:i32=3;for i in 0..5{x=x+i;}ret x;}')
 good=d/'good.elf';check(run(src,good).returncode==0);expected=good.read_bytes()
 target=d/'race.elf'
 with concurrent.futures.ThreadPoolExecutor(max_workers=24) as pool:
  fs=[pool.submit(run,src,target) for _ in range(24)]
  while any(not f.done() for f in fs):
   if target.exists():check(target.read_bytes()==expected,'partially visible target')
  rs=[f.result() for f in fs]
 check(sum(r.returncode==0 for r in rs)==1,'multiple publishers won')
 check(target.read_bytes()==expected)
 check(run(src,target).returncode!=0 and target.read_bytes()==expected)
 for label in ['sentinel','link','dangling','directory']:
  out=d/label
  if label=='sentinel':out.write_bytes(b'KEEP')
  elif label=='link':out.symlink_to(good)
  elif label=='dangling':out.symlink_to(d/'missing')
  else:out.mkdir()
  check(run(src,out).returncode!=0,label)
 check((d/'sentinel').read_bytes()==b'KEEP')
 check((d/'dangling').is_symlink() and not (d/'missing').exists())
 check(good.read_bytes()==expected)
 for mode,perm in [('cfg-native',0o700),('emit-cfg-ssa',0o600)]:
  out=d/(mode+'.private');r=run(src,out,mode,umask=0o077)
  check(r.returncode==0 and out.stat().st_mode&0o777==perm,'umask')
 # Direct packet structural validation must reject flags in either order.
 backend=ROOT/'kru-wide180'
 for flags in [('--cfg-native','--debug'),('--debug','--cfg-native'),('--cfg-ssa','--baseline'),('--cfg-native','--cfg-ssa')]:
  out=d/'flag.elf';r=subprocess.run([str(backend),str(src),str(out),*flags],capture_output=True)
  check(r.returncode!=0 and not out.exists(),('ignored option',flags))
 # Test-only native fault injection; production images do not define these.
 for flag in ['C294_TEST_STOP_BEFORE_COMMIT','C294_TEST_PROC_LINK']:
  obj=d/(flag+'.o');exe=d/flag
  subprocess.run(['as','--64','--defsym',flag+'=1','-I',str(ROOT),'-o',str(obj),str(ROOT/'compiler/machine/wide179.S')],check=True,cwd=ROOT)
  subprocess.run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',str(exe),str(obj)],check=True)
  out=d/(flag+'.elf')
  p=subprocess.Popen([str(exe),str(src),str(out),'--cfg-native'],stdout=subprocess.PIPE,stderr=subprocess.PIPE)
  if flag.endswith('COMMIT'):
   pid,status=os.waitpid(p.pid,os.WUNTRACED)
   check(os.WIFSTOPPED(status),'native commit barrier not observed')
   check(not out.exists(),'visible before atomic commit')
   os.kill(p.pid,signal.SIGKILL);p.communicate(timeout=3)
   check(not out.exists(),'abort left visible output')
  else:
   p.communicate(timeout=3);check(p.returncode==0,'procfd link route')
   check(out.read_bytes()==expected,'procfd publication bytes')
 abort='native SIGSTOP precommit barrier, then SIGKILL: no visible output'
 check(not list(d.glob('.kru-*')),'named temp artifact')
 print(json.dumps({'release':'R294','publication_checks':checks,'writers':24,'abort_test':abort},indent=2))
