"""QEMU compatibility only; no physical-CPU speed claim from emulated time."""
from pathlib import Path
import subprocess as S,struct,random,json,os,hashlib
from tests.r152.test_matrix import make,ordered
R=Path(__file__).resolve().parents[2];D=R/'build/r153-cpu';D.mkdir(parents=True,exist_ok=True);rng=random.Random(153)
qemu=Path(os.environ.get('KRU_QEMU153',str(R.parent/'dev-qemu153/usr/bin/qemu-x86_64-static')));assert qemu.exists(),'development QEMU path required'
source=Path(os.environ.get('KRU_LA153_SOURCE',str(R/'runtime/linalg152/linalg152.S'))).read_text();(D/'la.S').write_text(source+'\n.global la153_detect\n.set la153_detect,.detect512\n');S.run(['as','--64','-o',D/'la.o',D/'la.S'],check=True)
text=['.intel_syntax noprefix','.global _start','.text','_start:',' call la153_detect',' mov [rip+path],eax'];data=['.data','.balign 8','path: .long 0'];count=0
for t in range(40):
 m=rng.choice([1,2,4,5,7,8,9,17]);n=rng.choice([1,2,3,4,7,8,9,16,17,33]);k=rng.choice([0,1,3,17,65,129]);packed=(t%2 or t==0)
 if t==0:m,n,k=64,128,257
 a,ab=make(m,k,rs=-2*k-3,cs=2,seed=t);b,bb=make(k,n,rs=(1 if t%2 else (n if t==0 else n+3)),cs=-k-3 if t%2 else 1,seed=t+1);c,cb=make(m,n,rs=-n-3,seed=99);want=bytearray(bytes(cb));answer=ordered(a,ab,b,bb)
 for i in range(m):
  for j in range(n):struct.pack_into('d',want,(c.origin+i*c.rs+j*c.cs)*8,answer[i][j])
 for label,buf in [('a',bytes(ab)),('b',bytes(bb)),('c',bytes(cb)),('want',want)]:
  file=D/f'{t}-{label}.bin';file.write_bytes(buf);data += ['.balign 8',f'{label}{t}: .incbin "{file}"']
 for label,v,bufname in [('av',a,'a'),('bv',b,'b'),('cv',c,'c')]:
  data += ['.balign 8',f'{label}{t}: .quad {bufname}{t},{v.capacity},{v.origin},{v.rows},{v.cols},{v.rs},{v.cs}']
 for flags in range(4):
  text += [f' lea rdi,[rip+cv{t}]',f' lea rsi,[rip+av{t}]',f' lea rdx,[rip+bv{t}]',' lea rcx,[rip+workspace]' if packed else ' xor ecx,ecx',f' mov r8d,{16384 if packed else 0}',f' mov r9d,{flags}',' call kru_la_f64_matmul',' test eax,eax',' jnz bad',f' lea rsi,[rip+c{t}]',f' lea rdi,[rip+want{t}]',f' mov ecx,{len(want)}',' repe cmpsb',' jne bad'];count+=1
text+=[' mov eax,1',' mov edi,1',' lea rsi,[rip+path]',' mov edx,4',' syscall',' xor edi,edi',' mov eax,60',' syscall','bad:',' mov edi,11',' mov eax,60',' syscall'];data+=['.bss','.balign 64','workspace: .skip 16384','.section .note.GNU-stack,"",@progbits'];(D/'main.S').write_text('\n'.join(text+data)+'\n')
S.run(['as','--64','-o',D/'main.o',D/'main.S'],check=True);S.run(['ld','-s','-z','noexecstack','--build-id=none','-o',D/'cpu-test',D/'main.o',D/'la.o'],check=True)
models=os.environ.get('KRU_QEMU_MODELS153','qemu64,core2duo,Nehalem,SandyBridge,Haswell,Broadwell,Skylake-Client,EPYC,EPYC-v3,Skylake-Server').split(',');rows=[]
for model in models:
 p=S.run([qemu,'-cpu',model,D/'cpu-test'],capture_output=True,timeout=45);row=dict(cpu_model=model,exit=p.returncode,selected_isa=struct.unpack('<I',p.stdout)[0] if len(p.stdout)==4 else None,diagnostic=p.stderr.decode(errors='replace'),calls=count);rows.append(row);print(model,row['exit'],row['selected_isa'],flush=True);assert p.returncode==0,(model,p.stdout,p.stderr)
p=S.run([D/'cpu-test'],capture_output=True,timeout=10);assert p.returncode==0;rows.append(dict(cpu_model='physical host native',exit=0,selected_isa=struct.unpack('<I',p.stdout)[0],calls=count))
report=dict(qemu_version=S.check_output([qemu,'--version'],text=True).splitlines()[0],qemu_sha256=hashlib.sha256(qemu.read_bytes()).hexdigest(),oracle='Independent Python ordered binary64 fraction inputs; all output allocation bytes including untouched holes compared.',scope='Compatibility of modeled CPUID/ISA and exact answers only; QEMU is not cycle-accurate and filtered model features are recorded in diagnostics. No i586/ARM compiler support or physical alternate-CPU performance implied.',rows=rows)
if not os.environ.get('KRU_LA153_SOURCE'):(R/'evidence/r153/cpu-models.json').write_text(json.dumps(report,indent=2)+'\n')
