#!/usr/bin/env python3
"""Native CLI command contract, including observed exec paths, not just PATH."""
from pathlib import Path
import argparse,json,os,subprocess,tempfile
R=Path(__file__).resolve().parents[2]
a=argparse.ArgumentParser();a.add_argument('--cli',type=Path,default=R/'kru');a.add_argument('--only');a.add_argument('--observer',type=Path);a.add_argument('--plain',action='store_true');args=a.parse_args();args.cli=args.cli.resolve()

if args.observer is None:
 from exec_watch import observer
 args.observer=observer()
rows=[]
with tempfile.TemporaryDirectory(prefix='kru-native165-') as td:
 d=Path(td);(d/'libs').mkdir();src=d/'main.kru';src.write_text('fn main()->i32{ret 0}\n' if args.plain else 'use pair as q;\nfn main()->i32{ret q::v()}\n');(d/'libs/pair.kru').write_text('fn v()->i32{ret 0}\n')
 def run(name,cmd,ok=0,envadd=None):
  trace=d/(name+'.trace');env=dict(os.environ,PATH='/nonexistent',TMPDIR=str(d));env.update(envadd or {})
  prefix=[str(args.observer),str(trace),str(R),str(d),'--'] if args.observer else []
  p=subprocess.run([*prefix,str(args.cli),*map(str,cmd)],capture_output=True,env=env,timeout=60)
  observed=trace.read_text() if trace.exists() else ''
  report=json.loads(observed) if observed else None
  if report is not None:
   assert report.get('denied')==0,(name,report,p.stderr.decode())
   if envadd:
    paths=[e['canonical'] for e in report['execs']]
    for stage in ['kru-source37.elf','kru-ssa37.elf','kru-machine37.elf']:assert any(x.endswith(stage) for x in paths),(name,stage,paths)
    assert not any(x.endswith('kru-fused74.elf') for x in paths),(name,paths)
  assert p.returncode==ok,(name,p.returncode,p.stderr.decode(),observed)
  rows.append(dict(name=name,status=p.returncode,execs=report['execs'] if report else []))
 cases=[('help',['help']),('version',['version']),('doctor',['doctor']),('typed-hir',['typed-hir',src,d/'a.hir']),('typed-ssa',['typed-ssa',src,d/'a.ssa']),('typed-fnir',['typed-fnir',src,d/'a.fnir']),('typed-machine',['typed-machine',src,d/'a.machine']),('source-hir',['source-hir',src,d/'source.hir']),('source-ssa',['source-ssa',src,d/'source.ssa']),('source-machine',['source-machine',src,d/'source.machine']),('unified-build',['unified-build',src,d/'unified']),('unified-object',['unified-object',src,d/'unified.o']),('unified-check',['unified-check',src]),('hir-ssa',['hir-ssa',d/'a.hir',d/'h.ssa']),('ssa-machine',['ssa-machine',d/'a.ssa',d/'s.machine']),('machine-build',['machine-build',d/'a.machine',d/'m.elf']),('fnir-machine',['fnir-machine',d/'a.fnir',d/'f.machine']),('fnir-build',['fnir-build',d/'a.fnir',d/'f.elf']),('fast-build',['fast-build',src,d/'fast']),('build',['build',src,d/'linked']),('object',['object',src,d/'one.o']),('link',['link',d/'relinked',d/'one.o']),('link37',['link37',d/'relinked37',d/'one.o']),('check',['check',src]),('run',['run',src,'--','one','two']),('fast-run',['fast-run',src,d/'runout','--','one'])]
 for name,cmd in cases:
  if args.only and name!=args.only:continue
  run(name,cmd)
 for name,extra in [('unfused',{'KRU_FUSED':'0'}),('files',{'KRU_STAGE_FLOW':'files'}),('native-files',{'KRU_NATIVE_FILES':'1'})]:
  if not args.only:run(name,['build',src,d/name],envadd=extra)
 print(json.dumps(dict(status='PASS',checks=len(rows),rows=rows),indent=2))
