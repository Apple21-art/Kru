#!/usr/bin/env python3
"""Adversarial finite scorecard: publish wins, losses and unmeasured gates.
GCC -O2/-O3 receive compact ELF layout and no unwind metadata, matching the
new Kru path's current contract. No universal program-performance claim.
"""
from pathlib import Path
import hashlib,importlib.util,json,math,os,platform,random,resource,shutil,statistics,struct,subprocess,tempfile,time
R=Path(__file__).resolve().parents[2];CLI=R/'kru';SAMPLES=24;rng=random.Random(296771)
spec=importlib.util.spec_from_file_location('kernels',R/'benchmarks/r296/compare.py');kernels=importlib.util.module_from_spec(spec);spec.loader.exec_module(kernels)
cases=dict(kernels.cases)
N=200000

def kernel(name,w,kbody,cbody,step):
 mask=(1<<w)-1;ty='u32' if w==32 else 'u64';ct='unsigned' if w==32 else 'unsigned long long';suffix='U' if w==32 else 'ULL'
 a=0x12345678 if w==32 else 0x123456789abcdef;b=0xe1234567 if w==32 else 0xfedcba9876543210
 x=b
 for _ in range(N):x=step(x)&mask
 kru=f'fn main()->i32{{let a:i32=getc();var x:{ty}={a};if a>0{{x={b};}}for i in 0..{N}{{{kbody}}}if x=={x}{{putc(65);ret 19;}}putc(66);ret 7;}}'
 c=f'int a=getc1();{ct} x={a}{suffix};if(a>0)x={b}{suffix};for(int i=0;i<{N};i++){{{cbody}}}if(x=={x}{suffix}){{/* full-width observable check */return 19;}}return 7;'
 # Scorecard kernels expose the full final value via a comparison. Stdout
 # remains empty in all variants to avoid measuring extra output syscalls.
 kru=kru.replace('putc(65);','').replace('putc(66);','')
 cases[name]=(kru,c,b'\1')

kernel('affine_add32',32,'x=x+3;','x=x+3U;',lambda x:x+3)
kernel('affine_add64',64,'x=x+4294967295;','x=x+4294967295ULL;',lambda x:x+4294967295)
kernel('lcg32',32,'x=x*1664525+1013904223;','x=x*1664525U+1013904223U;',lambda x:x*1664525+1013904223)
kernel('lcg64',64,'x=x*6364136223846793005+1442695040888963407;','x=x*6364136223846793005ULL+1442695040888963407ULL;',lambda x:x*6364136223846793005+1442695040888963407)
kernel('bitmix32',32,'x=(x^(x>>7))*33;','x=(x^(x>>7))*33U;',lambda x:(x^(x>>7))*33)
kernel('bitmix64',64,'x=(x^(x>>29))*1099511628211;','x=(x^(x>>29))*1099511628211ULL;',lambda x:(x^(x>>29))*1099511628211)
kernel('idempotent_and32',32,'x=x&252645135;','x=x&252645135U;',lambda x:x&252645135)
kernel('idempotent_or64',64,'x=x|18374966859414961920;','x=x|18374966859414961920ULL;',lambda x:x|18374966859414961920)
kernel('xor_repeated32',32,'x=x^2654435769;','x=x^2654435769U;',lambda x:x^2654435769)
kernel('rotate32',32,'x=(x<<7)|(x>>25);','x=(x<<7)|(x>>25);',lambda x:(x<<7)|(x>>25))
kernel('rotate64',64,'x=(x<<17)|(x>>47);','x=(x<<17)|(x>>47);',lambda x:(x<<17)|(x>>47))
kernel('unpredictable_cfg',32,'if (x&1)==0{x=x*1664525+1013904223;}else{x=(x>>1)^2654435769;}','if((x&1)==0)x=x*1664525U+1013904223U;else x=(x>>1)^2654435769U;',lambda x:x*1664525+1013904223 if x&1==0 else (x>>1)^2654435769)

def run(args,data=b''):
 return subprocess.run([str(x) for x in args],input=data,capture_output=True,timeout=20,cwd=R)

def stats(xs):
 s=sorted(xs);return {'median_ms':round(statistics.median(xs),5),'p95_ms':round(s[math.ceil(.95*len(s))-1],5),'samples':len(xs),'raw_ms':[round(x,5) for x in xs]}

def verdict(rows):
 # Resample common interleaved rounds. Require a 95% bootstrap interval
 # entirely outside the 5% practical-equivalence band for a win or loss.
 # This is a host/sample estimate, not a universal or cross-host guarantee.
 rng_ci=random.Random(297901);ratios=[]
 ours=rows['kru_R297']['runtime']['raw_ms'];gs=[rows[m]['runtime']['raw_ms'] for m in ('gcc_O2','gcc_O3')]
 for _ in range(2000):
  ids=[rng_ci.randrange(len(ours)) for _ in ours]
  ratios.append(min(statistics.median([g[i] for i in ids]) for g in gs)/statistics.median([ours[i] for i in ids]))
 ratios.sort();lo,hi=ratios[49],ratios[1949]
 state='win_over_both' if lo>1.05 else 'loss_to_competitor' if hi<1/1.05 else 'unresolved_within_uncertainty'
 return state,[round(lo,4),round(hi,4)]

def text_bytes(p):
 b=p.read_bytes();off=struct.unpack_from('<Q',b,40)[0];size,num,index=struct.unpack_from('<HHH',b,58)
 if not off:return len(b)-256
 sh=lambda i:struct.unpack_from('<IIQQQQIIQQ',b,off+i*size)
 st=sh(index);names=b[st[4]:st[4]+st[5]]
 return sum(sh(i)[5] for i in range(num) if names[sh(i)[0]:].split(b'\0',1)[0]==b'.text')

result={'release':'R297','host':platform.platform(),'cpu':next((s.split(':',1)[1].strip() for s in Path('/proc/cpuinfo').read_text().splitlines() if s.startswith('model name')),'unknown'),'native_backend_sha256':hashlib.sha256((R/'kru-wide180').read_bytes()).hexdigest(),'samples_per_route':SAMPLES,'gcc_version':run(['gcc','--version']).stdout.decode().splitlines()[0],'clang_available':bool(shutil.which('clang')),'clang_status':'unmeasured: no executable clang driver found' if not shutil.which('clang') else 'available','method':['Interleaved deterministic randomized compile/run rounds; warm full-command wall clock and separate child CPU usage.','Competitors -O2 and -O3, freestanding C, baseline ISA, compact ELF (-z noseparate-code), no unwind metadata.','All final exit/stdout observables match; added kernels independently validate full-width final state.','GCC RSS is largest-process peak of the compiler subprocess tree via a small native fork/wait4 helper, not total simultaneous tree RAM. Native backend RSS remains in the separate four-fixture benchmark.','Clang absence, unmeasured memory categories, unresolved near-ties and any loss keep the everything gate blocked.','Classification requires a paired-round bootstrap 95% ratio interval wholly outside a 5% band; 2000 deterministic resamples, no multiple-comparison guarantee. Raw timings retained; process startup dominates small kernels.'],'cases':{}}
with tempfile.TemporaryDirectory(prefix='kru-r297-score-') as td:
 d=Path(td);h=d/'measure';p=run(['gcc','-O2',R/'benchmarks/r296/measure_child.c','-o',h]);assert p.returncode==0,p.stderr
 old=list((R/'.kru-releases').glob('r296-*'));assert len(old)==1
 for name,(ks,cs,data) in cases.items():
  src=d/(name+'.kru');src.write_text(ks);cf=d/(name+'.c');cf.write_text(kernels.C_HEAD+cs+kernels.C_TAIL)
  modes=['kru_R297','kru_R296','gcc_O2','gcc_O3'];paths={m:d/(name+'.'+m) for m in modes}
  flags=['-ffreestanding','-fno-stack-protector','-fno-pie','-no-pie','-nostdlib','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fno-ident','-Wl,-z,noseparate-code','-Wl,--build-id=none','-Wl,-z,noexecstack','-s']
  commands={'kru_R297':[CLI,'cfg-native',src,paths['kru_R297']],'kru_R296':[old[0]/'kru','cfg-native',src,paths['kru_R296']],**{m:['gcc','-'+m.split('_')[1],*flags,cf,'-o',paths[m]] for m in ['gcc_O2','gcc_O3']}}
  ct={m:[] for m in modes};rt={m:[] for m in modes};cpu={m:[] for m in modes};expected=None
  for i in range(SAMPLES+2):
   order=modes[:];rng.shuffle(order)
   for m in order:
    paths[m].unlink(missing_ok=True);t=time.perf_counter_ns();p=run(commands[m]);dt=(time.perf_counter_ns()-t)/1e6
    assert p.returncode==0,(name,m,p.stderr)
    if i>=2:ct[m].append(dt)
  for i in range(SAMPLES+2):
   order=modes[:];rng.shuffle(order)
   for m in order:
    u=resource.getrusage(resource.RUSAGE_CHILDREN);t=time.perf_counter_ns();p=run([paths[m]],data);dt=(time.perf_counter_ns()-t)/1e6;v=resource.getrusage(resource.RUSAGE_CHILDREN)
    obs=(p.returncode,p.stdout)
    if expected is None:expected=obs
    assert obs==expected,(name,m,obs,expected)
    if name not in kernels.cases:assert obs==(19,b''),(name,'independent full-width oracle',obs)
    if i>=2:rt[m].append(dt);cpu[m].append((v.ru_utime-u.ru_utime+v.ru_stime-u.ru_stime)*1000)
  rows={}
  for m in modes:
   rss=None
   if m.startswith('gcc'):
    p=run([h,*commands[m]]);assert p.returncode==0,p.stderr;rss=int(p.stdout.strip())
   rows[m]={'compile':stats(ct[m]),'runtime':stats(rt[m]),'runtime_child_cpu':stats(cpu[m]),'elf_bytes':paths[m].stat().st_size,'text_bytes':text_bytes(paths[m]),'compiler_tree_peak_process_rss_kib':rss,'exit_status':expected[0]}
  best=min(rows[m]['runtime']['median_ms'] for m in ['gcc_O2','gcc_O3']);ours=rows['kru_R297']['runtime']['median_ms'];ratio=best/ours
  state,ci=verdict(rows)
  result['cases'][name]={'runtime_verdict':state,'best_gcc_over_kru_bootstrap95':ci,'best_gcc_over_kru_runtime_ratio':round(ratio,4),'routes':rows}
  print(name,state,round(ratio,3),flush=True)
result['summary']={v:sum(r['runtime_verdict']==v for r in result['cases'].values()) for v in ['win_over_both','loss_to_competitor','unresolved_within_uncertainty']}
result['everything_gate']='BLOCKED';result['unmeasured']=['Clang compiler','all remaining full-language/library workloads','cold-cache behavior','complete comparable peak-memory accounting across all routes','CPU generations beyond host']
(R/'R297-Competitor-Scorecard.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result['summary']))
