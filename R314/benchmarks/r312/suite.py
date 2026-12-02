"""Benchmark four independent public-library workloads and sparse/dense Machine inputs."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import random
import statistics
import subprocess
import sys
import tempfile
import zlib

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r312'))
import test_allocator as alloc

N=131072
M32=(1<<32)-1
M64=(1<<64)-1


def sources(name):
    if name=='ascii_hex':
        mods=[('bytes/ascii','m')];bits=32
        kru='x=x*1664525u32+1013904223u32;let code:=x>>25u32;y=(y*33u32)^m::hex_value(code);'
        c="x=x*1664525u+1013904223u; U32 c=x>>25; U32 f=c|32u; U32 d=(c>=48 && c<=57)?c-48:(f>=97 && f<=102)?f-87:16; y=y*33u^d;"
    elif name=='crc32_ieee':
        mods=[('bytes/crc32','m')];bits=32
        kru='x=x*1664525u32+1013904223u32;y=m::ieee_byte(y,x>>24u32);'
        c='x=x*1664525u+1013904223u; U32 r=~y^(x>>24); for(int b=0;b<8;++b)r=(r>>1)^(0xedb88320u&-(r&1u)); y=~r;'
    elif name=='unsigned_midpoint':
        mods=[('math/u64/mean','m')];bits=64
        kru='x=x*6364136223846793005u64+1u64;y=m::midpoint(x,y);'
        c='x=x*6364136223846793005ull+1; y=x<=y ? x+((y-x)>>1) : x-((x-y)>>1);'
    else:
        mods=[('math/u64/limb','m')];bits=64
        kru='x=x*6364136223846793005u64+1u64;y=m::mul_hi(x,y)^x;'
        c='x=x*6364136223846793005ull+1; y=(U64)(((unsigned __int128)x*y)>>64)^x;'
    expected=[]
    for argc in (1,2):
        x=argc;y=argc
        for _ in range(N):
            if bits==32:
                x=(x*1664525+1013904223)&M32
                if name=='ascii_hex':
                    b=x>>25
                    d=int(chr(b),16) if chr(b) in '0123456789abcdefABCDEF' else 16
                    y=((y*33)^d)&M32
                else:y=zlib.crc32(bytes([x>>24]),y)
            else:
                x=(x*6364136223846793005+1)&M64
                y=(x+y+int(x>y))//2 if name=='unsigned_midpoint' else ((x*y)>>64)^x
        expected.append(y)
    imports=''.join('use std::'+m.replace('/','::')+' as '+a+';\n' for m,a in mods)
    main=f'pub fn main(n:i32)->i32{{var x:=cast<u{bits}>(n);var y:=x;var i:=0u32;while i<{N}u32{{'+kru+'i+=1u32;}'+f'if n==1{{assert_equal(y,{expected[0]}u{bits});ret 19;}}assert_equal(y,{expected[1]}u{bits});ret 19;}}'
    flat=main
    for m,a in mods:flat=flat.replace(a+'::',m.replace('/','::')+'::')
    flat='\n'.join((ROOT/'stdlib'/(m+'.kru')).read_text() for m,a in mods)+'\n'+flat
    native=f'typedef unsigned int U32; typedef unsigned long long U64;\nint entry(int n){{U{bits} x=n,y=x;for(U32 i=0;i<{N};++i){{'+c+f'}}return y==(n==1?{expected[0]}ull:{expected[1]}ull)?19:101;}}'
    return imports+main,flat,native,expected


def run(args, status=0, **kw):
    r=subprocess.run(args,capture_output=True,timeout=45,**kw)
    assert r.returncode==status and not r.stderr,(args,r.stderr)
    return r.stdout


def benchmark(w, rounds):
    cpu=max(os.sched_getaffinity(0));os.sched_setaffinity(0,{cpu})
    gcc=os.getenv('KRU_BENCH_GCC','gcc');clang=os.getenv('KRU_BENCH_CLANG','clang')
    crt=w/'start.S';crt.write_text(json.loads((ROOT/'R309-Benchmarks.json').read_text())['startup_assembly'])
    obj=w/'start.o';run(['as','--64',crt,'-o',obj])
    timer=w/'clock';run([gcc,'-O2',ROOT/'benchmarks/r310/time_child.c','-o',timer])
    meter=w/'rss';run([gcc,'-O2',ROOT/'benchmarks/r296/measure_child.c','-o',meter])
    flags=['-O3','-march=x86-64','-mtune=generic','-ffreestanding','-fno-stack-protector',
           '-fno-asynchronous-unwind-tables','-ffunction-sections','-fdata-sections','-nostdlib','-fno-pie',
           '-static','-s','-Wl,--build-id=none,--gc-sections,-z,nosectionheader,-z,noexecstack',
           '-Wl,-T,'+str(ROOT/'benchmarks/r303/compact.ld')]
    old,=(ROOT/'.kru-releases').glob('r311-*/kru')
    new=ROOT/'kru';rng=random.Random(312)
    result={'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),
            'logical_cpu':cpu,'rounds':rounds,'iterations':N,'c_flags':flags,'startup':crt.read_text(),
            'versions':{k:run([v,'--version']).decode().splitlines()[0] for k,v in [('gcc',gcc),('clang',clang),('old',old),('new',new)]},'library':{},'machine':{}}
    for name in ['ascii_hex','crc32_ieee','unsigned_midpoint','multiply_high']:
        public,flat,c,expected=sources(name)
        for suffix,source in [('kru',public),('flat.kru',flat),('c',c)]:(w/('test.'+suffix)).write_text(source)
        cmds={'r311-flat':[old,'build','--compact',w/'test.flat.kru'],'r312-flat':[new,'build','--compact',w/'test.flat.kru'],
              'r312-import':[new,'build','--compact',w/'test.kru'],'gcc':[gcc,*flags,w/'test.c',obj,'-o'],'clang':[clang,*flags,w/'test.c',obj,'-o']}
        rows={}
        for k,cmd in cmds.items():
            dest=w/k;run([*cmd,dest])
            for args in ([],['x']):assert run([dest,*args],19)==b''
            rows[k]={'bytes':dest.stat().st_size,'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'build_ms':[],'run_ms':[],'compile_peak_kib':[]}
            dest.unlink()
            for _ in range(3):
                rows[k]['compile_peak_kib'].append(int(run([meter,*cmd,dest])))
                dest.unlink()
        assert len({rows[k]['sha256'] for k in rows if k.startswith('r3')})==1
        order=list(cmds)
        for _ in range(rounds):
            rng.shuffle(order)
            for k in order:
                dest=w/k;rows[k]['build_ms'].append(int(run([timer,*cmds[k],dest]))/1e6)
                assert hashlib.sha256(dest.read_bytes()).hexdigest()==rows[k]['sha256']
                rows[k]['run_ms'].append(int(run([timer,dest],19))/1e6);dest.unlink()
        for row in rows.values():
            for f in ('run_ms','build_ms','compile_peak_kib'):row['median_'+f]=statistics.median(row[f])
        result['library'][name]={'routes':rows,'expected':expected,'kru':public,'c':c}
    # Time the exact same verified Machine packets. A separate child writes
    # each image to /dev/null so the timing channel never carries ELF bytes.
    runner=w/'stage'
    ccsrc=w/'stage.c';ccsrc.write_text('''#include <fcntl.h>
#include <unistd.h>
int main(int n,char**v){
 if(n!=3)return 1;
 int in=open(v[2],O_RDONLY),out=open("/dev/null",O_WRONLY);
 if(in<0||out<0||dup2(in,0)<0||dup2(out,1)<0)return 1;
 execl(v[1],v[1],(char*)0);
 return 1;
}
''')
    run([gcc,'-O2',ccsrc,'-o',runner])
    for name,n in [('low_pressure',5),('cross_word',65),('high_pressure',240),('branch_loop',0)]:
        body=alloc.pressure(n) if n else None
        if n:packet=alloc.fullword_packet(body,0x123456789abcdef0,alloc.model.reference(body,0x123456789abcdef0))
        else:
            records,sz=alloc.model.make(17);packet=alloc.model.encode(alloc.remap(records,sz,17),255)
        inp=w/'body';inp.write_bytes(packet)
        oldstage=old.parent/'kru-machine';newstage=ROOT/'.kru-current/kru-machine'
        image=run([newstage],input=packet);assert image==run([oldstage],input=packet)
        routes={'r311':oldstage,'r312':newstage};order=list(routes);samples={k:[] for k in routes}
        for _ in range(rounds):
            rng.shuffle(order)
            for k in order:samples[k].append(int(run([timer,runner,routes[k],inp]))/1e6)
        result['machine'][name]={'elf_bytes':len(image),'sha256':hashlib.sha256(image).hexdigest(),
                               'samples_ms':samples,'median_ms':{k:statistics.median(v) for k,v in samples.items()}}
    return result


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('output',type=Path)
    p.add_argument('--rounds',type=int,default=31)
    a=p.parse_args()
    if a.rounds<1:p.error('rounds must be positive')
    with tempfile.TemporaryDirectory(prefix='kru312-bench-') as d:
        a.output.write_text(json.dumps(benchmark(Path(d),a.rounds),indent=2)+'\n')
