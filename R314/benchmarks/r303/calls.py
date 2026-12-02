#!/usr/bin/env python3
"""End-to-end scalar call benchmark. The C compilers may inline, specialize or transform recursion."""
from pathlib import Path
import argparse,hashlib,json,math,os,platform,random,shutil,signal,statistics,struct,subprocess,tempfile,time

ROOT=Path(__file__).resolve().parents[2]
MASK=(1<<32)-1
KOUT='fn show(x:i32)->i32{putc(x&255);putc((x>>8)&255);putc((x>>16)&255);putc((x>>24)&255);ret 19;}'
# Matching read/write byte syscalls, same retry and EOF behavior, no libc startup.
CHEAD=r'''
typedef unsigned u32;
static long byteio(long n,long fd, char *p) {
 long r;
 do { __asm__ volatile("syscall":"=a"(r):"0"(n),"D"(fd),"S"(p),"d"(1L):"rcx","r11","memory"); } while(r==-4);
 return r;
}
static int getbyte(void){char c;return byteio(0,0,&c)==1?(unsigned char)c:-1;}
static int show(u32 x){for(unsigned i=0;i<4;i++){char c=x>>(8*i);byteio(1,1,&c);}return 19;}
__asm__(".text\n.globl _start\n_start:\ncall bench_main\nmov %eax,%edi\nmov $60,%eax\nsyscall\n");
'''
KERNELS={
    'recursive_fibonacci':('fn f(n:i32)->i32{if n<2{ret n;}ret f(n-1)+f(n-2);}',
        'ret show(f(29+(getc()&3)));',
        'static u32 f(u32 n){return n<2?n:f(n-1)+f(n-2);}',
        'return show(f(29+(getbyte()&3)));'),
    'tail_accumulator':('fn f(n:i32,a:i32)->i32{if n<1{ret a;}ret f(n-1,a*33+n);}',
        'ret show(f(1000000+(getc()&7),7));',
        'static u32 f(u32 n,u32 a){return n<1?a:f(n-1,a*33+n);}',
        'return show(f(1000000+(getbyte()&7),7));'),
    'loop_call':('fn mix(x:i32,k:i32)->i32{let a:i32=x^(x<<13);let b:i32=a^((a>>9)&8388607);ret (b^(b<<5))+k;}',
        'var x:i32=getc()&255;for i in 0..500000{x=mix(x,i);}ret show(x);',
        'static u32 mix(u32 x,u32 k){u32 a=x^(x<<13);u32 b=a^(a>>9);return (b^(b<<5))+k;}',
        'u32 x=getbyte()&255;for(u32 i=0;i<500000;i++)x=mix(x,i);return show(x);')
}
def oracle(name,byte):
    if name=='recursive_fibonacci':
        a,b=0,1
        for _ in range(29+(byte&3)):a,b=b,a+b
        return a
    if name=='tail_accumulator':
        a=7
        for n in range(1000000+(byte&7),0,-1):a=(a*33+n)&MASK
        return a
    x=byte & 255
    for i in range(500000):
        x=(x^(x<<13))&MASK;x^=x>>9;x=((x^(x<<5))+i)&MASK
    return x

def run(args,data=b''):
    start=time.perf_counter_ns()
    q=subprocess.run(args,input=data,capture_output=True,timeout=45)
    return q,(time.perf_counter_ns()-start)/1e6

def stats(xs):
    return {'median_ms':statistics.median(xs),'raw_ms':xs}

def mem_snapshot(d,source):
    probe=d/'memory-probe'
    if not probe.exists():
        obj=d/'memory.o'
        profile=['KRU_MAX_FUNCTIONS=4096','KRU_MAX_INPUT_MIB=4','KRU_MAX_OUTPUT_MIB=8','KRU_MAX_STRING_BYTES=32778','KRU_MAX_LOCALS=4096','KRU_SSA_BUDGET_KIB=16384','KRU_SSA_NODES=131072','KRU_SSA_EDGES=524288']
        for args in (['as','--64','--defsym','C294_TEST_STOP_BEFORE_COMMIT=1',*[w for sym in profile for w in ('--defsym',sym)],'-I',ROOT,'-o',obj,ROOT/'compiler/machine/wide179.S'],
                     ['ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',probe,obj]):
            q,_=run(args);assert q.returncode==0,q.stderr
    output=d/'mem-out'
    p=subprocess.Popen([probe,source,output,'--cfg-native'],stdout=subprocess.PIPE,stderr=subprocess.PIPE)
    try:
        _,s=os.waitpid(p.pid,os.WUNTRACED);assert os.WIFSTOPPED(s) and not output.exists()
        return {k:int(v.split()[0]) for k,v in (x.split(':',1) for x in Path(f'/proc/{p.pid}/status').read_text().splitlines() if ':' in x) if k in ('VmPeak','VmSize','VmRSS','VmHWM')}
    finally:
        p.kill();p.communicate()

def compare(d,samples,previous_release=None, kernels=None, word_oracle=oracle, sample_image=None):
    gcc=os.environ.get('KRU_BENCH_GCC','gcc');clang=os.environ.get('KRU_BENCH_CLANG','clang')
    if os.environ.get('KRU_BENCH_CLANG_LD'):
        os.environ['LD_LIBRARY_PATH']=os.environ['KRU_BENCH_CLANG_LD']+(':'+os.environ['LD_LIBRARY_PATH'] if os.environ.get('LD_LIBRARY_PATH') else '')
    if hasattr(os,'sched_getaffinity'):
        cpu=min(os.sched_getaffinity(0));os.sched_setaffinity(0,{cpu})
    else:cpu=None
    result={'versions':{},'pinned_logical_cpu':cpu,'kernel':platform.release(),'cpu_model':next((x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),None),'cases':{},
            'scope':'Warm source-to-static-ELF wall time and end-to-end process runtime, single CPU, process launch included. RSS snapshot KiB is instrumented Kru backend only. wait4 VmHWM is per-process maximum, not concurrent tree peak.','rounds':samples,'seed':303443}
    rng=random.Random(303443)
    for name,cmd in [('gcc',gcc),('clang',clang),('kru',ROOT/'kru')]:
        q,_=run([cmd,'--version']);assert q.returncode==0,q.stderr
        result['versions'][name]=q.stdout.decode().splitlines()[0]
    helper=d/'measure_rss'
    q,_=run([gcc,'-O2',ROOT/'benchmarks/r296/measure_child.c','-o',helper]);assert not q.returncode
    old=next((ROOT/'.kru-releases').glob('r302-*'))/'kru'
    flags=['-march=x86-64','-mtune=generic','-ffreestanding','-fno-stack-protector','-fno-unwind-tables','-fno-asynchronous-unwind-tables','-nostdlib','-static','-no-pie','-Wl,--build-id=none,-z,noexecstack','-s']
    for name,(kf,km,cf,cm) in (KERNELS if kernels is None else kernels).items():
        src=d/(name+'.kru');src.write_text(kf+KOUT+'fn main()->i32{'+km+'}')
        c=d/(name+'.c');c.write_text(CHEAD+cf+'\nint bench_main(void){'+cm+'}')
        commands={'kru':[ROOT/'kru','cfg-native',src,d/'kru'],'r302-wide':[old,'wide-native',src,d/'r302-wide']}
        if previous_release:
            previous=next((ROOT/'.kru-releases').glob(previous_release+'-*'))/'kru'
            commands[previous_release]=[previous,'cfg-native',src,d/previous_release]
        for key,cc in [('gcc',gcc),('clang',clang)]:
            for opt in ['O2','O3','Os','Oz-compact','O3-compact']:
                route=key+'-'+opt
                compact=['-ffunction-sections','-fdata-sections','-Wl,--gc-sections,-z,nosectionheader','-Wl,-T,'+str(ROOT/'benchmarks/r303/compact.ld')] if opt.endswith('-compact') else []
                commands[route]=[cc,'-'+opt.split('-')[0],*flags,*compact,c,'-o',d/route]
        clocks={k:{'compile':[],'execute':[]} for k in commands}
        vectors={x:struct.pack('<I',word_oracle(name,x[0] if x else -1)) for x in (b'\1',b'\x06',b'')}
        # Validate every resulting program before any timed rounds. R302-wide
        # lacks guaranteed sibling recursion resource usage; preserve failures.
        excluded={}
        for key,argv in list(commands.items()):
            out=d/key;out.unlink(missing_ok=True);q,_=run(argv)
            if q.returncode:
                assert key=='r302-wide',(key,q.stderr);excluded[key]={'phase':'compile','status':q.returncode,'stderr':q.stderr.decode()};del commands[key];continue
            for data,want in vectors.items():
                q,_=run([out],data)
                if (q.returncode,q.stdout)!=(19,want):
                    assert key=='r302-wide',(key,name,data,q,want)
                    excluded[key]={'phase':'execution','status':q.returncode,'input':data.hex(),'actual':q.stdout.hex(),'expected':want.hex()}
                    del commands[key];break
        for dimension in ('compile','execute'):
            for r in range(samples+2):
                order=list(commands);rng.shuffle(order)
                for key in order:
                    out=d/key
                    if dimension=='compile':
                        out.unlink();q,dt=run(commands[key]);assert q.returncode==0,(key,q)
                    else:
                        q,dt=run([out],b'\1');assert(q.returncode,q.stdout)==(19,vectors[b'\1'])
                    if r>=2:clocks[key][dimension].append(dt)
        rows={}
        for key,argv in commands.items():
            out=d/key;b=out.read_bytes();out.unlink()
            q,_=run([helper,*argv]);assert q.returncode==0,(key,q)
            rows[key]={k:stats(v) for k,v in clocks[key].items()}
            phoff=struct.unpack_from('<Q',b,32)[0];stride,num=struct.unpack_from('<HH',b,54)
            segments=[struct.unpack_from('<IIQQQQQQ',b,phoff+i*stride) for i in range(num)]
            assert not any(row[0]==3 or row[0]==1 and row[1]&3==3 for row in segments)
            assert any(row[0]==0x6474e551 and row[1]&1==0 for row in segments)
            rows[key].update(load_file_bytes=sum(row[5] for row in segments if row[0]==1),elf_bytes=len(b),image_sha256=hashlib.sha256(b).hexdigest(),compile_wait4_maxrss_kib=int(q.stdout))
            if sample_image is not None:
                assert out.read_bytes()==b,(name,key,'rebuild differs from timed image')
                rows[key]['runtime_memory_at_first_read']=sample_image(out,vectors[b'\1'])
        result['cases'][name]={'rows':rows,'excluded':excluded,'backend_memory_kib':mem_snapshot(d,src),
            'expected_stdout_hex':{k.hex():v.hex() for k,v in vectors.items()},'compiler_flags':flags,'commands':{k:[str(part).replace(str(d)+'/','').replace(str(ROOT)+'/','') for part in cmd] for k,cmd in commands.items()},'source':src.read_text(),'reference_c':c.read_text()}
    return result

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--rounds',type=int,default=21);parser.add_argument('--output',type=Path,required=True);parser.add_argument('--previous-release',choices=['r303']);args=parser.parse_args()
    if args.rounds<1:parser.error('positive round count required')
    d=Path(tempfile.mkdtemp(prefix='kru303-bench-'))
    try:result=compare(d,args.rounds,args.previous_release)
    except BaseException:print('Benchmark inputs retained in',d,flush=True);raise
    else:shutil.rmtree(d);args.output.write_text(json.dumps(result,indent=2)+'\n')
