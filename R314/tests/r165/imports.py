#!/usr/bin/env python3
"""Current-source parity against frozen resolver plus selected-helper integrity."""
from pathlib import Path
from baseline import baseline_root

import argparse,hashlib,json,os,shutil,subprocess as S,tempfile,random
R=Path(__file__).resolve().parents[2];B=baseline_root()
ap=argparse.ArgumentParser();ap.add_argument('--resolver',type=Path,default=R/'tools/modules/resolve.sh');a=ap.parse_args()
def resolve(root,resolver,src,out,env=None):
 p=S.run(['bash','-c','root=$1;source "$2";kru_resolve_source "$3" "$4"','_',root,resolver,src,out],capture_output=True,env=env,timeout=30)
 return p.returncode,out.read_bytes() if out.exists() else None
with tempfile.TemporaryDirectory(prefix='kru-imports165-') as td:
 d=Path(td);(d/'libs').mkdir();src=d/'main.kru'
 (d/'libs/pair.kru').write_text('struct P{x:u64,y:u64}\nfn make(a:u64,b:u64)->P{let z:=P{x:a,y:b};ret z}\nfn x(a:u64)->u64{ret a}\n')
 (d/'libs/leaf.kru').write_text('fn leaf::top(a:u64,b:u64)->u64{ret a+b}\n')
 cases=[('all67',(R/'runtime/pack164/provider.kru').read_text()),('complex',(R/'tests/r164/complex_composition.kru').read_text()),('number',(R/'tests/r164/number_smoke.kru').read_text()),('fields','use pair as z;\nfn main()->i32{let az:=z.make(2u64,3u64);assert_equal(az.x,z.x(2u64));ret 0}\n'),('direct','use leaf as q;\nfn main()->u64{ret q(2u64,3u64)}\n'),('badalias','use pair as ret;\n'),('duplicate','use pair as z;\nuse pair as z;\n'),('interleaved','use pair as z;\nfn f()->u64{ret z::x(1u64)}\nuse leaf as q;\nfn main()->u64{ret q(2u64,3u64)}\n')]
 rng=random.Random(165)
 for i in range(40):
  alias='z'+str(i);lines=['use pair as '+alias+';']
  lines += ['// '+rng.choice(['ignored.x()','self::still_comment','z::comment']) for _ in range(70)]
  lines += ['fn f%d()->u64{ret %s::x(%du64)} // %s::x()'%(j,alias,j,alias) for j in range(20)]
  cases.append(('seed'+str(i),'\n'.join(lines)+rng.choice(['','\n'])))
 for name,text in cases:
  src.write_text(text);old=resolve(R,B/'tools/modules/resolve.sh',src,d/'old');new=resolve(R,a.resolver,src,d/'new');assert old==new,(name,old[0],new[0],old[1],new[1])
 # A selected helper is mandatory to validate if present, optional if absent.
 clone=d/'checkout'
 for n in ['tools/modules/resolve.sh','compiler/prebuilt/kru-modules165.elf','compiler/modules165/pins.sh']:
  q=clone/n;q.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(a.resolver if n.startswith('tools/') else R/n,q)
 src.write_text('use pair;\n'+('// padding\n'*180)+'fn main()->u64{ret 0u64}\n')
 helper=clone/'compiler/prebuilt/kru-modules165.elf';good=helper.read_bytes()
 expected=resolve(R,B/'tools/modules/resolve.sh',src,d/'old')
 for mode in ['valid','corrupt','symlink','notexec','missing']:
  if helper.exists() or helper.is_symlink():helper.unlink()
  if mode!='missing':
   if mode=='symlink':helper.symlink_to(R/'compiler/prebuilt/kru-modules165.elf')
   else:helper.write_bytes(good+(b'!' if mode=='corrupt' else b''));helper.chmod(0o644 if mode=='notexec' else 0o755)
  got=resolve(clone,clone/'tools/modules/resolve.sh',src,d/'new')
  if mode in ['valid','missing']:assert got==expected,(mode,got,expected)
  else:assert got==(3,None),(mode,got)
 print(json.dumps(dict(status='PASS',parity_cases=len(cases),integrity_cases=5,seed=165)))
