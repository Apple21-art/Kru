#!/usr/bin/env python3
"""Serial paired full compiler measurements, including explicit cache states."""
from pathlib import Path
from baseline import baseline_root

import argparse,hashlib,importlib.util,json,os,random,shutil,statistics,struct,subprocess as S,time
R=Path(__file__).resolve().parents[2];D=R/'build/r165-measure';E=R/'docs/evidence/r165'
def load(name,p):
 s=importlib.util.spec_from_file_location(name,p);m=importlib.util.module_from_spec(s);s.loader.exec_module(m);return m
def run(cmd,**kw):
 p=S.run([str(x) for x in cmd],capture_output=True,**kw);assert p.returncode==0,(cmd,p.returncode,p.stderr[-2500:]);return p
def stats(xs):
 y=sorted(xs);return dict(samples=xs,median=statistics.median(xs),p95=y[min(len(y)-1,int(.95*len(y)))],min=min(y),max=max(y))
def evict(paths):
 for p in paths:
  fd=os.open(p,os.O_RDONLY|os.O_CLOEXEC)
  try:os.posix_fadvise(fd,0,0,os.POSIX_FADV_DONTNEED)
  finally:os.close(fd)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--hot',type=int,default=21);ap.add_argument('--cold',type=int,default=9);a=ap.parse_args()
 B=baseline_root();D.mkdir(exist_ok=True,parents=True);E.mkdir(exist_ok=True,parents=True)
 cpu=sorted(os.sched_getaffinity(0))[0];os.sched_setaffinity(0,{cpu})
 f=load('fixtures163',R/'tests/r161/test_capacity.py');src=D/'all67.kru';src.write_text(f.math_source())
 many=D/'function255.kru';many.write_text(f.basic(255,1));resolved=D/'resolved.kru'
 run(['bash','-c','root=$1;source "$root/tools/modules/resolve.sh";kru_resolve_source "$2" "$3"','_',B,src,resolved])
 cases={'tiny':R/'examples/showcase/01_mixed_integers.kru','tiny_import':R/'examples/showcase/06_local_library/main.kru','all67_imports':src,'all67_resolved':resolved,'256_functions':many,'complex_imports':R/'tests/r164/complex_composition.kru'}
 profiles=[('R164',B),('R164_AA',B),('R165',R)];rng=random.Random(1651110);expected={};rows=[]
 def compile(root,source):
  out=D/'program';start=time.perf_counter_ns();run([root/'kru','fast-build',source,out]);ms=(time.perf_counter_ns()-start)/1e6
  blob=out.read_bytes();run([out]);return ms,blob
 for label,root in profiles:
  for name,source in cases.items():
   _,blob=compile(root,source);expected.setdefault((name,root),blob);assert blob==expected[name,root],(label,name,'byte identity')
 paths={root:[p for folder in ['compiler','stdlib','tools/cli','tools/modules'] for p in (root/folder).rglob('*') if p.is_file() and p.suffix in ['.elf','.hex','.sh','.kru']]+[root/'kru'] for root in [B,R]}
 for state,n in [('hot',a.hot),('empty_build_cache',a.cold),('file_eviction_requested',a.cold)]:
  xs={(name,label):[] for name in cases for label,_ in profiles}
  for trial in range(n):
   order=[(name,label,root) for name in cases for label,root in profiles];rng.shuffle(order)
   for name,label,root in order:
    if state!='hot':shutil.rmtree(root/'build/bootstrap',ignore_errors=True)
    if state=='file_eviction_requested':evict(paths[root]+[cases[name]])
    ms,blob=compile(root,cases[name]);assert blob==expected[name,root];xs[name,label].append(ms)
  rows.extend(dict(state=state,case=name,profile=label,ms=stats(v),ELF_bytes={str(root.name):len(expected[name,root]) for root in [B,R]},ELF_sha256={str(root.name):hashlib.sha256(expected[name,root]).hexdigest() for root in [B,R]}) for (name,label),v in xs.items())
  print(json.dumps(dict(phase=state,medians={name:{label:statistics.median(xs[name,label]) for label,_ in profiles} for name in cases})),flush=True)
 # Native fork/exec/wait4 supervisor avoids Python-inherited RSS.
 text=(R/'tests/r161/backend_rusage.S').read_text();start=text.index(' mov rax,qword ptr [rip+usage+32]');end=text.index(' mov edi,dword ptr [rip+status]')
 text=text[:start]+''' mov rax,qword ptr [rip+usage+32]
 mov [rip+record+8],rax
 mov rax,qword ptr [rip+usage+64]
 mov [rip+record+16],rax
 mov eax,1
 mov edi,2
 lea rsi,[rip+record]
 mov edx,24
 syscall
 cmp rax,24
 jne fail
'''+text[end:]+'''\n.data\nrecord: .ascii "R163RUSG"\n.quad 0,0\n'''
 (D/'usage.S').write_text(text);run(['as','--64','-o',D/'usage.o',D/'usage.S']);run(['ld','-s','-z','noexecstack','-o',D/'usage',D/'usage.o'])
 memory=[]
 for name,source in cases.items():
  for label,root in [('R164',B),('R165',R)]:
   rss=[];faults=[]
   for _ in range(5):
    p=run([D/'usage',root/'kru','fast-build',source,D/'program']);assert p.stderr[:8]==b'R163RUSG' and len(p.stderr)==24,p.stderr
    x,y=struct.unpack_from('<2Q',p.stderr,8);rss.append(x);faults.append(y);assert (D/'program').read_bytes()==expected[name,root]
   memory.append(dict(case=name,profile=label,maxrss_kib=stats(rss),minor_faults=stats(faults)))
 result=dict(status='PASS',cpu=next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),logical_cpu=cpu,timings=rows,memory=memory,
  methodology=['Seeded paired rotation with R164 A/A; new process each sample; blocking wait; wall includes launch and atomic output publication.',
  'Program execution, validation, build-cache removal and eviction advice are outside timing. Every generated ELF is stable within its own frozen compiler/library profile and executes successfully. Current math and compiler intentionally change some emitted bytes; cross-release byte identity is not claimed.',
  'Hot runs still rebuild completely, with no output or incremental-result cache. Empty build cache means build/bootstrap removed; files may be warm.',
  'Eviction requested uses unprivileged POSIX_FADV_DONTNEED on production files/input. This is NOT proof of physical cold-storage reads.',
  'RSS is native wait4 max individual child/subchild, not sum of simultaneous pipeline residents or virtual address reservation. Zero on tiny processes is kernel sampling, not zero allocation.',
  'Single-host descriptive costs; A/A spread/losses retained. No universal speed, energy or numerical kernel claim.'])
 (E/'end-to-end.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(dict(status='PASS',memory=memory)))
if __name__=='__main__':main()
