"""Freestanding actual pinned division on native and ten emulated x86-64 ISAs.
Compatibility only: QEMU timings are deliberately not compared.
"""
from pathlib import Path
import subprocess as S,os,random,json,hashlib
R=Path(__file__).resolve().parents[2];D=R/'build/r155-cpus';D.mkdir(parents=True,exist_ok=True);obj=D/'bigint.o';S.run([R/'kru','bigint53-object',obj],check=True,capture_output=True);g=random.Random(155);parts=['#include <stdint.h>\n#include <stddef.h>\nint kru_big53_udivrem_compact(const uint64_t*,size_t,const uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t);size_t kru_big53_fast_div_scratch_limbs(size_t,size_t);\nstatic uint64_t q[2055],r[1030],w[40000];\n'];calls=[];count=0
for an,bn in [(7,1),(8,1),(9,1),(31,1),(32,1),(33,1),(129,1),(65,2),(81,32),(260,128),(267,129),(1029,257),(2053,1025)]:
 for sh in [0,1,31,62]:
  a=g.getrandbits(64*an);b=g.getrandbits(64*bn);b=(b&((1<<(64*(bn-1)))-1))|(((b>>(64*(bn-1)))>>sh)|(1<<(63-sh)))<<(64*(bn-1));qq,rr=divmod(a,b)
  def arr(tag,val,n):
   name=tag+str(count);parts.append('static const uint64_t '+name+'[]={'+','.join(hex((val>>(64*k))&((1<<64)-1))+'ULL' for k in range(n))+'};\n');return name
  aa=arr('a',a,an);bb=arr('b',b,bn);eq=arr('eq',qq,an-bn+1);er=arr('er',rr,bn)
  for mode in [0,1]:
   calls.append(f'{{size_t n={an+bn+1},z=kru_big53_fast_div_scratch_limbs({an},{bn});if({mode}&&z>n)n=z;if(n>40000)return 91;if(kru_big53_udivrem_compact({aa},{an},{bb},{bn},q,{an-bn+1},r,{bn},w,n))return 92;for(size_t k=0;k<{an-bn+1};k++)if(q[k]!={eq}[k])return 93;for(size_t k=0;k<{bn};k++)if(r[k]!={er}[k])return 94;}}')
  count+=1
parts.append('int main(void){'+''.join(calls)+'return 0;}');src=D/'caller.c';src.write_text(''.join(parts));S.run(['gcc','-O2','-march=x86-64','-mtune=generic','-ffreestanding','-fno-builtin','-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-pie','-c',src,'-o',D/'caller.o'],check=True);start=D/'start.S';start.write_text('.text\n.global _start\n_start: andq $-16,%rsp\n call main\n movl %eax,%edi\n movl $60,%eax\n syscall\n.section .note.GNU-stack,"",@progbits\n');S.run(['as','--64','-o',D/'start.o',start],check=True);S.run(['ld','-z','noexecstack','-o',D/'caller',D/'start.o',D/'caller.o',obj],check=True);assert not S.check_output(['nm','-u',D/'caller'])
models=['qemu64','core2duo','Nehalem','SandyBridge','Haswell','Broadwell','Skylake-Client','EPYC','EPYC-v3','Skylake-Server']+json.loads(os.environ.get('KRU_CPU155_EXTRA_MODELS','[]'));q=Path(os.environ.get('KRU_QEMU153',R.parent/'dev-qemu153/usr/bin/qemu-x86_64-static'));rows=[]
for model in ['native']+models:
 p=S.run(([D/'caller'] if model=='native' else [q,'-cpu',model,D/'caller']),capture_output=True,timeout=60);assert p.returncode==0,(model,p.returncode,p.stderr);rows.append(dict(cpu=model,exit=p.returncode,exact_divisions=2*count,diagnostic=p.stderr.decode(errors='replace')))
print(json.dumps(dict(scope='Native plus QEMU x86-64 ISA compatibility, exact Python-generated quotient/remainder. No timing, i586, ARM or hardware performance claims.',object_sha256=hashlib.sha256((obj).read_bytes()).hexdigest(),caller_sha256=hashlib.sha256((D/'caller').read_bytes()).hexdigest(),rows=rows)))
