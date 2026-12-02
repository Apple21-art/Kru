from pathlib import Path
import tempfile,subprocess as S,json
R=Path(__file__).resolve().parents[2];s=(R/'runtime/bigint53/submul148.S').read_text();variants=[]
# Isolate the original baseline so faults remain tested even on ADX hosts.
if '.globl kru_submul148_baseline' in s:
 s=s[:s.index('.globl kru_submul148')]+s[s.index('.globl kru_submul148_baseline'):]
 s=s.replace('kru_submul148_baseline','kru_submul148')
for occurrence in [0,1]:
 for replacement in ['adc rdx,1','add rdx,0','nop','adc rdx,2']:
  p=s.split('adc rdx,0');p[occurrence]+='\n'+replacement+'\n';v=p[0]+('adc rdx,0' if occurrence else '')+p[1]+('adc rdx,0' if not occurrence else '')+p[2];variants.append((str(occurrence)+replacement,v))
for a,b in [('mul rcx','mul r10'),('add rax,r10','add rax,0'),('sub QWORD PTR [rdi+\\offset],rax','add QWORD PTR [rdi+\\offset],rax'),('mov r10,rdx','mov r10,rax'),('SUBMUL148 8','SUBMUL148 0'),('SUBMUL148 16','SUBMUL148 8'),('SUBMUL148 24','SUBMUL148 16'),('sub r8,4','sub r8,3'),('add rdi,32','add rdi,24'),('add rsi,32','add rsi,24'),('setc al','setnc al'),('sub QWORD PTR [rdi],r10','add QWORD PTR [rdi],r10')]:
 assert a in s;variants.append((a+' -> '+b,s.replace(a,b,1)))
rows=[]
with tempfile.TemporaryDirectory() as td:
 d=Path(td)
 for i,(name,v) in enumerate(variants):
  src=d/f'{i}.S';o=src.with_suffix('.o');so=src.with_suffix('.so');src.write_text(v+'\n.globl probe\nprobe: jmp kru_submul148\n');S.run(['as','--64','-o',o,src],check=True,capture_output=True);S.run(['ld','-shared','-o',so,o],check=True,capture_output=True)
  try:p=S.run(['python3',R/'tests/r148/mutant_probe.py',so],capture_output=True,timeout=5);code=p.returncode;diagnostic=p.stderr.decode(errors='replace')[-400:]
  except S.TimeoutExpired:code='TIMEOUT';diagnostic='bounded probe timeout'
  rows.append(dict(name=name,killed=code!=0,returncode=code,diagnostic=diagnostic))
assert all(x['killed'] for x in rows),[x for x in rows if not x['killed']]
print(json.dumps(dict(mutants=len(rows),killed=sum(x['killed'] for x in rows),scope='selected arithmetic/offset/borrow faults, not general emitter/allocator validation',results=rows),indent=2))
