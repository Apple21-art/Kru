"""Private deterministic full-evidence and compact working kits,development only."""
from pathlib import Path
import zipfile,hashlib,json,stat,shutil
R=Path(__file__).resolve().parents[2];B=R.parent/'Kru-R158';SKIP={'build','__pycache__','.git','.pytest_cache'};FULL=R.parent/'Kru-R159-Complete-Evidence.zip';WORK=R.parent/'Kru-R159-Working-Kit.zip'
sha=lambda b:hashlib.sha256(b).hexdigest()
def files(root):
 out={}
 for p in sorted(root.rglob('*')):
  rel=p.relative_to(root)
  if SKIP.intersection(rel.parts) or p.suffix=='.pyc' or p.name in ['SHA256SUMS','R159_FILE_CHANGES.json']:continue
  if p.is_symlink():raise ValueError('unexpected symlink '+str(p))
  if p.is_file():out[rel.as_posix()]=(p.read_bytes(),p.stat().st_mode&0o777)
 return out
def write(path,items,dirs=()):
 items=dict(items);manifest=''.join(sha(data)+'  '+n+'\n' for n,(data,mode) in sorted(items.items()));items['SHA256SUMS']=(manifest.encode(),0o644)
 with zipfile.ZipFile(path,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
  for d in sorted(set(dirs)):
   zi=zipfile.ZipInfo('Kru-R159/'+d.rstrip('/')+'/',(2026,11,7,0,0,0));zi.create_system=3;zi.external_attr=(stat.S_IFDIR|0o755)<<16;z.writestr(zi,b'')
  for n,(data,mode) in sorted(items.items()):
   zi=zipfile.ZipInfo('Kru-R159/'+n,(2026,11,7,0,0,0));zi.create_system=3;zi.external_attr=(stat.S_IFREG|mode)<<16;z.writestr(zi,data,compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
 with zipfile.ZipFile(path) as z:
  assert z.testzip() is None
  for line in manifest.splitlines():
   digest,name=line.split(None,1);assert sha(z.read('Kru-R159/'+name))==digest
 return dict(path=str(path),bytes=path.stat().st_size,sha256=sha(path.read_bytes()),files=len(items),content_bytes=sum(len(b) for b,m in items.values()))
all_=files(R);old=files(B);diff=[dict(path=n,before=sha(old[n][0]) if n in old else None,after=sha(all_[n][0]) if n in all_ else None) for n in sorted(set(old)|set(all_)) if old.get(n)!=all_.get(n)]
changes=json.dumps(dict(baseline='R158',candidate='R159',changes=diff),indent=2).encode()+b'\n';(R/'R159_FILE_CHANGES.json').write_bytes(changes);all_['R159_FILE_CHANGES.json']=(changes,0o644);full=write(FULL,all_)
with zipfile.ZipFile(FULL) as archived:(R/'SHA256SUMS').write_bytes(archived.read('Kru-R159/SHA256SUMS'))
roots={'compiler','runtime','stdlib','tools','tests','benchmarks','examples','requirements'};rootfiles={'kru','VERSION','README.md','KRU.md','LICENSE','LICENSE.txt','.gitignore'};essential={'direct-verification.json','study-manifest.json','study-analysis.json','study-summary.txt','footprint.json','decoder.json','mutations.json','guards.json','proofs.json','cpus.json','scratch.json','unchanged.json','reproduction.json','FINAL-REVIEW.md','measurement-recovery.md','rebuild.log','scorecard.json','raw-sha256.json','inverse-green.log','leaf-green.log','fused-oracle.json','freeze.log','word-abi-green.log','verification-scope.md','strict-oracle.json','dispatch-green.log','work-counts.json','work-green.log','values.log','oracle.json','work-red.log','recursion-red.log','review-minor-green.log','dependency-failure.log','before-env-recovery.json','metadata.json','helper.json','native-link.json','baseline-mutations.json','first-call.json','submul-manifest.json','contracts.json','strict-contracts.json','baseline.json','red.log','green.log','version-repair.md','legacy-fixture-repair.md','progress.md','baseline-trace.json','candidate-trace.json','budget-red.log','budget-green.log','property-green.log','layout-disposition.md','measurement-recovery.md','mutation-diagnostic-repair.md','budget-manifest.json','budget-analysis.json','budget-progress.log'}
selected={n:item for n,item in all_.items() if ((len(Path(n).parts)>1 and Path(n).parts[0] not in {'docs','evidence','CURATOR_GUIDES','archive'}) or n in rootfiles or n.startswith('docs/spec/') or n in {'docs/IR-FN150.md','docs/R159-PLAN.md'} or n in {'docs/verification/r93/scalar-full/results.json','docs/verification/r93/footprint.json','docs/verification/r93/stream.json','docs/verification/r93/conformance.json'} or (n.startswith('evidence/r159/review/') and Path(n).suffix in {'.py','.c','.json','.md'}) or n=='docs/references/Kru Codex R6 Review, Proposed Additions and Source Atlas.md' or (Path(n).parent.as_posix() in {'evidence/r159','evidence/r159/final'} and Path(n).name in essential)) and not n.startswith('benchmarks/results/')}
for component in ('compiler','runtime','include','requirements','stdlib','tools','tests','examples'):
 assert {n for n in all_ if n.startswith(component+'/')} <= selected.keys(),component
metadata=dict(profile='private-working-kit',version='R159',guide='KRU.md',full_archive={k:v for k,v in full.items() if k!='path'},full_archive_filename=FULL.name,meaning='Same executable/source/test files. Historical reports/raw dumps omitted only from working kit; full archive preserves them. Includes all code/tests and required empty report-output directories. Not a RAM or installed-toolchain claim.',removed_files=len(all_)-len(selected),removed_content_bytes=sum(len(v[0]) for k,v in all_.items() if k not in selected))
selected['KIT.json']=(json.dumps(metadata,indent=2).encode()+b'\n',0o644)
dirs=[p.relative_to(R).as_posix() for p in (R/'docs/verification').rglob('*') if p.is_dir()];dirs += [p.relative_to(R).as_posix() for p in (R/'evidence').rglob('*') if p.is_dir() and not SKIP.intersection(p.relative_to(R).parts)];dirs+=['docs/verification','evidence','evidence/r159'];working=write(WORK,selected,dirs)
report={'full':full,'working':working,'working_guide_bytes':len(selected['KRU.md'][0]),'removed_files':metadata['removed_files'],'removed_content_bytes':metadata['removed_content_bytes']};(R.parent/'R159-package-identity.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
