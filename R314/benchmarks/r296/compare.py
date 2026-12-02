#!/usr/bin/env python3
"""Same-algorithm native output and full-command measurements; no third-party
compiler/library is part of Kru. GCC is an external benchmark reference only.
"""
from pathlib import Path
import json,math,os,platform,random,resource,signal,statistics,subprocess,tempfile,time
R=Path(__file__).resolve().parents[2];CLI=R/'kru';SAMPLES=40
rng=random.Random(2952046)
cases={
 'branch':('fn main()->i32{let a:i32=getc();let b:i32=getc();var x:i32=3;if a>b{x=x+4;}else{x=x+7;}ret x;}',
 'int a=getc1(),b=getc1();int x=3;if(a>b)x+=4;else x+=7;return x;',bytes([3,2])),
 'loop':('fn main()->i32{let a:i32=getc();var x:i32=9;for i in 0..500000{if i<a{x=x+3;}else{x=(x^7)+1;}}ret x;}',
 'int a=getc1();unsigned x=9;for(int i=0;i<500000;i++){if(i<a)x+=3;else x=(x^7)+1;}return x;',bytes([32])),
 'xorshift':('fn main()->u32{let a:i32=getc();var x:u32=123456789;if a>0{x=362436069;}for i in 0..500000{x=x^(x<<13);x=x^(x>>17);x=x^(x<<5);}ret x;}',
 'int a=getc1();unsigned x=123456789;if(a>0)x=362436069;for(int i=0;i<500000;i++){x^=x<<13;x^=x>>17;x^=x<<5;}return x;',bytes([1]))}
decl=''.join(f'let a{i}:i32=getc();' for i in range(12))
ops=''.join(f'x=(x^a{i})+a{i+1};' for i in range(0,12,2))
cdecl=''.join(f'unsigned a{i}=getc1();' for i in range(12))
cops=''.join(f'x=(x^a{i})+a{i+1};' for i in range(0,12,2))
cases['pressure']=(f'fn main()->i32{{{decl}var x:i32=1;for i in 0..200000{{{ops}}}ret x;}}',f'{cdecl}unsigned x=1;for(int i=0;i<200000;i++){{{cops}}}return x;',bytes(range(1,13)))
C_HEAD='''static int getc1(void){unsigned char c=0;long r;__asm__ volatile("syscall":"=a"(r):"a"(0L),"D"(0L),"S"(&c),"d"(1L):"rcx","r11","memory");return r==1?c:-1;}
static unsigned main1(void){'''
C_TAIL='''}\nvoid _start(void){unsigned x=main1();__asm__ volatile("syscall"::"a"(60L),"D"((long)x):"rcx","r11","memory");__builtin_unreachable();}\n'''

def run(args,data=b''):
 return subprocess.run([str(x) for x in args],input=data,capture_output=True,timeout=20,cwd=R)

def summary(vals):
 s=sorted(vals);return {'median_ms':round(statistics.median(s),4),'p95_ms':round(s[math.ceil(.95*len(s))-1],4),'samples':len(s)}

def main():
 results={'release':'R296','host':platform.platform(),'machine':platform.machine(),'benchmark_cpu_affinity':sorted(os.sched_getaffinity(0)),'cpu':next((x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),'unknown'),'gcc_version':run(['gcc','--version']).stdout.decode().splitlines()[0],'notes':['Forty interleaved rounds in deterministic randomized route order, with normal scheduler affinity. Child CPU time is also reported to separate work from scheduling delay. A CPU-0-pinned trial was discarded after large startup/scheduling stalls. Warm wall clock, includes process startup. Compilation excludes assembly rebuild and source-file creation.','Same algorithms and runtime inputs. GCC reference uses freestanding C and Linux inline syscalls, no libc, no LLVM.','Memory: /proc VmHWM/RSS of same-profile instrumented native backend stopped at its publication barrier, excludes CLI. Test-only SIGSTOP affects layout slightly. GCC memory was not measured. wait4 values were discarded because inherited Python high-water marks contaminated native samples.','No GMP or Goose execution benchmark was run. They informed methodology and future gates only.','Typed constant optimization and destination-aware selection for the scalar profile; same-run stack-only and retained R295 references separate algorithm changes from host variation.'],'cases':{}}
 with tempfile.TemporaryDirectory(prefix='kru-r296-bench-') as td:
  d=Path(td)
  memory_tools={}
  for mode,flag in [('r296_opt','C294_TEST_STOP_BEFORE_COMMIT'),('r296_stack','C294_TEST_STOP_BEFORE_COMMIT'),('mature_wide','C294_TEST_STOP_COMMON')]:
   obj=d/(mode+'.o');exe=d/(mode+'.profile')
   cmd=['as','--64','--defsym',flag+'=1','--defsym','KRU_MAX_FUNCTIONS=4096','--defsym','KRU_MAX_INPUT_MIB=4','--defsym','KRU_MAX_OUTPUT_MIB=8','--defsym','KRU_MAX_STRING_BYTES=32778','--defsym','KRU_MAX_LOCALS=4096','--defsym','KRU_SSA_BUDGET_KIB=16384','--defsym','KRU_SSA_NODES=131072','--defsym','KRU_SSA_EDGES=524288','-I',R,'-o',obj,R/'compiler/machine/wide179.S']
   p=run(cmd);assert p.returncode==0,p.stderr
   p=run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',exe,obj]);assert p.returncode==0
   memory_tools[mode]=exe
  for name,(kru,c,inp) in cases.items():
   src=d/(name+'.kru');src.write_text(kru);cf=d/(name+'.c');cf.write_text(C_HEAD+c+C_TAIL)
   old=list((R/'.kru-releases').glob('r295-*'));assert len(old)==1
   paths={m:d/(name+'.'+m+'.elf') for m in ['r296_opt','r296_stack','r295_cfg','mature_wide','gcc_O2']}
   commands={'r296_opt':[CLI,'cfg-native',src,paths['r296_opt']], 'r296_stack':[CLI,'cfg-native',src,paths['r296_stack'],'--stack-only'], 'r295_cfg':[old[0]/'kru','cfg-native',src,paths['r295_cfg']], 'mature_wide':[CLI,'wide-native',src,paths['mature_wide']],
    'gcc_O2':['gcc','-O2','-ffreestanding','-fno-stack-protector','-fno-pie','-no-pie','-nostdlib','-Wl,--build-id=none','-Wl,-z,noexecstack','-s',cf,'-o',paths['gcc_O2']]}
   baseline=None;rows={};compile_times={m:[] for m in commands};runtime_times={m:[] for m in commands};cpu_times={m:[] for m in commands}
   for i in range(SAMPLES+3):
    order=list(commands);rng.shuffle(order)
    for mode in order:
     dest=paths[mode];cmd=commands[mode]
     dest.unlink(missing_ok=True);t=time.perf_counter_ns();p=run(cmd);elapsed=(time.perf_counter_ns()-t)/1e6
     assert p.returncode==0,(name,mode,p.stderr)
     if i>=3:compile_times[mode].append(elapsed)
   for i in range(SAMPLES+3):
    order=list(commands);rng.shuffle(order)
    for mode in order:
     u0=resource.getrusage(resource.RUSAGE_CHILDREN);t=time.perf_counter_ns();output=run([paths[mode]],inp);elapsed=(time.perf_counter_ns()-t)/1e6;u1=resource.getrusage(resource.RUSAGE_CHILDREN)
     cpu_ms=((u1.ru_utime-u0.ru_utime)+(u1.ru_stime-u0.ru_stime))*1000
     assert output.returncode>=0 and output.stdout==b'',(name,mode,output.returncode)
     value=(output.returncode,output.stdout)
     if baseline is None:baseline=value
     assert value==baseline,(name,mode,value,baseline)
     if i>=3:runtime_times[mode].append(elapsed);cpu_times[mode].append(cpu_ms)
   for mode,cmd in commands.items():
    dest=paths[mode];tms=compile_times[mode];rms=runtime_times[mode]
    memory=None
    if mode in memory_tools:
     probe=d/'memory.elf';probe.unlink(missing_ok=True)
     p=subprocess.Popen([str(memory_tools[mode]),str(src),str(probe),'--wide-native' if mode=='mature_wide' else '--cfg-native',*(['--stack-only'] if mode=='r296_stack' else [])],stdin=subprocess.DEVNULL,stdout=subprocess.PIPE,stderr=subprocess.PIPE,cwd=R)
     _,status=os.waitpid(p.pid,os.WUNTRACED);assert os.WIFSTOPPED(status)
     memory={}
     for line in Path(f'/proc/{p.pid}/status').read_text().splitlines():
      if line.split(':',1)[0] in ['VmPeak','VmSize','VmHWM','VmRSS']:memory[line.split(':',1)[0]+'_kib']=int(line.split()[1])
     os.kill(p.pid,signal.SIGCONT);p.communicate(timeout=5);assert p.returncode==0
    image=dest.read_bytes()
    row={'compile':summary(tms),'runtime':summary(rms),'runtime_child_cpu':summary(cpu_times[mode]),'elf_bytes':len(image),'exit_status':baseline[0],'native_backend_memory':memory}
    if mode in ['r296_opt','r296_stack','r295_cfg']:row['generated_stack_frame_bytes']=int.from_bytes(image[259:263],'little')
    rows[mode]=row
   results['cases'][name]=rows
 out=R/'R296-Benchmark-Results.json';out.write_text(json.dumps(results,indent=2)+'\n');print(json.dumps(results,indent=2))

if __name__=='__main__':main()
