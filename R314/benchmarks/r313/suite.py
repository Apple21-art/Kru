"""Time the public compiler and generated programs with identical inputs and startup."""
import argparse
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import random
import statistics
import tempfile

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('baseline', ROOT/'benchmarks/r312/suite.py')
baseline = importlib.util.module_from_spec(spec)
spec.loader.exec_module(baseline)
run = baseline.run


def alternatives(name, reference):
    if name == 'ascii_hex':
        old = 'U32 f=c|32u; U32 d=(c>=48 && c<=57)?c-48:(f>=97 && f<=102)?f-87:16;'
        assert old in reference
        return {'range':reference.replace(old,'U32 a=c-48u,b=(c|32u)-97u; U32 d=a<=9?a:b<=5?b+10:16;')}
    if name != 'crc32_ieee':
        return {}
    old = 'U32 r=~y^(x>>24); for(int b=0;b<8;++b)r=(r>>1)^(0xedb88320u&-(r&1u)); y=~r;'
    assert old in reference
    table = []
    for byte in range(256):
        v = byte
        for _ in range(8):
            v = (v>>1) ^ (0xedb88320 if v&1 else 0)
        table.append(str(v)+'u')
    packed = ('U32 r=~y,b=(r^(x>>24))&255u,q=(b^(b<<6))&255u; '
              'y=~(r>>8)^((q*263169u)>>2)^(q*1052674u)^(q*4202500u)^(q*8404992u)^(q<<17)^(q<<19)^(q<<24);')
    return {'packed':reference.replace(old,packed),
            'table':'static const unsigned table[256]={'+','.join(table)+'};\n'+reference.replace(old,'U32 r=~y;y=~((r>>8)^table[(r^(x>>24))&255u]);')}


def bench(w, rounds):
    cpu=max(os.sched_getaffinity(0))
    os.sched_setaffinity(0,{cpu})
    gcc=os.getenv('KRU_BENCH_GCC','gcc')
    clang=os.getenv('KRU_BENCH_CLANG','clang')
    crt=w/'start.S'
    crt.write_text(json.loads((ROOT/'R309-Benchmarks.json').read_text())['startup_assembly'])
    obj=w/'start.o'
    run(['as','--64',crt,'-o',obj])
    timer=w/'timer'
    meter=w/'rss'
    run([gcc,'-O2',ROOT/'benchmarks/r310/time_child.c','-o',timer])
    run([gcc,'-O2',ROOT/'benchmarks/r296/measure_child.c','-o',meter])
    flags=['-O3','-march=x86-64','-mtune=generic','-ffreestanding','-fno-stack-protector',
           '-fno-asynchronous-unwind-tables','-ffunction-sections','-fdata-sections','-nostdlib','-fno-pie',
           '-static','-s','-Wl,--build-id=none,--gc-sections,-z,nosectionheader,-z,noexecstack',
           '-Wl,-T,'+str(ROOT/'benchmarks/r303/compact.ld')]
    old,=(ROOT/'.kru-releases').glob('r312-*/kru')
    new=ROOT/'kru'
    result={'versions':{k:run([v,'--version']).decode().splitlines()[0] for k,v in
                        [('gcc',gcc),('clang',clang),('new',new),('old',old)]},
            'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),
            'cpu_number':cpu,'c_flags':flags,'rounds':rounds,'iterations':baseline.N,'startup':crt.read_text(),'workloads':{}}
    rng=random.Random(313)
    for name in ['ascii_hex','crc32_ieee','unsigned_midpoint','multiply_high']:
        public,_,c,expected=baseline.sources(name)
        src=w/'source.kru'
        src.write_text(public)
        cmds={'R312':[old,'build','--compact',src],'R313-compact':[new,'build','--compact',src],
              'R313-speed':[new,'build','--speed',src]}
        cs={'baseline':c,**alternatives(name,c)}
        for variant,body in cs.items():
            inputfile=w/(variant+'.c')
            inputfile.write_text(body)
            for key,compiler in [('gcc',gcc),('clang',clang)]:
                cmds[key+'-'+variant]=[compiler,*flags,inputfile,obj,'-o']
        rows={}
        for k,cmd in cmds.items():
            out=w/k
            run([*cmd,out])
            for args in ([],['x']):run([out,*args],19)
            rows[k]={'bytes':out.stat().st_size,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),
                     'run_ms':[],'build_ms':[],'peak_build_kib':[]}
            out.unlink()
            for _ in range(3):
                rows[k]['peak_build_kib'].append(int(run([meter,*cmd,out])))
                out.unlink()
        order=list(cmds)
        for _ in range(rounds):
            rng.shuffle(order)
            for k in order:
                out=w/k
                rows[k]['build_ms'].append(int(run([timer,*cmds[k],out]))/1e6)
                assert hashlib.sha256(out.read_bytes()).hexdigest()==rows[k]['sha256']
                rows[k]['run_ms'].append(int(run([timer,out],19))/1e6)
                out.unlink()
        for row in rows.values():
            for metric in ('build_ms','run_ms','peak_build_kib'):
                row['median_'+metric]=statistics.median(row[metric])
        result['workloads'][name]={'routes':rows,'expected':expected,'kru_source':public,'c_sources':cs}
    return result


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output',type=Path)
    parser.add_argument('--rounds',type=int,default=31)
    args=parser.parse_args()
    if args.rounds<1:parser.error('rounds must be positive')
    with tempfile.TemporaryDirectory(prefix='kru313-bench-') as tmp:
        args.output.write_text(json.dumps(bench(Path(tmp),args.rounds),indent=2)+'\n')
