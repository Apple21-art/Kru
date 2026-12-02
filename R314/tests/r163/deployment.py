#!/usr/bin/env python3
from pathlib import Path
import hashlib,importlib.util,json,os,struct,subprocess as S,tempfile
R=Path(__file__).resolve().parents[2]
def run(cmd,**kw):
 p=S.run([str(x) for x in cmd],capture_output=True,timeout=90,**kw);assert p.returncode==0,(cmd,p.returncode,p.stderr[-2500:]);return p.stdout
def main():
 sp=importlib.util.spec_from_file_location('deploy163',R/'tools/development/deploy163.py');m=importlib.util.module_from_spec(sp);sp.loader.exec_module(m)
 with tempfile.TemporaryDirectory(prefix='deploy163-') as td:
  d=Path(td);a=d/'one';b=d/'two';z1=d/'one.zip';z2=d/'two.zip';manifest=m.create(a,z1);m.create(b,z2);assert z1.read_bytes()==z2.read_bytes()
  for row in manifest['files']:assert hashlib.sha256((a/row['path']).read_bytes()).hexdigest()==row['sha256']
  run([a/'kru','bootstrap'])
  for mode in ['fast-build','build','object','typed-hir','typed-ssa','typed-fnir','typed-machine']:
   src=R/'examples/showcase/20_library_composition.kru';out=d/('installed-'+mode);ref=d/('reference-'+mode)
   run([a/'kru',mode,src,out]);run([R/'kru',mode,src,ref]);assert out.read_bytes()==ref.read_bytes()
   if mode in ['fast-build','build']:run([out])
  names=run([a/'kru','runtime','list']).decode().splitlines()
  for name in names:
   out=d/(name+'.o');ref=d/(name+'.ref.o');run([a/'kru','runtime','object',name,out]);run([R/'kru','runtime','object',name,ref]);assert out.read_bytes()==ref.read_bytes()
  va=d/'a.bin';vb=d/'b.bin';va.write_bytes(struct.pack('<4d',1,2,3,4));vb.write_bytes(struct.pack('<4d',5,6,7,8))
  for command in ['numeric41','numeric']:
   out=d/(command+'.bin');run([a/'kru',command,'f64-add',va,vb,out]);assert out.read_bytes()==struct.pack('<4d',6,8,10,12)
  out=d/'all67';run([a/'kru','fast-build',R/'runtime/pack163/provider.kru',out]);run([out])
  small=R/'examples/showcase/01_mixed_integers.kru';run([a/'kru','fast-build',small,d/'nohost'],env=dict(os.environ,PATH='/nonexistent'));run([d/'nohost'])
  run([a/'kru','fast-build',small,d/'unfused'],env=dict(os.environ,KRU_FUSED='0'));run([d/'unfused'])
  (a/'compiler/prebuilt/kru-fused74.elf').unlink();run([a/'kru','fast-build',small,d/'repaired']);run([d/'repaired'])
  victim=a/'compiler/frontend/source37.bundle.hex';victim.write_bytes(victim.read_bytes()+b'\n');out=d/'preserved';out.write_bytes(b'preserved')
  p=S.run([a/'kru','fast-build',small,out],capture_output=True,timeout=30);assert p.returncode!=0 and out.read_bytes()==b'preserved'
  try:m.inventory(a)
  except ValueError:pass
  else:raise AssertionError('corrupted package accepted')
  result=dict(status='PASS',content_bytes=manifest['content_bytes'],files=len(manifest['files']),archive_bytes=z1.stat().st_size,runtime_objects=len(names),checks=['deterministic archive','manifest','bootstrap fixed point','IR+imports+source parity','all runtime objects','numeric native paths','all67','no host compiler','unfused','missing image repair','tamper fail atomic'])
  (R/'docs/evidence/r163/deployment.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
