#!/usr/bin/env python3
"""Same-work compile/emit and honest prebuilt controls; all outputs execute."""
from pathlib import Path
import argparse,hashlib,json,os,platform,random,statistics,struct,subprocess as S,time
R=Path(__file__).resolve().parents[2];D=R/'build/pack162-bench';D.mkdir(parents=True,exist_ok=True)
ap=argparse.ArgumentParser();ap.add_argument('--trials',type=int,default=31)
ap.add_argument('--subprocess-timeout',type=float,default=None,help='optional timeout; POSIX timed wait polling can bias short samples')
a=ap.parse_args()
cpus=sorted(os.sched_getaffinity(0));os.sched_setaffinity(0,{cpus[0]})
loader=R/'runtime/pack162/loader.elf';pack=loader.parent/'math162.kpack';source=loader.parent/'provider.kru';original=loader.parent/'provider.elf'
cat=json.loads((loader.parent/'catalog.json').read_text());ids={e['name']:e['id'] for e in cat['entries']}

def summary(xs):
    ys=sorted(xs)
    return dict(samples_ms=xs,median_ms=statistics.median(xs),p95_ms=ys[min(len(ys)-1,int(.95*len(ys)))],min_ms=min(xs),max_ms=max(xs))

rows={k:[] for k in ['source_compile','source_AA','authenticated_emit','authenticated_emit_AA','trusted_prebuilt_copy','authenticated_load_run','trusted_prebuilt_run','abs_load_run','isqrt_load_run']}
sizes={};rng=random.Random(162902)
for trial in range(a.trials):
    order=list(rows);rng.shuffle(order)
    for label in order:
        tmp=D/'pending';final=D/'result';tmp.unlink(missing_ok=True)
        emit=label in ['source_compile','source_AA','authenticated_emit','authenticated_emit_AA','trusted_prebuilt_copy']
        if label.startswith('source'):cmd=[R/'kru','fast-build',source,tmp]
        elif label.startswith('authenticated_emit'):cmd=[loader,'--emit',pack,'1']
        elif label=='trusted_prebuilt_copy':cmd=['/bin/cp',original,tmp]
        elif label=='trusted_prebuilt_run':cmd=[original]
        elif label=='authenticated_load_run':cmd=[loader,pack,'1']
        elif label=='abs_load_run':cmd=[loader,pack,str(ids['math::real160::bits::abs']),'13838435755002691584']
        else:cmd=[loader,pack,str(ids['math::disc160::int::isqrt']),str((1<<64)-1)]
        start=time.perf_counter_ns()
        if label.startswith('authenticated_emit'):
            with tmp.open('wb') as out:p=S.run(cmd,stdout=out,stderr=S.PIPE,timeout=a.subprocess_timeout)
        else:p=S.run(cmd,capture_output=True,timeout=a.subprocess_timeout)
        assert p.returncode==0,(label,p.returncode,p.stderr)
        if emit:tmp.chmod(0o755);os.replace(tmp,final)
        elapsed=(time.perf_counter_ns()-start)/1e6;rows[label].append(elapsed)
        if emit:
            data=final.read_bytes();sizes[label]=len(data)
            if label.startswith('source'):assert data==original.read_bytes(),'source baseline changed program/code'
            assert S.run([final],capture_output=True,timeout=5).returncode==0,label
        elif label=='authenticated_load_run':assert p.stdout==bytes(8)
        elif label=='abs_load_run':assert p.stdout==struct.pack('<d',3.5)
        elif label=='isqrt_load_run':assert p.stdout==struct.pack('<Q',4294967295)
        else:assert p.stdout==b''

# Native in-process clock bracket includes argument parsing, pack I/O, hashing,
# loading, fixups, protection and stdout. It excludes exec startup/termination.
src=(R/'compiler/pack162/loader.S').read_text()
src=src.replace('_start:\n','_start:\n mov eax,228\n mov edi,1\n lea rsi,[rip+bench162_start]\n syscall\n test rax,rax\n jnz .Lfail\n',1)
src=src.replace('.Lsuccess:\n','.Lsuccess:\n call bench162_finish\n',1)
src+='''
.bss
.balign 8
bench162_start: .skip 16
bench162_end: .skip 16
bench162_result: .skip 16
.text
bench162_finish:
 mov eax,228
 mov edi,1
 lea rsi,[rip+bench162_end]
 syscall
 test rax,rax
 jnz .Lfail
 mov rax,[rip+bench162_end]
 sub rax,[rip+bench162_start]
 imul rax,rax,1000000000
 add rax,[rip+bench162_end+8]
 sub rax,[rip+bench162_start+8]
 mov [rip+bench162_result+8],rax
 movabs rax,0x323631454d49544b
 mov [rip+bench162_result],rax
 mov eax,1
 mov edi,2
 lea rsi,[rip+bench162_result]
 mov edx,16
 syscall
 cmp rax,16
 jne .Lfail
 ret
'''
(D/'timed.S').write_text(src)
S.run(['as','--64','-I',R,'-o',D/'timed.o',D/'timed.S'],check=True)
S.run(['ld','-s','-o',D/'timed',D/'timed.o'],check=True)
inner={}
for label,cmd,expected in [('all67_emit',['--emit',pack,'1'],None),('all67_run',[pack,'1'],bytes(8)),
                          ('abs_run',[pack,str(ids['math::real160::bits::abs']),'13838435755002691584'],struct.pack('<d',3.5))]:
    xs=[]
    for _ in range(a.trials):
        p=S.run([D/'timed',*cmd],capture_output=True);assert p.returncode==0 and len(p.stderr)==16,(label,p.returncode,p.stderr)
        magic,ns=struct.unpack('<8sQ',p.stderr);assert magic==b'KTIME162'
        if expected is not None:assert p.stdout==expected
        else:
            ref=S.run([loader,*cmd],capture_output=True);assert p.stdout==ref.stdout
        xs.append(ns/1e6)
    inner[label]=summary(xs)
cpu=next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name'))
result=dict(status='PASS',trials=a.trials,cpu=cpu,architecture=platform.machine(),pinned_logical_cpu=cpus[0],subprocess_timeout=a.subprocess_timeout,
            cache_state='New process per sample, warm filesystem/page cache. No privileged page-cache eviction; NOT a cold-storage result.',
            wall_method='Rotated seeded order; monotonic wall clock includes process startup and output-file creation/chmod/atomic rename. Both source and pack emitted programs execute the identical all-67 assertion workload afterward. A/A controls use identical commands. Normal-source generated ELF is byte-identical to the pinned provider ELF. Pack emitter emits a different but independently validated compact layout.',
            baseline_caveat='trusted_prebuilt_copy/run are ordinary already-compiled ELF controls with no per-call hash verification. They demonstrate the advantage over source compilation comes from reusing offline work. This is not a GMP/NumPy kernel or shared-library loading comparison.',
            inner_method='Developer native clock_gettime brackets start through successful stdout write. All67 emitted bytes equal ordinary loader. Instrumentation has nonzero overhead and excludes process exec/exit; wall figures use uninstrumented loader.',
            timings={k:summary(v) for k,v in rows.items()},inner_timings=inner,emitted_bytes=sizes,
            reused_source_sha256=hashlib.sha256(source.read_bytes()).hexdigest(),loader_sha256=hashlib.sha256(loader.read_bytes()).hexdigest(),pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest())
result['source_to_pack_median_ratio']=result['timings']['source_compile']['median_ms']/result['timings']['authenticated_emit']['median_ms']
E=R/'evidence/r162/pack';(E/'benchmark.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(dict(cpu=cpu,trials=a.trials,wall={k:{p:v[p] for p in ['median_ms','p95_ms','min_ms','max_ms']} for k,v in result['timings'].items()},inner={k:v['median_ms'] for k,v in inner.items()},sizes=sizes,ratio=result['source_to_pack_median_ratio'])))
