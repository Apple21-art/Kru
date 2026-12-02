#!/usr/bin/env python3
"""Deterministic R164 parity corpus for complete scanner and stdlib lowering."""
from pathlib import Path
from baseline import baseline_root
import json, random, subprocess, tempfile
R=Path(__file__).resolve().parents[2]
B=baseline_root(required=('tools/modules/resolve.sh',))
H=R/'compiler/prebuilt/kru-resolver165.elf'
rng=random.Random(165)
counts={'stdlib':0,'seeded':0}
with tempfile.TemporaryDirectory(prefix='resolver165-fuzz-') as tmp:
 d=Path(tmp);(d/'libs').mkdir();inp=d/'main.kru';out=d/'oracle.out'
 def compare(label):
  out.unlink(missing_ok=True)
  a=subprocess.run([str(H),str(R),str(inp)],capture_output=True,env={'PATH':'/nonexistent'})
  b=subprocess.run(['/bin/bash','-c','root=$1; source "$2"; kru_resolve_source "$3" "$4"','_',str(R),str(B/'tools/modules/resolve.sh'),str(inp),str(out)],capture_output=True)
  old=out.read_bytes() if out.exists() else b''
  assert (a.returncode,a.stdout)==(b.returncode,old),(label,inp.read_bytes(),(d/'libs/pkg.kru').read_bytes() if (d/'libs/pkg.kru').exists() else None,a.returncode,a.stdout,b.returncode,old,b.stderr)
 for f in sorted((R/'stdlib').rglob('*.kru')):
  ns='::'.join(f.relative_to(R/'stdlib').with_suffix('').parts)
  inp.write_text('use std::'+ns+' as picked;\nfn main(){picked();}\n')
  compare('stdlib:'+ns);counts['stdlib']+=1
 aliases=['p','pkg','short','max','q','_p','p2']
 atoms=['p.f()','p::f()','p ()','pkg::p::f()','xp::f()','p2::f()','_p::f()','v.x','v.x.y','a.b.c()','a.b.c ( )','ab.c','2a.b()','a..b()','p:::f()','//p.f() self::f()','self::f()','p.f::g()','A0._b2.C3 ( )','"p.f()"','p.f().x','foo::p.f()']
 for i in range(400):
  ws=rng.choice([' ','\t','\v','\f','\r',' \t'])
  al=rng.choice(aliases)
  eol=rng.choice(['\n','\r\n'])
  decl=rng.choice(['fn f(){}','pub'+ws+'fn'+ws+'f (){}','fn pkg::f(){}','fn pkg(){}','fn pkg2::f(){}','fn self::f(){}','fn f(){}\nfn g(){}','fn f:(){}','fn \t fn(){}','fn f','fn f : (){}','//fn f(){}','fn '+al+'(){}'])
  body=ws.join(rng.choices(atoms,k=rng.randrange(1,9)))
  (d/'libs/pkg.kru').write_text(decl+eol+'// self::f() p.f()'+eol+'fn pkg::g(){'+body+'}'+rng.choice(['',eol]))
  root='use pkg as '+al+';'+eol+'fn main(){'+body+'}'+rng.choice(['',eol])
  inp.write_text(root)
  compare('seed:'+str(i));counts['seeded']+=1
print(json.dumps({'result':'PASS','seed':165,'counts':counts},indent=2))
