#!/usr/bin/env python3
"""Exercise syscall-only bootstrap/runtime support, including all pinned objects.
Development test; Python never participates in the production command path.
"""
from pathlib import Path
import argparse,concurrent.futures,hashlib,itertools,json,os,shutil,subprocess,tempfile,time
ROOT=Path(__file__).resolve().parents[2]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main():
 a=argparse.ArgumentParser();a.add_argument('--cli',type=Path,default=ROOT/'kru');a.add_argument('--observer',type=Path);a.add_argument('--report',type=Path,default=ROOT/'docs/evidence/r165/native-support/report.json');args=a.parse_args()
 args.cli=args.cli.resolve();started=time.time();checks=[];run_ids=itertools.count();env=dict(os.environ,PATH='/nonexistent')
 td=Path(tempfile.mkdtemp(prefix='kru-native-support165-'));kit=td/'kit with spaces';kit.mkdir()
 manifest=json.loads((ROOT/'compiler/native_driver/support165.json').read_text())
 for row in manifest['files']:
  src=ROOT/row['path'];dst=kit/row['path'];dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dst)
 shutil.copy2(args.cli,kit/'kru');(kit/'kru').chmod(0o755)
 # A private driver may precede the release originator. Its test fixture gets
 # independently hashed R0 witnesses; final release qualification uses the
 # checked-in native165.pins created by the release originator instead.
 image=(kit/'kru').read_bytes();parts=[];nd=kit/'compiler/native_driver';nd.mkdir(exist_ok=True,parents=True)
 for i,pos in enumerate(range(0,len(image),32768)):
  p=nd/f'driver75.part{i}.hex';b=image[pos:pos+32768];p.write_text('# native support test driver bytes\n'+' '.join(f'{x:02x}' for x in b)+'\n');parts.append(sha(p))
 (nd/'native165.pins').write_text('native75_digest='+hashlib.sha256(image).hexdigest()+'\n'+''.join(f'native75_part{i}_digest={v}\n' for i,v in enumerate(parts)))
 def run(*argv,expected=0):
  command=[str(kit/'kru'),*map(str,argv)]
  if args.observer:
   log=td/f'exec-{next(run_ids)}.json';command=[str(args.observer.resolve()),str(log),str(kit),'--',*command]
  r=subprocess.run(command,env=env,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=30)
  assert r.returncode==expected,(argv,r.returncode,expected,r.stdout.decode(errors='replace'),r.stderr.decode(errors='replace'))
  return r
 def ok(name,**data):checks.append({'name':name,'passed':True,**data})
 rows=[line.split() for line in (kit/'runtime/objects.tsv').read_text().splitlines() if line and not line.startswith('#')]
 assert run('runtime','list').stdout.decode().splitlines()==[r[0] for r in rows];ok('registry-list')
 for name,im,bun,ih,bh,oh in rows:
  output=td/(name+'.o');run('runtime','object',name,output);assert sha(output)==oh;assert output.stat().st_mode&0o777==0o644
  alias=td/(name+'-alias.o');run(name+'-object',alias);assert sha(alias)==oh;ok('runtime-'+name,sha256=oh)
 alias=td/'numeric-alias.o';run('numeric-object',alias);assert sha(alias)==rows[1][5];ok('numeric-object-alias')
 for argv in [('runtime',),('runtime','list','extra'),('runtime','object','missing',td/'bad'),('seed-build',),('image-build',)]:run(*argv,expected=2)
 ok('argument-and-name-errors')
 out=td/'out';out.write_bytes(b'preserved')
 for row_index in (0,len(rows)-1):
  name,im,bun,*_=rows[row_index]
  for rel in (im,bun):
   p=kit/rel;original=p.read_bytes();p.write_bytes(original+b'00\n');run('runtime','object',name,out,expected=78);assert out.read_bytes()==b'preserved';p.write_bytes(original)
 ok('image-and-bundle-pin-fail-atomic')
 registry=kit/'runtime/objects.tsv';original=registry.read_bytes();registry.write_bytes(original+b'# tampered\n');run('runtime','list',expected=78);registry.write_bytes(original);ok('registry-pin')
 for target in (td/'directory',td/'symlink',td/'hardlink'):
  if target.name=='directory':target.mkdir()
  elif target.name=='symlink':target.symlink_to(out)
  else:os.link(out,target)
  run('runtime','object','numeric41',target,expected=3);assert out.read_bytes()==b'preserved'
 (td/'hardlink').unlink();ok('directory-symlink-hardlink-output-rejection')
 for rel in rows[0][1:3]:
  p=kit/rel;before=p.read_bytes();run('runtime','object','numeric41',p,expected=3);assert p.read_bytes()==before
 ok('runtime-source-output-alias-rejection')
 symin=td/'inputlink';symin.symlink_to(kit/rows[0][1]);run('seed-build',symin,out,expected=3);assert out.read_bytes()==b'preserved';ok('symlink-input-rejection')
 literal=td/'literal.hex';literal.write_text('7f 45 4c 46\n');run('seed-build',literal,td/'literal.bin');assert (td/'literal.bin').read_bytes()==b'\x7fELF';ok('seed-build')
 run('image-build',kit/rows[0][2],td/'image.o');assert sha(td/'image.o')==rows[0][5];ok('image-build')
 bad=td/'bad.hex';bad.write_text('xx\n');run('seed-build',bad,out,expected=78);assert out.read_bytes()==b'preserved';ok('bad-native-input-fail-atomic')
 run('bootstrap');ok('R0-R1-R2-R3-fixedpoint-and-self-CLI-proof')
 for rel in ('compiler/native_driver/native165.pins','compiler/native_driver/driver75.part0.hex'):
  p=kit/rel;before=p.read_bytes();p.write_bytes(before+b'x\n');run('native-bootstrap',expected=78);p.write_bytes(before)
 ok('native-CLI-metadata-and-part-integrity')
 for p in (kit/'build/bootstrap').glob('*.elf'):p.write_bytes(b'corrupt regular cache')
 run('native-bootstrap')
 for row in manifest['files']:
  if row['mode']==0o755:
   p=kit/'build/bootstrap'/Path(row['path']).name
   # Bootstrap seed/image names already share the cache basename.
   if p.exists():assert sha(p)==row['sha256']
 ok('corrupt-cache-repair')
 for row in manifest['files']:
  if row['mode']==0o755:(kit/row['path']).unlink()
 shutil.rmtree(kit/'build')
 run('bootstrap')
 for row in manifest['files']:
  if row['mode']==0o755:assert sha(kit/row['path'])==row['sha256']
 ok('all-missing-release-images-and-seed-native-recovery')
 target=kit/'compiler/prebuilt/kru-source37.elf';original=target.read_bytes();target.write_bytes(b'corrupt release');run('native-bootstrap',expected=78);assert target.read_bytes()==b'corrupt release';target.write_bytes(original);ok('present-release-mismatch-fail-closed')
 target=kit/'compiler/prebuilt/kru-source37.elf';saved=td/'saved-source';shutil.copy2(target,saved);target.unlink();target.symlink_to(saved);run('native-bootstrap',expected=78);target.unlink();shutil.copy2(saved,target);ok('pinned-image-symlink-fail-closed')
 def parallel(i):
  p=td/'concurrent.o';run('runtime','object','science164',p);return p
 with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:list(pool.map(parallel,range(8)))
 assert sha(td/'concurrent.o')==rows[-1][5];ok('concurrent-atomic-object-publication')
 leftovers=list(kit.rglob('.kru-native-*'))+list(td.glob('.kru-native-*'));assert not leftovers,leftovers;ok('temporary-directories-cleaned')
 observer_summary=None
 if args.observer:
  logs=[json.loads(p.read_text()) for p in sorted(td.glob('exec-*.json'))]
  observer_summary={'commands':len(logs),'execs':sum(r['events'] for r in logs),'denied':sum(r['denied'] for r in logs),'all_elf':all(e['elf'] and e['allowed'] for r in logs for e in r['execs'])}
  assert observer_summary['denied']==0 and observer_summary['all_elf']
  args.report.parent.mkdir(parents=True,exist_ok=True)
  (args.report.parent/'exec-events.json').write_text(json.dumps(logs,indent=2)+'\n')
 report={'passed':True,'checks':checks,'groups':len(checks),'seconds':round(time.time()-started,3),'path':'/nonexistent','observer':str(args.observer) if args.observer else None,'fixture':str(kit),'observer_summary':observer_summary}
 args.report.parent.mkdir(parents=True,exist_ok=True);args.report.write_text(json.dumps(report,indent=2)+'\n');print(json.dumps({k:v for k,v in report.items() if k!='checks'},indent=2))
if __name__=='__main__':main()
