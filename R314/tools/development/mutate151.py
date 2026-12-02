"""Seven non-equivalent scalar SHA mutations in isolated development copies."""
from pathlib import Path
import subprocess as S,tempfile,json
R=Path(__file__).resolve().parents[2];src=(R/'compiler/native_driver/sha256.S').read_text();mutants=[('sigma1 rotation','ror edx,14','ror edx,13'),('ring half wrap','xor edi,8','xor edi,0'),('state output register',r'mov \h,eax',r'mov \a,eax'),('e feed',r'add \d,eax',r'sub \d,eax'),('round count','cmp ecx,64','cmp ecx,56'),('schedule sigma0','ror eax,7','ror eax,8'),('schedule store',r'mov [rsp+rdi*4+4*\j],eax',r'mov [rsp+rdi*4+4*\j],edx')];rows=[]
with tempfile.TemporaryDirectory() as td:
 for i,(name,old,new) in enumerate(mutants):
  assert old in src;d=Path(td)/f'{i}.S';d.write_text(src.replace(old,new,1));p=S.run(['python3',R/'tests/r81/sha256_oracle.py','--no-monte','--source',d,'--json',Path(td)/'unused.json'],cwd=R,capture_output=True,timeout=20)
  assert p.returncode==1 and b'AssertionError' in p.stderr and b'CalledProcessError' not in p.stderr,(name,p.returncode,p.stderr)
  rows.append(dict(mutant=name,change=[old,new],exit=p.returncode,killed=True,reason=p.stderr.decode().splitlines()[-1]))
(R/'evidence/r151/mutations.json').write_text(json.dumps(rows,indent=2)+'\n');print('Native mutation gate PASS:',len(rows),'of',len(rows),'known non-equivalent mutants detected by independent digest answers')
