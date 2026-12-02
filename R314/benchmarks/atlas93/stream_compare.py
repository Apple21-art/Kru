#!/usr/bin/env python3
"""Independent matched streaming i32-add; native numeric41/42 CLI versus C -O2.
This measures the existing standalone numerical streaming runtime, NOT normal
.kru array support, GPU processing, a terabyte run, or fixed physical RAM.
"""
import shutil
import argparse, array, hashlib, json, os, pathlib, platform, random, statistics
import subprocess, sys, tempfile, time
ROOT = pathlib.Path(__file__).resolve().parents[2]
P = argparse.ArgumentParser()
P.add_argument('--mib',type=int,default=32)
P.add_argument('--trials',type=int,default=7)
P.add_argument('--warmups',type=int,default=2)
P.add_argument('--baseline-root',type=pathlib.Path,help='interleave previous Kru public numeric command as paired baseline')
P.add_argument('--output',type=pathlib.Path,default=ROOT/'docs/verification/r93/stream.json')
A=P.parse_args()
if A.mib<1 or A.mib>1024 or A.trials<3 or A.warmups<0: P.error('invalid test size/trials')
if sys.byteorder!='little' or array.array('I').itemsize!=4: P.error('requires 32-bit little-endian unsigned integers')

def sha(p):
    h=hashlib.sha256()
    with p.open('rb') as f:
        for b in iter(lambda:f.read(1<<20),b''):h.update(b)
    return h.hexdigest()

def launch(cmd,redirect=None):
    begin=time.perf_counter_ns()
    if redirect:
        with redirect.open('wb') as out:
            p=subprocess.run(cmd,stdout=out,stderr=subprocess.PIPE,timeout=120)
    else:
        p=subprocess.run(cmd,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=120)
    elapsed=(time.perf_counter_ns()-begin)/1e6
    if p.returncode:raise RuntimeError(f'{cmd} => {p.returncode}: {p.stderr[:350]!r}')
    return elapsed

with tempfile.TemporaryDirectory(prefix='kru-r93-stream-') as temp:
    d=pathlib.Path(temp)
    src=d/'reference'
    compile_cmd=['gcc','-O2','-std=c11','-Wall','-Wextra',str(ROOT/'benchmarks/atlas93/stream_i32_reference.c'),'-o',str(src)]
    subprocess.run(compile_cmd,check=True)
    n=A.mib
    rng=random.Random(930093)
    expected=hashlib.sha256()
    fa=d/'a.bin';fb=d/'b.bin'
    with fa.open('wb') as f1,fb.open('wb') as f2:
        for _ in range(n):
            aa=rng.randbytes(1<<20);bb=rng.randbytes(1<<20)
            f1.write(aa);f2.write(bb)
            av=array.array('I');bv=array.array('I');av.frombytes(aa);bv.frombytes(bb)
            result=array.array('I',((x+y)&0xffffffff for x,y in zip(av,bv)))
            expected.update(result.tobytes())
    native=ROOT/'runtime/prebuilt/kru-numeric41.elf'
    if not native.exists():native=ROOT/'build/bootstrap/kru-numeric41.elf'
    if not native.exists():
        launch([str(ROOT/'kru'),'numeric41','i32-add',str(fa),str(fb),str(d/'warmup.kru')])
    if not native.exists():raise RuntimeError('first-party pinned native stream executable missing')
    target={
        'kru_public_atomic':([str(ROOT/'kru'),'numeric41','i32-add',str(fa),str(fb),str(d/'out.kru')],d/'out.kru',False),
        'kru_native_direct':([str(native),'i32-add',str(fa),str(fb)],d/'out.native',True),
        'kru_numeric42_public':([str(ROOT/'kru'),'numeric','i32-add',str(fa),str(fb),str(d/'out.numeric42')],d/'out.numeric42',False),
        'gcc_O2_direct':([str(src),str(fa),str(fb),str(d/'out.c')],d/'out.c',False),
        'gcc_O2_atomic':([str(src),str(fa),str(fb),str(d/'out.atomic'),'--atomic'],d/'out.atomic',False),
    }
    if A.baseline_root:
        baseline=A.baseline_root.resolve()/'kru'
        if not baseline.exists():raise FileNotFoundError(baseline)
        target['kru_R92_public_atomic']=([str(baseline),'numeric41','i32-add',str(fa),str(fb),str(d/'out.R92')],d/'out.R92',False)
    known=expected.hexdigest()
    for name,(cmd,out,redirect) in target.items():
        launch(cmd,out if redirect else None)
        if sha(out)!=known:raise AssertionError(f'{name} wrong full output SHA256')
    times={name:[] for name in target}
    maxrss={name:[] for name in target}
    ran=[]
    for i in range(A.warmups+A.trials):
        order=list(target);rng.shuffle(order)
        for name in order:
            cmd,out,redirect=target[name]
            # GNU time records peak resident size of Kru process + launcher where applicable.
            stat=d/'usage.txt'
            timespec=[shutil.which('time') or '/usr/bin/time','-f','%M','-o',str(stat),*cmd]
            elapsed=launch(timespec,out if redirect else None)
            if sha(out)!=known:raise AssertionError(f'{name} checksum mismatch trial {i}')
            if i>=A.warmups:
                times[name].append(elapsed)
                maxrss[name].append(int(stat.read_text().strip()))
                ran.append({'trial':i-A.warmups,'implementation':name,'wall_ms':elapsed,'peak_kib':maxrss[name][-1]})
    result={'label':'native numeric41 direct vs numeric41 public, numeric42 public separately, C direct/atomic; NOT .kru source-level arrays',
            'input_bytes_per_file':n*(1<<20),'total_input_bytes':2*n*(1<<20),
            'output_bytes':n*(1<<20),'correct_full_output_sha256':known,
            'reference_compiler_command':compile_cmd,'warmups':A.warmups,'trials':A.trials,
            'environment':{'model':next((line.split(':',1)[1].strip() for line in pathlib.Path('/proc/cpuinfo').read_text().splitlines() if line.startswith('model name')),'unknown'),
                           'platform':platform.platform(),'cgroup_cpu_max':(pathlib.Path('/sys/fs/cgroup/cpu.max').read_text().strip() if pathlib.Path('/sys/fs/cgroup/cpu.max').exists() else None)},
            'implementations':{name:{'median_wall_ms':statistics.median(times[name]),'mad_wall_ms':statistics.median(abs(t-statistics.median(times[name])) for t in times[name]),
                                     'all_ms':times[name],'median_peak_rss_kib':statistics.median(maxrss[name]),'all_peak_rss_kib':maxrss[name],
                                     'throughput_input_mib_s':(2*n)/(statistics.median(times[name])/1000)} for name in target},
            'trials_raw':ran,'baseline_root':str(A.baseline_root) if A.baseline_root else None,
            'interpretation':'Matched numeric41 public and direct paths; numeric42 is a distinct ISA-dispatched library and is NEVER used as a numeric41 baseline. Shared VM page cache; file output and process launch included. Public Kru and atomic C use temp-file publish; bare native Kru and direct C do not. Native Kru stdout redirection and C fd writing still have different I/O paths. RSS /usr/bin/time measures process, not filesystem/page-cache memory. C is a development-only baseline.'}
    A.output.parent.mkdir(parents=True,exist_ok=True)
    A.output.write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps({k: {'median_wall_ms':round(v['median_wall_ms'],2),'median_peak_rss_kib':v['median_peak_rss_kib']} for k,v in result['implementations'].items()},indent=2))
