#!/usr/bin/env python3
"""Serial same-work wall latency, A/A controls and explicit cache advice."""
from pathlib import Path
from baseline import baseline_root

import argparse,hashlib,json,os,random,statistics,struct,subprocess as S,time
R=Path(__file__).resolve().parents[2];D=R/'build/pack165-measure';E=R/'docs/evidence/r165'
def selector(folder, ident):
    catalog = folder / 'CATALOG-ID'
    return catalog.read_text().strip() + ':' + str(ident) if catalog.is_file() else str(ident)

def stats(xs):
 ys=sorted(xs);return dict(samples_ms=xs,median_ms=statistics.median(xs),p95_ms=ys[min(len(ys)-1,int(.95*len(ys)))],min_ms=min(ys),max_ms=max(ys))
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--hot',type=int,default=51);ap.add_argument('--cold',type=int,default=21);a=ap.parse_args();D.mkdir(parents=True,exist_ok=True);E.mkdir(parents=True,exist_ok=True)
 cpu=sorted(os.sched_getaffinity(0))[0];os.sched_setaffinity(0,{cpu});rng=random.Random(1651110)
 dirs={164:baseline_root()/'runtime/pack164',165:R/'runtime/pack164'};ids={v:{row[1]:int(row[0]) for line in (d/'FUNCTIONS.tsv').read_text().splitlines() if (row:=line.replace('\\t','\t').split('\t'))[0].isdigit()} for v,d in dirs.items()}
 cases={'abs':(ids[164]['math::real160::bits::abs'],['13838435755002691584'],struct.pack('<d',3.5)),
 'isqrt':(ids[164]['math::disc160::int::isqrt'],[str((1<<64)-1)],struct.pack('<Q',4294967295)),
 'all67_run':(1,[],bytes(8)),'all67_emit':(1,[],None)};profiles=[('R164',164),('R164_AA',164),('R165',165)];expected={};rows=[]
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
 'Every result validated; emitted all67 ELF is stable within each release and runs successfully outside timing. Current source/backend intentionally changes stencils. This is a complete-library/codegen comparison, not a format change.',
 'Hot files vs POSIX_FADV_DONTNEED advice on loader+pack. Advice is not proof of physical cold storage. No cross-process loader/result cache.',
 'Precompiled reuse differs from source build and numerical kernel speed. Single-host descriptive samples, all losses/A-A retained.'])
 (E/'pack-costs.json').write_text(json.dumps(result,indent=2)+'\n')
if __name__=='__main__':main()
