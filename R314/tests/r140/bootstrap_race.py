#!/usr/bin/env python3
"""Real concurrent cold-cache reconstruction must publish only complete images."""
from pathlib import Path
import argparse,concurrent.futures,hashlib,json,shutil,subprocess,tempfile,threading,time,os
ROOT=Path(__file__).resolve().parents[2]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--rounds',type=int,default=8);ap.add_argument('--workers',type=int,default=16);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r140/bootstrap_race.json');a=ap.parse_args();results=[]
 with tempfile.TemporaryDirectory(prefix='kru-r140-race-') as td:
  d=Path(td)
  # Deterministic in-use permission repair: GNU cp cannot truncate a running
  # executable. Atomic replacement must repair the cached path while the old
  # inode remains safely executable in the already-started process.
  repair=d/'in-use';repair.mkdir()
  for name in ('kru','VERSION','compiler','tools','stdlib','runtime','include'):
   p=ROOT/name
   if p.is_dir():shutil.copytree(p,repair/name)
   else:shutil.copy2(p,repair/name)
  subprocess.run([repair/'kru','bootstrap'],capture_output=True,check=True)
  seed=repair/'build/bootstrap/kru-seed.elf';running=subprocess.Popen([seed,'--exec',d,'waiting.o'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
  try:
   deadline=time.monotonic()+3
   while True:
    try:
     fd=os.open(seed,os.O_WRONLY);os.close(fd)
    except OSError as exc:
     if exc.errno==26:break # ETXTBSY proves the old inode is executing.
     raise
    assert running.poll() is None,'seed exited before probe'
    assert time.monotonic()<deadline,'executing seed inode not observed';time.sleep(.001)
   seed.chmod(0o644)
   p=subprocess.run([repair/'kru','bootstrap'],capture_output=True,timeout=30)
   assert p.returncode==0,('in-use cache repair failed',p.returncode,p.stderr.decode())
   assert seed.stat().st_mode&0o100 and seed.stat().st_ino!=os.stat(f'/proc/{running.pid}/exe').st_ino
  finally:
   running.communicate(input=b'',timeout=5)
  for j in range(a.rounds):
   root=d/str(j);root.mkdir()
   for name in ('kru','VERSION','compiler','tools','stdlib','runtime','include'):
    p=ROOT/name
    if p.is_dir():shutil.copytree(p,root/name)
    else:shutil.copy2(p,root/name)
   (root/'compiler/bootstrap/seed/kru-seed.elf').unlink()
   barrier=threading.Barrier(a.workers)
   def invoke(i):
    out=d/f'object-{j}-{i}.o';barrier.wait();p=subprocess.run([root/'kru','runtime','object','math52',out],capture_output=True,timeout=30)
    return {'worker':i,'status':p.returncode,'stderr':p.stderr.decode(errors='replace'),'digest':hashlib.sha256(out.read_bytes()).hexdigest() if out.exists() else None}
   with concurrent.futures.ThreadPoolExecutor(max_workers=a.workers) as pool:rs=list(pool.map(invoke,range(a.workers)))
   bad=[r for r in rs if r['status']];results.append(dict(round=j,workers=rs));
   if bad:
    a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps({'rounds':results,'failures':bad},indent=2)+'\n');raise AssertionError(('concurrent bootstrap failed',bad))
   assert len({r['digest'] for r in rs})==1,'nondeterministic native object'
 result=dict(in_use_permission_repair='passed',rounds=a.rounds,workers=a.workers,native_object_reconstructions=a.rounds*a.workers,failures=[])
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
