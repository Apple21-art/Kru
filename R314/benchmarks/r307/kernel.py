"""Time production Kru function bytes against equivalent polynomial powering in C."""
from pathlib import Path
import argparse
import hashlib
import json
import os
import random
import statistics
import struct
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r307'))
from test_recurrence import CLI, checked, compile_file, fixture, probe_compiler

HOST=r'''
#include <stdint.h>
#include <stdio.h>
#include <time.h>
typedef TYPE word;
extern word sequence(word);
static uint64_t args[2048], expected[2048];
int main(void) {
    if(fread(args,sizeof(args),1,stdin)!=1 || fread(expected,sizeof(expected),1,stdin)!=1)return 2;
    for(unsigned i=0;i<2048;i++) if(sequence((word)args[i])!=expected[i])return 3;
    struct timespec a,b;
    uint64_t sum=0;
    if(clock_gettime(CLOCK_MONOTONIC,&a))return 4;
    for(unsigned j=0;j<16;j++)
        for(unsigned i=0;i<2048;i++) sum+=sequence((word)args[i]);
    if(clock_gettime(CLOCK_MONOTONIC,&b))return 5;
    uint64_t ns=(uint64_t)(b.tv_sec-a.tv_sec)*1000000000+(b.tv_nsec-a.tv_nsec);
    uint64_t out[2]={ns,sum};
    return fwrite(out,sizeof(out),1,stdout)==1?0:6;
}
'''
def reference(width,p,q,m,b,t):
    return f'''#include <stdint.h>
typedef uint{width}_t word;
word sequence(word n) {{
    if(n<{t}) return (word){m}*n+{b};
    word k=n-({t}-2u),u=1,v=0;
    int bit=(int)({width}-1)-__builtin_clz{'ll' if width==64 else ''}(k);
    while(--bit>=0){{
        word a=u*((word){p}*u+v+v), z=(word){q}*u*u+v*v;
        if((k>>bit)&1){{u=(word){p}*a+z;v=(word){q}*a;}}else{{u=a;v=z;}}
    }}
    return u*(word){(m*(t-1)+b)%(1<<width)}+v*(word){(m*(t-2)+b)%(1<<width)};
}}'''

def main(d,rounds):
    cpu=min(os.sched_getaffinity(0));os.sched_setaffinity(0,{cpu})
    gcc=os.getenv('KRU_BENCH_GCC','gcc');clang=os.getenv('KRU_BENCH_CLANG','clang')
    probe=probe_compiler(d)
    report={'cpu':cpu,'rounds':rounds,'calls_per_timed_region':32768,
            'scope':'Per-function benchmark with common separately compiled GCC harness, fixed x86-64 generic -O3 reference functions, no LTO, same register ABI, hot input arrays. Monotonic clock on 16 passes of 2048 calls. Each input and output is checked individually before timing. No compiler or process launch time in the timed region. The C functions implement the same polynomial algorithm explicitly.',
            'versions':{k:checked([v,'--version']).decode().splitlines()[0] for k,v in [('gcc',gcc),('clang',clang),('kru',CLI)]},'cases':{}}
    for name,tag,width,p,q,m,b,t in [('fibonacci32',4,32,1,1,1,0,2),('weighted64',3,64,5,3,13,7,7)]:
        folder=d/name;folder.mkdir()
        raw,_,_,oracle=fixture(tag,p,q,m,b,t,3,(1<<width)-1)
        src=folder/'input.ir';src.write_bytes(raw)
        prod=folder/'production.elf'
        blob=compile_file(CLI,'cfg-native',src,prod)
        mapped=folder/'mapped.elf'
        rows=list(struct.iter_unpack('<II',checked([probe,src,mapped,'--cfg-native'])))
        assert blob==mapped.read_bytes()
        offset,size=rows[1]
        (folder/'body.S').write_text(f'.text\n.globl sequence\n.type sequence,@function\nsequence:\n.incbin "{prod}",{offset},{size}\n.size sequence,.-sequence\n.section .note.GNU-stack,"",@progbits\n')
        code=reference(width,p,q,m,b,t)
        (folder/'ref.c').write_text(code)
        (folder/'host.c').write_text(HOST.replace('TYPE',f'uint{width}_t'))
        flags=['-O3','-march=x86-64','-mtune=generic','-fno-lto']
        checked([gcc,*flags,'-c',folder/'host.c','-o',folder/'host.o'])
        sizes={}
        for route,cc in [('kru',gcc),('gcc',gcc),('clang',clang)]:
            obj=folder/(route+'.o')
            checked([cc,*flags,'-c',folder/('body.S' if route=='kru' else 'ref.c'),'-o',obj])
            nm=checked(['nm','-S',obj]).decode().splitlines()
            sizes[route]=int(next(r.split()[1] for r in nm if r.split()[-1]=='sequence'),16)
            checked([gcc,folder/'host.o',obj,'-o',folder/route])
        assert sizes['kru']==size
        case={'c_reference':code,'flags':flags,'body_bytes':sizes,'image_sha256':hashlib.sha256(blob).hexdigest(),'domains':{}}
        for domain in ('0_to_63','full_width'):
            rng=random.Random(307+width)
            ns={k:[] for k in sizes}
            inputs=[rng.randrange(64) if domain=='0_to_63' else rng.getrandbits(width) for _ in range(2048)]
            want=[oracle(n) for n in inputs]
            data=struct.pack('<4096Q',*inputs,*want)
            expected=16*sum(want)&((1<<64)-1)
            for i in range(rounds+1):
                order=list(sizes);rng.shuffle(order)
                for route in order:
                    result=checked([folder/route],data=data)
                    elapsed,got=struct.unpack('<QQ',result)
                    assert got==expected and elapsed>0,(domain,route,got,expected)
                    if i:ns[route].append(elapsed/32768)
            case['domains'][domain]={'input_and_expected_sha256':hashlib.sha256(data).hexdigest(),'batch_checksum':expected,
                                      'raw_ns_per_call':ns,'median_ns_per_call':{k:statistics.median(v) for k,v in ns.items()}}
        report['cases'][name]=case
    return report

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--output',required=True,type=Path)
    parser.add_argument('--rounds',type=int,default=21)
    args=parser.parse_args()
    if args.rounds<1:parser.error('positive round count required')
    with tempfile.TemporaryDirectory(prefix='kru307-kernel-') as tmp:report=main(Path(tmp),args.rounds)
    args.output.write_text(json.dumps(report,indent=2)+'\n')
