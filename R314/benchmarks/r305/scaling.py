"""Exercise equivalent generated modules, with independent exact 32-bit results."""
import argparse
import importlib.util
import hashlib
import json
import os
from pathlib import Path
import random
import statistics
import struct
import subprocess
import tempfile
import time

MASK = (1 << 32)-1
TRIPS = 257
SEEDS = (0, 1, 37, 127, 128, 254, 255, -1)


def sources(stages, harness):
    kru, c = [], []
    kbody = ['var x:i32=getc()&255;']
    cbody = ['u32 x=getbyte()&255;']
    for i in range(stages):
        a = 3 + 2*(i%31)
        b = 17 + 2*i
        kru.extend([f'fn leaf{i}(x:i32)->i32{{ret x*{a}+{b};}}',
                    f'fn stage{i}(x:i32)->i32{{var y:i32=x;for t in 0..{TRIPS}{{y=leaf{i}(y);}}ret y;}}'])
        c.extend([f'static u32 leaf{i}(u32 x){{return x*{a}u+{b}u;}}',
                  f'static u32 stage{i}(u32 x){{for(u32 t=0;t<{TRIPS};++t)x=leaf{i}(x);return x;}}'])
        kbody.append(f'x=stage{i}(x);')
        cbody.append(f'x=stage{i}(x);')
    kru.extend([harness['source'].split('fn show',1)[1].split('fn main',1)[0]])
    kru[-1] = 'fn show'+kru[-1]
    kru.append('fn main()->i32{' + ''.join(kbody)+'ret show(x);}')
    # Use the same byte I/O, static process entry and exit as the main scorecard.
    chead = harness['reference_c'].split('static u32 mix',1)[0]
    c.insert(0,chead)
    c.append('int bench_main(void){'+''.join(cbody)+'return show(x);}')
    return '\n'.join(kru)+'\n','\n'.join(c)+'\n'


def oracle(stages, seed):
    word=seed&255
    for i in range(stages):
        for _ in range(TRIPS):
            word=(word*(3+2*(i%31))+17+2*i)&MASK
    return struct.pack('<I',word)


def invoke(argv, data=b''):
    start=time.monotonic_ns()
    child=subprocess.run(argv,input=data,capture_output=True,timeout=90)
    return child,(time.monotonic_ns()-start)/1e6


def measure(root, scorecard, size, rounds, directory, harness, releases=("r305","r304"), compact=False):
    directory.mkdir()
    src, ref=sources(size, scorecard['cases']['affine_helper'])
    kpath=directory/'main.kru'
    cpath=directory/'main.c'
    kpath.write_text(src)
    cpath.write_text(ref)
    flags=scorecard['cases']['affine_helper']['compiler_flags']
    current, previous = releases
    old=next((root/'.kru-releases').glob(previous+'-*'))/'kru'
    drivers={current:[root/'kru','cfg-native',kpath],previous:[old,'cfg-native',kpath],
             'gcc-O3':[os.environ.get('KRU_BENCH_GCC','gcc'),'-O3',*flags,cpath,'-o'],
             'clang-O3':[os.environ.get('KRU_BENCH_CLANG','clang'),'-O3',*flags,cpath,'-o']}
    if compact:
        compact_flags=['-ffunction-sections','-fdata-sections','-Wl,--gc-sections,-z,nosectionheader',
                       '-Wl,-T,'+str(root/'benchmarks/r303/compact.ld')]
        for name in ('gcc','clang'):
            cc=drivers[name+'-O3'][0]
            for level in ('O3','Oz'):
                drivers[name+'-'+level+'-compact']=[cc,'-'+level,*flags,*compact_flags,cpath,'-o']
    vectors=[(b'' if x<0 else bytes([x]),oracle(size,x)) for x in SEEDS]
    result={'stages':size,'source_functions':2*size+2,'loop_iterations_if_unsummarized':TRIPS*size,
            'kru_source_bytes':len(src.encode()),'c_source_bytes':len(ref.encode()),
            'expected':{x.hex():y.hex() for x,y in vectors},'routes':{}}
    if compact:
        result['commands']={key:[str(arg).replace(str(directory)+'/','').replace(str(root)+'/','') for arg in cmd] for key,cmd in drivers.items()}
    rng=random.Random(304+size)
    times={k:[] for k in drivers}
    runtimes={k:[] for k in drivers}
    for number in range(rounds+1):
        order=list(drivers)
        rng.shuffle(order)
        for name in order:
            exe=directory/(name+'.elf')
            exe.unlink(missing_ok=True)
            p,elapsed=invoke([*drivers[name],exe])
            if p.returncode:
                assert p.returncode>0 and p.stderr and not exe.exists() and not p.stdout,(size,name,p)
                outcome={'status':'rejected','returncode':p.returncode,'stderr':p.stderr.decode(errors='replace')}
                assert name.startswith('r'),(size,name,outcome)
            else:
                assert not p.stderr or name.startswith(('gcc-','clang-')),(size,name,p.stderr)
                for data,want in vectors:
                    answer,run_ms=invoke([exe],data)
                    if number and data==bytes([37]):runtimes[name].append(run_ms)
                    assert (answer.returncode,answer.stdout,answer.stderr)==(19,want,b''),(size,name,data,want,answer)
                image=exe.read_bytes()
                outcome={'status':'passed','elf_bytes':len(image),'image_sha256':hashlib.sha256(image).hexdigest()}
            if number:
                assert outcome==result['routes'][name]
                times[name].append(elapsed)
            else:
                result['routes'][name]=outcome
    for name,item in result['routes'].items():
        item['raw_compile_or_rejection_ms']=times[name]
        item['median_compile_or_rejection_ms']=statistics.median(times[name])
        if item['status']=='passed':
            item['raw_full_process_ms']=runtimes[name]
            item['median_full_process_ms']=statistics.median(runtimes[name])
            sample=directory/(name+'-sample.elf')
            h,_=invoke([directory.parent/'rss',*drivers[name],sample])
            assert h.returncode==0 and sample.read_bytes()==(directory/(name+'.elf')).read_bytes()
            item['compile_wait4_maxrss_kib']=int(h.stdout)
            item['runtime_memory_at_first_read']=harness.memory_at_input(sample,oracle(size,1))
    if result['routes'][current]['status']=='passed':
        graph=directory/'loops'
        p,_=invoke([root/'kru','emit-cfg-loops',kpath,graph])
        assert p.returncode==0,(size,p.stderr)
        blob=graph.read_bytes()
        signature,version,mode,count=struct.unpack_from('<8s3I',blob)
        assert (signature,version,mode,count)==(b'KSMD303!',1,4,2*size+2)
        summaries=0
        for i in range(count):
            _,_,offset,length=struct.unpack_from('<4I',blob,20+16*i)
            assert length>=24 and blob[offset:offset+8]==b'KLOP297!'
            summaries+=struct.unpack_from('<I',blob,offset+20)[0]
        assert summaries==size,(size,summaries)
        result[current+'_verified_loop_summaries']=summaries
        result['backend_memory_kib']=harness.base.mem_snapshot(directory,kpath)
    return result


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('kru_root',type=Path)
    parser.add_argument('output',type=Path)
    parser.add_argument('--rounds',type=int,default=7)
    args=parser.parse_args()
    if args.rounds<1:parser.error('at least one timing round required')
    root=args.kru_root.resolve()
    os.sched_setaffinity(0,{min(os.sched_getaffinity(0))})
    scorecard=json.loads((root/'R304-Inline-Benchmarks.json').read_text())
    results={'scope':'Generated affine stages on the Linux x86-64 host. Warm compile-to-ELF median or diagnosed rejection time. Eight complete output vectors per successful build. No size-tuned link flags in this scaling experiment. One CPU, interleaved configurations and two separate Kru builds.',
        'measured_rounds':args.rounds,'compiler_versions':{**scorecard['versions'], 'kru':invoke([root/'kru','--version'])[0].stdout.decode().strip()},
        'templates_source':'benchmarks/r305/scaling.py and R304-Inline-Benchmarks.json in the R304 kit','results':[]}
    with tempfile.TemporaryDirectory(prefix='kru304-scale-') as tmp:
        spec=importlib.util.spec_from_file_location('call_benchmark',root/'benchmarks/r304/calls.py')
        harness=importlib.util.module_from_spec(spec)
        spec.loader.exec_module(harness)
        q,_=invoke([os.environ.get('KRU_BENCH_GCC','gcc'),'-O2',root/'benchmarks/r296/measure_child.c','-o',Path(tmp)/'rss'])
        assert q.returncode==0,q.stderr
        for n in (1,8,32,125,126,128,256):
            item=measure(root,scorecard,n,args.rounds,Path(tmp)/str(n),harness)
            assert item['routes']['r305']['status']=='passed' and item['r305_verified_loop_summaries']==n
            results['results'].append(item)
            args.output.write_text(json.dumps(results,indent=2)+'\n')
            print(n,{k:v['status'] for k,v in item['routes'].items()},flush=True)
