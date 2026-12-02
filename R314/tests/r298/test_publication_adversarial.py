#!/usr/bin/env python3
"""Deterministic publication races AFTER the initial destination check,
kill-before-commit, distinct racing producers, all CFG/audit output modes,
umask, symlinks and resource-limited partial writes. Host-only fault injection.
"""
from pathlib import Path
import concurrent.futures,json,os,resource,signal,subprocess,tempfile,time
ROOT=Path(__file__).resolve().parents[2]
MODES={'cfg-native':'--cfg-native','emit-cfg-ssa':'--cfg-ssa','emit-cfg-alloc':'--cfg-alloc','emit-cfg-loops':'--cfg-loops'}
C={'assertions':0,'postcheck_races':0,'aborts':0,'distinct_publisher_rounds':0,'resource_failures':0,'path_cases':0}

def check(c,why):
 C['assertions']+=1
 if not c:raise AssertionError(why)

def run(args,**kwargs):return subprocess.run([str(x) for x in args],capture_output=True,timeout=10,**kwargs)

def main():
 start=time.perf_counter()
 with tempfile.TemporaryDirectory(prefix='kru-r298-publication-') as td:
  d=Path(td);src=d/'source.kru';src.write_text('fn main()->i32{var x:i32=7;var i:i32=0;while i<17{x=x*3+7;i=i+3;}ret x;}')
  if os.environ.get('KRU_TEST_MATRIX_PUBLICATION')=='1':src.write_text('fn main()->i32{var x:u32=7;for i in 0..257{x=x^(x<<13);x=x^(x>>17);x=x^(x<<5);}ret 19;}')
  if os.environ.get('KRU_TEST_MODULE_PUBLICATION')=='1':src.write_text((ROOT/'tests/r303/recursive.kru').read_text())
  if os.environ.get('KRU_TEST_INLINE_PUBLICATION')=='1':src.write_bytes((ROOT/'tests/r304/inline_smoke.kru').read_bytes())
  if os.environ.get('KRU_TEST_PACKED_PUBLICATION')=='1':
   import sys
   sys.path.insert(0,str(ROOT/'tests/r305'))
   from test_capacity import shape
   src.write_bytes(shape(1024,64))
  if os.environ.get('KRU_TEST_LEAF_PUBLICATION')=='1':src.write_bytes((ROOT/'tests/r306/affine_leaf.kru').read_bytes())
  if os.environ.get('KRU_TEST_LOOKUP_PUBLICATION')=='1':src.write_bytes((ROOT/'tests/r308/loop.kru').read_bytes())
  if os.environ.get('KRU_TEST_RECURRENCE_PUBLICATION')=='1':src.write_bytes((ROOT/'tests/r307/recurrence.kru').read_bytes())
  obj=d/'stop.o';stop=d/'stop'
  p=run(['as','--64','--defsym','C294_TEST_STOP_BEFORE_COMMIT=1','-I',ROOT,'-o',obj,ROOT/'compiler/machine/wide179.S']);check(p.returncode==0,p.stderr)
  p=run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',stop,obj]);check(p.returncode==0,p.stderr)
  for mode,opt in MODES.items():
   expected=d/(mode+'.expected');p=run([ROOT/'kru',mode,src,expected]);check(p.returncode==0,(mode,p.stderr));blob=expected.read_bytes()
   for kind in ('regular','symlink','dangling','directory','abort'):
    out=d/(mode+'.'+kind);p=subprocess.Popen([str(stop),str(src),str(out),opt],stdout=subprocess.PIPE,stderr=subprocess.PIPE)
    try:
     pid,status=os.waitpid(p.pid,os.WUNTRACED);check(os.WIFSTOPPED(status),(mode,kind,'commit stop missing'))
     check(not os.path.lexists(out),(mode,kind,'visible before commit'))
     if kind=='abort':os.kill(p.pid,signal.SIGKILL)
     else:
      if kind=='regular':out.write_bytes(b'COMPETITOR WON')
      elif kind=='symlink':out.symlink_to(expected)
      elif kind=='dangling':out.symlink_to(d/'absent')
      else:out.mkdir()
      os.kill(p.pid,signal.SIGCONT)
     stdout,stderr=p.communicate(timeout=5)
     check(p.returncode!=0,(mode,kind,'overwrite succeeded'))
     if kind=='regular':check(out.read_bytes()==b'COMPETITOR WON','regular target replaced')
     elif kind in ('symlink','dangling'):check(out.is_symlink(),'symlink replaced')
     elif kind=='directory':check(out.is_dir(),'directory replaced')
     else:check(not os.path.lexists(out),'aborted output visible');C['aborts']+=1
     check(expected.read_bytes()==blob,'symlink referent modified')
     C['postcheck_races']+=kind!='abort'
    finally:
     if p.poll() is None:p.kill();p.communicate(timeout=3)
   for mask in (0,0o022,0o077,0o777):
    out=d/(mode+'.umask'+str(mask));p=run([ROOT/'kru',mode,src,out],umask=mask)
    check(p.returncode==0,(mode,'umask compile',p.stderr));want=(0o755 if mode=='cfg-native' else 0o644)&~mask
    check(out.stat().st_mode&0o777==want,(mode,'umask',mask))
    out.chmod(0o600);check(out.read_bytes()==blob,(mode,'umask bytes'))
   # Paths are argv bytes, including spaces/UTF-8 and NAME_MAX filenames.
   oddsrc=d/'source with spaces-λ.kru'
   if not oddsrc.exists():oddsrc.write_bytes(src.read_bytes())
   for name in [mode+' spaces-λ.out',mode+' newline\n.out',mode+'x'*(255-len(mode))]:
    out=d/name;p=run([ROOT/'kru',mode,oddsrc,out]);check(p.returncode==0,(mode,'path',p.stderr));check(out.read_bytes()==blob,(mode,'path bytes'));C['path_cases']+=1
   badname=mode+'x'*(256-len(mode));p=run([ROOT/'kru',mode,src,d/badname]);check(p.returncode>0 and badname not in os.listdir(d),(mode,'NAME_MAX+1 publication'));C['path_cases']+=1
   out=d/'missing-parent'/(mode+'.out');p=run([ROOT/'kru',mode,src,out]);check(p.returncode>0 and not out.exists(),(mode,'missing parent'));C['path_cases']+=1
   # Distinct sources, distinct valid outputs; observe the complete winner.
   sources=[];valid=set()
   for i in range(12):
    s=d/(mode+str(i)+'.kru');s.write_text(f'fn main()->i32{{var x:i32={i+1};var n:i32=0;while n<{i+7}{{x=x*3+{i+2};n=n+2;}}ret x;}}');sources.append(s)
    if os.environ.get('KRU_TEST_MODULE_PUBLICATION')=='1':s.write_text(f'fn calc(x:i32)->i32{{ret x*{i+2};}}fn main()->i32{{ret calc({i+1});}}')
    if os.environ.get('KRU_TEST_INLINE_PUBLICATION')=='1':s.write_text(f'fn calc(x:i32)->i32{{ret x*{i+2};}}fn main()->i32{{var x:i32={i+1};for j in 0..5{{x=calc(x);}}ret x;}}')
    if os.environ.get('KRU_TEST_PACKED_PUBLICATION')=='1':s.write_bytes(shape(1012+i,40+i,marker=i+1))
    if os.environ.get('KRU_TEST_LEAF_PUBLICATION')=='1':s.write_bytes(src.read_bytes().replace(b'257',str(240+i).encode()))
    if os.environ.get('KRU_TEST_RECURRENCE_PUBLICATION')=='1':s.write_bytes(src.read_bytes().replace(b'3*sequence',str(i+2).encode()+b'*sequence'))
    out=d/(mode+str(i)+'.good');p=run([ROOT/'kru',mode,s,out]);check(p.returncode==0,(mode,'candidate',i,p.stderr));valid.add(out.read_bytes())
   out=d/(mode+'.race')
   with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
    fs=[pool.submit(run,[ROOT/'kru',mode,s,out]) for s in sources]
    while any(not f.done() for f in fs):
     if out.exists():check(out.read_bytes() in valid,(mode,'partial or foreign output'))
    rs=[f.result() for f in fs]
   check(sum(r.returncode==0 for r in rs)==1,(mode,'publisher winner count'))
   check(out.read_bytes() in valid,(mode,'wrong winning output'));C['distinct_publisher_rounds']+=1
   # Force a short anonymous-file write then SIGXFSZ before commit.
   byte_limit=min(64,len(blob)-1)
   assert byte_limit>0
   def small_file_limit():
    resource.setrlimit(resource.RLIMIT_CORE,(0,0));resource.setrlimit(resource.RLIMIT_FSIZE,(byte_limit,byte_limit))
   out=d/(mode+'.limited');p=run([ROOT/'kru-wide180',src,out,opt],preexec_fn=small_file_limit)
   check(p.returncode!=0 and not os.path.lexists(out),(mode,'partial write published'));C['resource_failures']+=1
  check(not any(d.glob('.kru-*')),'named scratch file leaked')
 print(json.dumps({'release':'R298','publication':C,'elapsed_seconds':round(time.perf_counter()-start,3)},indent=2))
if __name__=='__main__':main()
