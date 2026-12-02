#!/usr/bin/env python3
"""Serial same-work wall latency, A/A controls and explicit cache advice."""
from pathlib import Path
from selector import selector
import argparse,hashlib,json,os,random,statistics,struct,subprocess as S,time
R=Path(__file__).resolve().parents[2];D=R/'build/pack164-measure';E=R/'docs/evidence/r164'
def stats(xs):
 ys=sorted(xs);return dict(samples_ms=xs,median_ms=statistics.median(xs),p95_ms=ys[min(len(ys)-1,int(.95*len(ys)))],min_ms=min(ys),max_ms=max(ys))
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--hot',type=int,default=51);ap.add_argument('--cold',type=int,default=21);a=ap.parse_args();D.mkdir(parents=True,exist_ok=True);E.mkdir(parents=True,exist_ok=True)
 cpu=sorted(os.sched_getaffinity(0))[0];os.sched_setaffinity(0,{cpu});rng=random.Random(1641110)
 dirs={162:R/'runtime/pack162',163:R/'runtime/pack163',164:R/'tests/pack164/frozen163',165:R/'runtime/pack164'};ids={v:{e['name']:e['id'] for e in json.loads((d/'catalog.json').read_text())['entries']} for v,d in dirs.items()};assert ids[162]==ids[163]==ids[164]
 cases={'abs':(ids[162]['math::real160::bits::abs'],['13838435755002691584'],struct.pack('<d',3.5)),
 'isqrt':(ids[162]['math::disc160::int::isqrt'],[str((1<<64)-1)],struct.pack('<Q',4294967295)),
 'all67_run':(1,[],bytes(8)),'all67_emit':(1,[],None)};profiles=[('R162',162),('R163',163),('R163_AA',163),('R164_format_only',164),('R164_current_math',165)];expected={};rows=[]
 for state,n in [('hot',a.hot),('file_eviction_requested',a.cold)]:
  xs={(case,label):[] for case in cases for label,_ in profiles}
  for trial in range(n):
   order=[(case,label,v) for case in cases for label,v in profiles];rng.shuffle(order)
   for case,label,v in order:
    loader=dirs[v]/'loader.elf';pack=dirs[v]/f'math{min(v,164)}.kpack';ident,args,want=cases[case]
    if case in ['abs','isqrt']:ident=ids[v]['math::real160::bits::abs' if case=='abs' else 'math::disc160::int::isqrt']
    if state!='hot':
     for path in [loader,pack]:
      fd=os.open(path,os.O_RDONLY|os.O_CLOEXEC)
      try:os.posix_fadvise(fd,0,0,os.POSIX_FADV_DONTNEED)
      finally:os.close(fd)
    cmd=[loader,*(['--emit'] if want is None else []),pack,selector(pack.parent,ident),*args];start=time.perf_counter_ns()
    if want is None:
     out=D/'pending';final=D/'program'
     with out.open('wb') as f:p=S.run(cmd,stdout=f,stderr=S.PIPE)
     assert p.returncode==0,(case,label,p.stderr);out.chmod(0o755);os.replace(out,final);ms=(time.perf_counter_ns()-start)/1e6
     blob=final.read_bytes();assert S.run([final],capture_output=True).returncode==0
    else:
     p=S.run(cmd,capture_output=True);ms=(time.perf_counter_ns()-start)/1e6;assert (p.returncode,p.stdout)==(0,want),(case,label,p.returncode,p.stderr);blob=p.stdout
    key=(case,'current' if v==165 else 'frozen');expected.setdefault(key,blob);assert expected[key]==blob;(xs[case,label]).append(ms)
  rows.extend(dict(state=state,case=case,profile=label,**stats(v)) for (case,label),v in xs.items());print(json.dumps(dict(phase=state,medians={case:{label:statistics.median(xs[case,label]) for label,_ in profiles} for case in cases})),flush=True)
 result=dict(status='PASS',logical_cpu=cpu,cpu=next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),timings=rows,current_emitted_bytes=len(expected['all67_emit','current']),emitted_bytes=len(expected['all67_emit','frozen']),emitted_sha256=hashlib.sha256(expected['all67_emit','frozen']).hexdigest(),
 files={str(v):{n:dict(bytes=(d/n).stat().st_size,sha256=hashlib.sha256((d/n).read_bytes()).hexdigest()) for n in ['loader.elf',f'math{min(v,164)}.kpack']} for v,d in dirs.items()},
 methodology=['Seeded paired rotation, native new process, baseline A/A, blocking wait. Includes launch; emit includes output open/chmod/atomic rename.',
 'Byte-exact results and emitted all67 ELF compared across R162/R163/R164 frozen format control; current R164 math emitted ELF is stable separately. Every ELF executes outside timing. Production math is NOT used to attribute a format-only change.',
 'Hot files vs POSIX_FADV_DONTNEED advice on loader+pack. Advice is not proof of physical cold storage. No cross-process loader/result cache.',
 'Precompiled reuse differs from source build and numerical kernel speed. Single-host descriptive samples, all losses/A-A retained.'])
 (E/'pack-costs.json').write_text(json.dumps(result,indent=2)+'\n')
if __name__=='__main__':main()
