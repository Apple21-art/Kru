"""Exercise the native public compiler, standalone Machine stage and publication."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from collections import Counter
import argparse
import json
import os
import shutil
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
OLD,=sorted((ROOT/'.kru-releases').glob('r309-*/kru'))
COUNTS=Counter()

def run(cmd, *, env=None):
    return subprocess.run(cmd,capture_output=True,timeout=30,env=env)

def expect(cmd,status=0,env=None):
    r=run(cmd,env=env)
    assert (r.returncode,r.stdout,r.stderr)==(status,b'',b''),(cmd,r)
    return r

def main(w, guest):
    ref=json.loads((ROOT/'R309-Benchmarks.json').read_text())
    for name,case in ref['cases'].items():
        src=w/(name+'.kru');src.write_text(case['kru_source'])
        machine=w/(name+'.machine');expect([KRU,'typed-machine',src,machine])
        baseline=w/(name+'.reference');expect([OLD,'build',src,baseline])
        assert baseline.stat().st_size==case['routes']['r309']['elf_bytes']
        exe=w/(name+'.elf')
        expect([KRU,'build',src,exe]);data=exe.read_bytes()
        if name=='92':
            assert len(data)<len(baseline.read_bytes())
            from struct import pack
            # Low-byte XOR is legal after EAX-producing arithmetic.
            import re
            words=[int(x) for x in re.findall(r'y=\(y\^(\d+)u32\)\+x;',case['kru_source'])]
            body=bytes.fromhex('89f8')+b''.join((b'\x34'+bytes([v]) if v<=255 else b'\x35'+pack('<I',v))+b'\x01\xf8' for v in words)+b'\xc3'
            assert len(words)==92 and data.endswith(body)
        else: assert len(data)<baseline.stat().st_size
        for mode,arg,env in (('unified-build',src,None),('build',src,dict(os.environ,KRU_FUSED='0')),
                             ('unified-build',src,dict(os.environ,KRU_FUSED='0')),('machine-build',machine,None)):
            dest=w/(name+mode+'.out');expect([KRU,mode,arg,dest],env=env)
            assert dest.read_bytes()==data;dest.unlink();COUNTS['alternate_route_byte_matches']+=1
        for mode in ('check','unified-check'):
            before=run([OLD,mode,src]);now=run([KRU,mode,src])
            assert now.returncode==before.returncode==0 and (now.stdout,now.stderr)==(before.stdout,before.stderr)
            COUNTS['public_checks']+=1
        for args in ([],['x']):
            expect([exe,*args],19);expect([baseline,*args],19)
            COUNTS['whole_program_checksum_executions']+=2
        if guest and name=='92':
            for model in ('qemu64','Conroe','Nehalem','Haswell-noTSX','Opteron_G3,-misalignsse'):
                for args in ([],['x']):
                    expect([guest,'-cpu',model,exe,*args],19);COUNTS['guest_checksum_executions']+=1
                p=subprocess.run([guest,'-cpu',model,ROOT/'.kru-current/kru-machine'],input=machine.read_bytes(),capture_output=True,timeout=30)
                assert p.returncode==0 and p.stdout==data and not p.stderr,(model,p.stderr)
                COUNTS['emulated_machine_build_byte_matches']+=1
    # Building an object and linking it reproduces the same static executable.
    obj=w/'bench.o';out=w/'linked'
    expect([KRU,'object',src,obj]);expect([KRU,'link',out,obj])
    expect([out],19);expect([out,'x'],19)
    assert out.read_bytes()==data
    COUNTS['object_link_byte_matches']+=1
    race=w/'race'
    with ThreadPoolExecutor(max_workers=12) as pool:
        attempts=list(pool.map(lambda i:run([KRU,'build' if i%2 else 'unified-build',src,race]),range(12)))
    assert sum(r.returncode==0 for r in attempts)==1 and all(r.returncode>=0 for r in attempts)
    assert race.read_bytes()==data
    assert run([KRU,'build',src,race]).returncode>0 and race.read_bytes()==data
    COUNTS['concurrent_publishers']=12
    # A versioned driver must reject damaged standalone machine code before output.
    parts=(ROOT/'.kru-current').resolve()
    test=w/'pins';test.mkdir()
    for x in parts.iterdir():
        if x.name in ('kru','kru-machine'):
            shutil.copy2(x,test/x.name)
        else:
            (test/x.name).symlink_to(x.resolve())
    with (test/'kru-machine').open('ab') as f:f.write(b'damage')
    for mode,source in (('typed-machine',src),('machine-build',machine),('build',src)):
        dest=w/'damaged.out';r=run([test/'kru',mode,source,dest],env=dict(os.environ,KRU_FUSED='0'))
        assert r.returncode>0 and not dest.exists() and r.stderr,(mode,r)
        COUNTS['stage_integrity_rejections']+=1
    return dict(COUNTS)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--qemu',action='store_true');a=p.parse_args()
    guest=(os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')) if a.qemu else None
    if a.qemu and not guest:raise SystemExit('qemu-x86_64 required for full test')
    with tempfile.TemporaryDirectory(prefix='kru310-public-') as tmp:print(json.dumps(main(Path(tmp),guest),indent=2))
