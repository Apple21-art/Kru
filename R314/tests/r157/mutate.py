"""Assembled non-equivalent carry/offset/flag faults, isolated temporary copies."""
from pathlib import Path
import tempfile,subprocess as S,os,json
R=Path(__file__).resolve().parents[2];body=(R/'runtime/bigint53/submul157.S').read_text()
if not all(x in Path('/proc/cpuinfo').read_text().split() for x in ['adx','bmi2']):
 print(json.dumps({'status':'SKIP','reason':'raw optional-kernel mutations require native BMI2+ADX'}));raise SystemExit(0)
changes=[('lost-CF',' adcx r11,rax',' add r11,rax'),('lost-OF',' adox r11,r10',' adcx r11,r10'),('wrong-product','[rsi+\\offset]','[rsi]'),('lost-high',' mov r10,r9',' mov r10,rax'),('corrupt-OF-loop',' lea rcx,[rcx-1]',' dec rcx'),('clear-final-flags',' mov eax,0',' xor eax,eax'),('omit-complement',' not r11\n mov QWORD',' nop\n mov QWORD'),('omit-final-OF',' adox r10,rax',' nop')]
rows=[]
with tempfile.TemporaryDirectory() as td:
 for name,a,b in changes:
  assert a in body,(name,a);src=Path(td)/(name+'.S');src.write_text(body.replace(a,b,1))
  env=os.environ.copy();env.pop('KRU157_OBJECT',None);env['KRU157_ASM_SOURCE']=str(src)
  p=S.run(['python3',R/'tests/r157/helper.py'],env=env,capture_output=True,timeout=20)
  log=(p.stdout+p.stderr).decode(errors='replace')
  assert p.returncode!=0 and 'AssertionError' in log and 'Assembler messages:' not in log,(name,p.returncode,log)
  rows.append({'mutant':name,'killed':True,'diagnostic':log[-1000:]})
print(json.dumps({'killed':len(rows),'non_equivalent_mutants':len(changes),'rows':rows,'scope':'assembled targeted arithmetic faults, syntax errors excluded; not exhaustive emitter mutation coverage'}))
