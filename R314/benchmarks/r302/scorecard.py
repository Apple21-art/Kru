#!/usr/bin/env python3
"""Fresh GCC/Clang scorecard, O2/O3 generic and O3 host ISA; no hidden losses.
Reference tools are external benchmark dependencies, never compiler backends.
"""
from pathlib import Path
import hashlib,importlib.util,json,math,os,platform,random,resource,shutil,statistics,struct,subprocess,tempfile,time
from cases import cases,C_HEAD,C_TAIL
R=Path(__file__).resolve().parents[2];SAMPLES=24;rng=random.Random(299901)
clang=os.environ.get('KRU_BENCH_CLANG') or next((p for name in ['clang',*[f'clang-{i}' for i in range(22,13,-1)]] if (p:=shutil.which(name))),None)
clang_env=os.environ.copy()
if os.environ.get('KRU_BENCH_CLANG_LD'):clang_env['LD_LIBRARY_PATH']=os.environ['KRU_BENCH_CLANG_LD']+(':'+clang_env['LD_LIBRARY_PATH'] if clang_env.get('LD_LIBRARY_PATH') else '')
def env_for(args):return clang_env if clang and str(args[0])==str(clang) else None
def run(args,data=b'',env=None):return subprocess.run([str(x) for x in args],input=data,capture_output=True,cwd=R,timeout=30,env=env if env is not None else env_for(args))
def sha(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def stats(xs):
 ys=sorted(xs);return {'median_ms':round(statistics.median(xs),5),'p95_ms':round(ys[math.ceil(.95*len(ys))-1],5),'samples':len(xs),'raw_ms':[round(x,5) for x in xs]}
def sizes(p):
 b=p.read_bytes();phoff=struct.unpack_from('<Q',b,32)[0];psz,pn=struct.unpack_from('<HH',b,54);loads=[struct.unpack_from('<IIQQQQQQ',b,phoff+i*psz) for i in range(pn)];load=sum(x[5] for x in loads if x[0]==1)
 assert not any(x[0]==3 for x in loads),'dynamic interpreter would distort startup comparison'
 off=struct.unpack_from('<Q',b,40)[0]
 if not off:text=len(b)-256
 else:
  size,num,index=struct.unpack_from('<HHH',b,58);row=lambda i:struct.unpack_from('<IIQQQQIIQQ',b,off+i*size);st=row(index);names=b[st[4]:st[4]+st[5]]
  text=sum(row(i)[5] for i in range(num) if names[row(i)[0]:].split(b'\0',1)[0]==b'.text')
 return {'elf_bytes':len(b),'load_segment_file_bytes':load,'text_and_inline_data_bytes' if not off else 'text_bytes':text}
def verdict(rows,refs):
 rnd=random.Random(299902);ours=rows['kru_R302']['runtime']['raw_ms'];gs=[rows[r]['runtime']['raw_ms'] for r in refs];ratios=[]
 for _ in range(2000):
  ids=[rnd.randrange(len(ours)) for _ in ours];ratios.append(min(statistics.median([g[i] for i in ids]) for g in gs)/statistics.median([ours[i] for i in ids]))
 ratios.sort();lo,hi=ratios[49],ratios[1949]
 return {'runtime_verdict':'win_over_all_measured_configs' if lo>1.05 else 'loss_to_a_measured_config' if hi<1/1.05 else 'unresolved_within_uncertainty','best_competitor_over_kru_bootstrap95':[round(lo,4),round(hi,4)]}
def main(output_name='R302-Competitor-Scorecard.json', cohort_description=None):
 old=list((R/'.kru-releases').glob('r301-*'));assert len(old)==1
 compilers={'gcc':shutil.which('gcc'),**({'clang':clang} if clang else {})};assert compilers['gcc']
 result={'release':'R302','samples':SAMPLES,'host':platform.platform(),'cpu':next((s.split(':',1)[1].strip() for s in Path('/proc/cpuinfo').read_text().splitlines() if s.startswith('model name')),'unknown'),'native_cli_sha256':sha(R/'kru'),'native_backend_sha256':sha(R/'kru-wide180'),'competitors':{c:{'version':run([exe,'--version']).stdout.decode().splitlines()[0],'driver_sha256':sha(Path(exe).resolve())} for c,exe in compilers.items()},'clang_status':'measured' if clang else 'unmeasured: no driver','method':[cohort_description or 'Twenty full-width state-checking programs; fixed inputs, independent mathematical expectations for every case. All executable results must be (19, empty stdout).',f'{SAMPLES} warm interleaved randomized rounds plus 2 warmups; complete command wall clock, runtime child CPU, P95 and raw samples.','GCC/Clang -O2/-O3 at generic x86-64 baseline, plus -O3 -march=native. Freestanding unsigned C, compact ELF, no libc/unwind metadata; signed SAR uses idiomatic signed C on the tested x86-64 target, with exact final-state checks.','95% paired-round bootstrap interval from 2000 deterministic resamples; a runtime win requires its lower bound above 1.05 against the fastest of all measured competitor variants. No multiple-comparison or cross-host guarantee.','ELF and load-segment sizes are deterministic separate metrics. Native text includes inline read-only matrix tables; reference .text may exclude separate constants.','Compiler RSS is largest-process peak from a C fork/wait4 reference helper, not simultaneous total tree memory. Native RSS has a separate instrumented snapshot.','Clang is an external reference only; no Clang/LLVM code or shared libraries are bundled with or invoked by Kru.'],'cases':{},'everything_gate':'BLOCKED','unmeasured':['LTO/PGO and all possible flag combinations','full-language/library competition including GMP/Goose','cold-cache behavior','complete comparable total process-tree RAM','CPU generations beyond host','native self-hosting and full-language replacement']}
 flags=['-ffreestanding','-static','-fno-stack-protector','-fno-pie','-no-pie','-nostdlib','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fno-ident','-Wl,-z,noseparate-code','-Wl,--build-id=none','-Wl,-z,noexecstack','-s']
 with tempfile.TemporaryDirectory(prefix='kru-r302-scorecard-') as td:
  d=Path(td);helper=d/'measure';p=run([compilers['gcc'],'-O2',R/'benchmarks/r296/measure_child.c','-o',helper]);assert p.returncode==0,p.stderr
  for name,(ks,cs,data) in cases.items():
   src=d/(name+'.kru');src.write_text(ks);cf=d/(name+'.c');cf.write_text(C_HEAD+cs+C_TAIL)
   commands={'kru_R302':[R/'kru','cfg-native',src,d/(name+'.kru_R302')],'kru_R301':[old[0]/'kru','cfg-native',src,d/(name+'.kru_R301')]};refs=[]
   for c,exe in compilers.items():
    for opt,isa in [('O2','generic'),('O3','generic'),('O3','native')]:
     mode=c+'_'+opt+'_'+isa;refs.append(mode);commands[mode]=[exe,'-'+opt,*(['-march=x86-64','-mtune=generic'] if isa=='generic' else ['-march=native']),*flags,cf,'-o',d/(name+'.'+mode)]
   ct={m:[] for m in commands};rt={m:[] for m in commands};cpu={m:[] for m in commands}
   for i in range(SAMPLES+2):
    order=list(commands);rng.shuffle(order)
    for mode in order:
     out=d/(name+'.'+mode);out.unlink(missing_ok=True);t=time.perf_counter_ns();p=run(commands[mode]);dt=(time.perf_counter_ns()-t)/1e6;assert p.returncode==0,(name,mode,p.stderr)
     if i>=2:ct[mode].append(dt)
   for i in range(SAMPLES+2):
    order=list(commands);rng.shuffle(order)
    for mode in order:
     u=resource.getrusage(resource.RUSAGE_CHILDREN);t=time.perf_counter_ns();p=run([d/(name+'.'+mode)],data);dt=(time.perf_counter_ns()-t)/1e6;v=resource.getrusage(resource.RUSAGE_CHILDREN)
     assert (p.returncode,p.stdout)==(19,b''),(name,mode,p.returncode,p.stdout)
     if i>=2:rt[mode].append(dt);cpu[mode].append((v.ru_utime-u.ru_utime+v.ru_stime-u.ru_stime)*1000)
   rows={}
   for mode in commands:
    rss=None
    if mode in refs:
     p=run([helper,*commands[mode]],env=env_for(commands[mode]));assert p.returncode==0,(mode,p.stderr);rss=int(p.stdout.strip())
    rows[mode]={'image_sha256':sha(d/(name+'.'+mode)),'compile':stats(ct[mode]),'runtime':stats(rt[mode]),'runtime_child_cpu':stats(cpu[mode]),'compiler_peak_process_rss_kib':rss,**sizes(d/(name+'.'+mode))}
   best=min(rows[m]['runtime']['median_ms'] for m in refs);ours=rows['kru_R302']['runtime']['median_ms']
   result['cases'][name]={'kru_elf_identical_to_R301':rows['kru_R302']['image_sha256']==rows['kru_R301']['image_sha256'],'kru_source_sha256':sha(src),'c_source_sha256':sha(cf),'routes':rows,'best_competitor_over_kru_runtime_ratio':round(best/ours,4),'R301_over_R302_runtime_ratio':round(rows['kru_R301']['runtime']['median_ms']/ours,4),'R301_comparison':verdict(rows,['kru_R301']),**verdict(rows,refs)}
   print(name,result['cases'][name]['runtime_verdict'],round(best/ours,3),flush=True)
 result['summary']={s:sum(c['runtime_verdict']==s for c in result['cases'].values()) for s in ['win_over_all_measured_configs','loss_to_a_measured_config','unresolved_within_uncertainty']}
 (R/output_name).write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result['summary']))
if __name__=='__main__':main()
