#!/usr/bin/env python3
"""Clean-extract, verify, rebuild thirteen images and execute the complete gate.
Usage: audit_r312.py ARCHIVE.zip NEW_EMPTY_PARENT AUDIT.json [--full]
"""
from pathlib import Path,PurePosixPath
import hashlib,json,os,re,stat,subprocess,sys,zipfile

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()

def main():
 archive=Path(sys.argv[1]).resolve();dest=Path(sys.argv[2]).resolve();report=Path(sys.argv[3]).resolve();full='--full' in sys.argv[4:]
 if dest.exists():raise SystemExit('clean destination must not exist')
 dest.mkdir(parents=True)
 with zipfile.ZipFile(archive) as z:
  assert z.testzip() is None
  for i in z.infolist():
   rel=PurePosixPath(i.filename)
   if rel.is_absolute() or '..' in rel.parts:raise ValueError('unsafe archive member')
   p=dest/rel;p.parent.mkdir(parents=True,exist_ok=True);mode=i.external_attr>>16
   if stat.S_ISLNK(mode):p.symlink_to(os.fsdecode(z.read(i)))
   elif i.is_dir():p.mkdir(exist_ok=True);p.chmod(mode&0o777)
   else:p.write_bytes(z.read(i));p.chmod(mode&0o777)
 roots=list(dest.iterdir());assert len(roots)==1 and roots[0].is_dir();root=roots[0]
 for d,ds,fs in os.walk(root,followlinks=False):
  for n in ds+fs:
   p=Path(d)/n
   if p.is_symlink():assert p.resolve().is_relative_to(root),'escaping link'
 env=os.environ.copy();env['PYTHONDONTWRITEBYTECODE']='1'
 report.with_suffix('.log').write_text('')
 def run(args,timeout=1200):
  print('$ '+' '.join(args),flush=True)
  with report.with_suffix('.log').open('a') as log:
   log.write('$ '+' '.join(args)+'\n');log.flush()
   p=subprocess.run(args,cwd=root,env=env,stdout=log,stderr=subprocess.STDOUT,timeout=timeout)
  if p.returncode:raise RuntimeError((args,p.returncode,str(report.with_suffix('.log'))))
 run([sys.executable,'tools/development/verify_tree.py'])
 names=['kru','kru-wide180','kru-phi-copies','kru-phi-edge-lower','kru-phi-machine','kru-phi-cfg-link','kru-ssa-machine','kru-stdlib-resolver','kru-source','kru-fused','kru-ssa','kru-machine','kru-link']
 generation=(root/'.kru-current').resolve();before={n:sha(generation/n) for n in names}
 run(['sh','tools/development/rebuild_r312.sh'])
 aftergen=(root/'.kru-current').resolve();after={n:sha(aftergen/n) for n in names}
 assert before==after and generation.name==aftergen.name,'nonreproducible native rebuild'
 run(['sh','tools/development/run_r312_checks.sh','--full' if full else '--quick'])
 run([sys.executable,'tools/development/verify_tree.py'])
 meta=json.loads((root/'KIT.json').read_text())
 summary=report.with_suffix('.log').read_text()
 verified=re.findall(r'^Verified (\d+) manifest files and (\d+) native pin/inventory references\.$',summary,re.M)
 hashes=len((root/'SHA256SUMS').read_text().splitlines())
 assert len(verified)>=2 and all(int(h)==hashes and int(n)==int(verified[0][1]) for h,n in verified)
 result={'release':'R312','archive':archive.name,'archive_bytes':archive.stat().st_size,'archive_sha256':sha(archive),'zip_integrity':'passed','clean_extraction':'passed','manifest_hash_records':hashes,'symbolic_links_verified':meta['symlink_count'],'native_pin_inventory_references_verified':int(verified[-1][1]),'native_rebuild':'thirteen executables byte-identical; same generation selected','generation':generation.name,'executables':{n:{'sha256':before[n],'bytes':(generation/n).stat().st_size} for n in names},'regression_mode':'full' if full else 'quick','regressions':'passed','retirement_gate':'BLOCKED','all_competitor_performance_gate':'BLOCKED'}
 report.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result,indent=2))
if __name__=='__main__':main()
