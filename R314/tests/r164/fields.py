#!/usr/bin/env python3
"""Imported struct fields must survive optional namespace dot-call lowering."""
from pathlib import Path
import argparse,json,os,subprocess as S,tempfile
R=Path(__file__).resolve().parents[2]
LIB='''struct Pair164{x:u64,y:u64}
fn make(a:u64,b:u64)->Pair164{let out:=Pair164{x:a,y:b};ret out}
fn total(v:Pair164)->u64{ret v.x+v.y}
'''
MAIN='''use pair as p;
fn main()->i32{let z:=p.make(2u64,9u64);assert_equal(z.x,2u64);assert_equal(z.y,9u64);assert_equal(p.total(z),11u64);ret 0}
'''
def run(cmd,**kw):return S.run([str(x) for x in cmd],capture_output=True,timeout=30,**kw)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--expect-regression',action='store_true');a=ap.parse_args();rows=[]
 with tempfile.TemporaryDirectory(prefix='kru-fields164-') as td:
  d=Path(td);(d/'libs').mkdir();src=d/'main.kru';src.write_text(MAIN)
  # Establish frontend support without the import lowering component.
  direct=d/'direct.kru';direct.write_text(LIB.replace('fn make','fn pair::make').replace('fn total','fn pair::total')+MAIN.split('\n',1)[1].replace('p.make','pair::make').replace('p.total','pair::total'))
  p=run([R/'kru','fast-build',direct,d/'direct']);assert p.returncode==0,p.stderr
  assert run([d/'direct']).returncode==0
  for large in [False,True]:
   (d/'libs/pair.kru').write_text(('// '+'x'*1600+'\n' if large else '')+LIB)
   p=run(['bash','-c','root=$1;source "$root/tools/modules/resolve.sh";kru_resolve_source "$2" "$3"','_',R,src,d/'flat.kru']);assert p.returncode==0,p.stderr
   flat=(d/'flat.kru').read_text()
   for mode in ['fast-build','build','object']:
    q=run([R/'kru',mode,src,d/'out']);row=dict(large=large,mode=mode,exit=q.returncode,field_corrupted=('z::x' in flat or 'v::x' in flat))
    if a.expect_regression:assert q.returncode!=0 and row['field_corrupted'],row
    else:
     assert q.returncode==0,(row,q.stderr,flat);assert not row['field_corrupted'];assert 'pair::make(' in flat and 'pair::total(' in flat
     if mode!='object':assert run([d/'out']).returncode==0
    rows.append(row)
  if not a.expect_regression:
   # Full dotted namespace chains and comments retain their original meaning.
   src.write_text('use pair;\nfn main()->i32{let z:=pair.make(1u64,3u64);assert_equal(pair.total(z),4u64);ret 0}// pair.other() v.x\n')
   q=run([R/'kru','fast-build',src,d/'out']);assert q.returncode==0,q.stderr;assert run([d/'out']).returncode==0
   q=run([R/'kru','fast-build',src,d/'unfused'],env=dict(os.environ,KRU_FUSED='0'));assert q.returncode==0,q.stderr;assert run([d/'unfused']).returncode==0
   rows.append(dict(namespace_calls_and_comments='PASS',unfused='PASS'))
   (d/'libs/pair.kru').write_text(LIB+'fn x(a:u64)->u64{ret a}\n')
   src.write_text('use pair as z;\nfn main()->i32{let az:=z.make(2u64,9u64);assert_equal(az.x,z.x(2u64));ret 0}\n')
   q=run([R/'kru','fast-build',src,d/'prefix']);assert q.returncode==0,q.stderr;assert run([d/'prefix']).returncode==0
   rows.append(dict(field_name_alias_suffix_boundary='PASS'))
 out=R/'docs/evidence/r164';out.mkdir(exist_ok=True,parents=True);(out/('field-red.json' if a.expect_regression else 'fields.json')).write_text(json.dumps(rows,indent=2)+'\n');print(json.dumps(dict(status='RED_CONFIRMED' if a.expect_regression else 'PASS',cases=len(rows))))
if __name__=='__main__':main()
