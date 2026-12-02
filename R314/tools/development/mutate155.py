"""Temporary native arithmetic faults; only assemblable non-equivalent mutants count."""
from pathlib import Path
import subprocess as S,tempfile,os,json
R=Path(__file__).resolve().parents[2];source=(R/'runtime/bigint53/div155.S').read_text();rows=[]
changes=[('product',' mul \\inverse',' mul rdi'),('carry',' adc rdx,rdi',' add rdx,rdi'),('estimate','[rdx+1]','[rdx+2]'),('low-product',' imul rcx,r8',' imul rcx,r9'),('fraction-order',' cmp r10,rsi',' cmp rsi,r10'),('quotient-correction',' sbb r11,0',' adc r11,0'),('remainder-correction',' lea rcx,[rsi+r8]',' lea rcx,[rsi+r9]'),('final-selection',' cmovnc rdx,rsi',' cmovc rdx,rsi'),('final-quotient',' sbb rax,-1',' adc rax,-1'),('shift-direction',' shld rsi,rax,cl',' shrd rsi,rax,cl'),('stream-remainder',' mov rdi,rdx',' mov rdi,rax'),('callee-save',' pop r14',' pop r15')]
with tempfile.TemporaryDirectory() as td:
 d=Path(td)
 for name,a,b in changes:
  assert a in source;src=d/(name+'.S');src.write_text(source.replace(a,b,1));S.run(['as','--64','-o',d/'check.o',src],check=True,capture_output=True)
  env=os.environ.copy();env['KRU_DIV155_SRC']=str(src)
  p=S.run(['python3','-m','unittest','tests.r155.test_inverse.Inverse.test_native_step','tests.r155.test_inverse.Inverse.test_native_word_stream','-q'],cwd=R,env=env,capture_output=True,timeout=20);log=(p.stdout+p.stderr).decode(errors='replace');assert 'Assembler messages' not in log;rows.append(dict(mutant=name,substitution=[a,b],killed=p.returncode!=0,exit=p.returncode,diagnostic=log[-1800:]));assert p.returncode!=0,name
print(json.dumps(dict(scope='12 assembled non-equivalent native reciprocal/stream mutations. Syntax failures excluded. Crashes count as detected execution failures.',killed=sum(x['killed'] for x in rows),total=len(rows),rows=rows)))
