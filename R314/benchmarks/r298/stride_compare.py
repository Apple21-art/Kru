#!/usr/bin/env python3
"""Fresh, finite R298 stride-loop experiment. No universal performance claim.
All routes check the full final integer value and exact final induction state.
"""
from pathlib import Path
import hashlib,importlib.util,json,math,platform,random,shutil,statistics,struct,subprocess,tempfile,time
R=Path(__file__).resolve().parents[2];SAMPLES=32
s=importlib.util.spec_from_file_location('packet298',R/'tests/r298/loop_packets.py');a=importlib.util.module_from_spec(s);s.loader.exec_module(a)
s=importlib.util.spec_from_file_location('kernels296',R/'benchmarks/r296/compare.py');k=importlib.util.module_from_spec(s);s.loader.exec_module(k)
rng=random.Random(298901)
def run(args,data=b''):return subprocess.run([str(x) for x in args],input=data,capture_output=True,cwd=R,timeout=20)
def stats(xs):
 ys=sorted(xs);return {'median_ms':round(statistics.median(xs),5),'p95_ms':round(ys[math.ceil(.95*len(ys))-1],5),'raw_ms':[round(x,5) for x in xs]}
def text_size(p):
 b=p.read_bytes();off=struct.unpack_from('<Q',b,40)[0]
 if not off:return len(b)-256
 size,num,index=struct.unpack_from('<HHH',b,58);row=lambda i:struct.unpack_from('<IIQQQQIIQQ',b,off+i*size);st=row(index);names=b[st[4]:st[4]+st[5]]
 return sum(row(i)[5] for i in range(num) if names[row(i)[0]:].split(b'\0',1)[0]==b'.text')
def confidence(rows,refs):
 rng=random.Random(298902);ratio=[];ours=rows['kru_R298']['runtime']['raw_ms'];others=[rows[r]['runtime']['raw_ms'] for r in refs]
 for _ in range(2000):
  ids=[rng.randrange(len(ours)) for _ in ours];ratio.append(min(statistics.median([g[i] for i in ids]) for g in others)/statistics.median([ours[i] for i in ids]))
 ratio.sort();lo,hi=ratio[49],ratio[1949]
 return {'bootstrap95_ratio':[round(lo,4),round(hi,4)],'runtime_verdict':'win_over_measured_competitors' if lo>1.05 else 'loss' if hi<1/1.05 else 'unresolved'}
def main():
 old=list((R/'.kru-releases').glob('r297-*'));assert len(old)==1
 clang=next((p for name in ['clang',*[f'clang-{i}' for i in range(22,13,-1)]] if (p:=shutil.which(name))),None)
 compilers={'gcc':'gcc',**({'clang':clang} if clang else {})}
 result={'release':'R298','cpu':next((x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),'unknown'),'host':platform.platform(),'samples':SAMPLES,'compiler_versions':{c:run([p,'--version']).stdout.decode().splitlines()[0] for c,p in compilers.items()},'clang_status':'measured' if clang else 'unmeasured: no executable driver','native_backend_sha256':hashlib.sha256((R/'kru-wide180').read_bytes()).hexdigest(),'method':['32 warm randomized interleaved rounds, two warmups; includes process startup and one stdin read.','Freestanding unsigned C, baseline ISA, compact ELF, no unwind metadata or libc; both -O2 and -O3.','Every executable checks the full-width final accumulator and final i32 counter before returning 19.','95% paired-round bootstrap ratio interval, 2000 deterministic resamples; require interval beyond 5% for a win/loss. No multiple-comparison or cross-host guarantee.','This four-kernel experiment does not update or replace the broader historical R297 scorecard; the all-competitor and full-v1 gates stay blocked.'],'cases':{},'everything_gate':'BLOCKED'}
 flags=['-ffreestanding','-fno-stack-protector','-fno-pie','-no-pie','-nostdlib','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fno-ident','-Wl,-z,noseparate-code','-Wl,--build-id=none','-Wl,-z,noexecstack','-s']
 with tempfile.TemporaryDirectory(prefix='kru-r298-stride-bench-') as td:
  d=Path(td)
  for w in (32,64):
   for stride in (3,7):
    name=f'lcg{w}_stride{stride}';ty='u'+str(w);ct='unsigned' if w==32 else 'unsigned long long';suf='U' if w==32 else 'ULL'
    M,A=(1664525,1013904223) if w==32 else (6364136223846793005,1442695040888963407)
    seed=0x81234567 if w==32 else 0x8123456789abcdef;end=2000000;N=(end+stride-1)//stride;final=N*stride;expected=a.affine(seed,M,A,N,w)
    src=d/(name+'.kru');src.write_text(f'fn main()->i32{{let a:i32=getc();var x:{ty}=7;if a>0{{x={seed};}}var i:i32=0;while i<{end}{{x=x*{M}+{A};i=i+{stride};}}if x=={expected}{{if i=={final}{{ret 19;}}}}ret 7;}}')
    cf=d/(name+'.c');cf.write_text(k.C_HEAD+f'int a=getc1();{ct} x=7;if(a>0)x={seed}{suf};int i=0;while(i<{end}){{x=x*{M}{suf}+{A}{suf};i+={stride};}}return x=={expected}{suf}&&i=={final}?19:7;'+k.C_TAIL)
    commands={'kru_R298':[R/'kru','cfg-native',src,d/(name+'.kru_R298')],'kru_R297':[old[0]/'kru','cfg-native',src,d/(name+'.kru_R297')]}
    refs=[]
    for c,exe in compilers.items():
     for opt in ('O2','O3'):
      mode=c+'_'+opt;refs.append(mode);commands[mode]=[exe,'-'+opt,*flags,cf,'-o',d/(name+'.'+mode)]
    ctms={m:[] for m in commands};rtms={m:[] for m in commands}
    for i in range(SAMPLES+2):
     order=list(commands);rng.shuffle(order)
     for mode in order:
      out=d/(name+'.'+mode);out.unlink(missing_ok=True);t=time.perf_counter_ns();p=run(commands[mode]);dt=(time.perf_counter_ns()-t)/1e6
      assert p.returncode==0,(name,mode,p.stderr)
      if i>=2:ctms[mode].append(dt)
    for i in range(SAMPLES+2):
     order=list(commands);rng.shuffle(order)
     for mode in order:
      out=d/(name+'.'+mode);t=time.perf_counter_ns();p=run([out],b'\1');dt=(time.perf_counter_ns()-t)/1e6
      assert (p.returncode,p.stdout)==(19,b''),(name,mode,p.returncode,p.stdout)
      if i>=2:rtms[mode].append(dt)
    rows={m:{'compile':stats(ctms[m]),'runtime':stats(rtms[m]),'elf_bytes':(d/(name+'.'+m)).stat().st_size,'text_bytes':text_size(d/(name+'.'+m))} for m in commands}
    result['cases'][name]={'trip_count':N,'final_counter':final,'routes':rows,**confidence(rows,refs)}
    print(name,result['cases'][name]['runtime_verdict'],result['cases'][name]['bootstrap95_ratio'],flush=True)
 result['summary']={key:sum(c['runtime_verdict']==key for c in result['cases'].values()) for key in ['win_over_measured_competitors','loss','unresolved']}
 (R/'R298-Stride-Benchmark.json').write_text(json.dumps(result,indent=2)+'\n')
if __name__=='__main__':main()
