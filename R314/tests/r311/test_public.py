"""Check the public compact route against stable objects, diagnostics and guests."""
from argparse import ArgumentParser
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

from test_link import KRU, OLD, ROOT, MODELS, elf, run


def attempt(cmd):
    return subprocess.run(cmd, capture_output=True, timeout=30)


def check(w, guest):
    counts = Counter()
    src = ROOT / 'tests/r310/integer_mix.kru'
    machine, fnir, obj = [w / name for name in ('machine', 'fnir', 'obj')]
    for mode, dest in [('typed-machine', machine), ('typed-fnir', fnir), ('object', obj)]:
        run([KRU, mode, src, dest])
    baseline = w / 'old'
    stable = w / 'stable'
    run([OLD, 'build', src, baseline])
    run([KRU, 'build', src, stable])
    assert baseline.read_bytes() == stable.read_bytes()
    routes = [('build',src), ('unified-build',src), ('fast-build',src), ('machine-build',machine),
              ('fnir-build',fnir), ('link',obj)]
    compact = w / 'compact'
    for route, arg in routes:
        for fused in ('0','1') if route in ('build','unified-build','fast-build') else ('0',):
            argv = [KRU,route,'--compact',compact,arg] if route=='link' else [KRU,route,'--compact',arg,compact]
            run(argv,env=dict(os.environ,KRU_FUSED=fused))
            entry = elf(compact)[0]
            image = compact.read_bytes()
            assert entry == 176 and image[entry:] == stable.read_bytes()[512:]
            if counts['compact_route_byte_matches']:
                assert first == image
            first = image
            counts['compact_route_byte_matches'] += 1
            for args in ([], ['x']):
                run([compact,*args],19)
                counts['public_full_checksum_executions'] += 1
            compact.unlink()
    run([KRU,'build','--compact',src,compact])
    if guest:
        for cpu in MODELS:
            p = subprocess.run([guest,'-cpu',cpu,ROOT/'.kru-current/kru-machine','--compact'],
                               input=machine.read_bytes(),capture_output=True,timeout=30)
            assert (p.returncode,p.stderr,p.stdout)==(0,b'',first)
            counts['emulated_compact_compiler_byte_matches'] += 1
            for args in ([],['x']):
                run([guest,'-cpu',cpu,compact,*args],19)
                counts['guest_full_checksum_executions'] += 1
    out = w / 'race'
    def publish(i):
        if i % 3 == 0:
            return attempt([KRU,'link','--compact',out,obj])
        return attempt([KRU,'build' if i%3==1 else 'unified-build','--compact',src,out])
    with ThreadPoolExecutor(max_workers=12) as pool:
        results = list(pool.map(publish,range(12)))
    assert sum(p.returncode==0 for p in results)==1
    assert all(p.returncode>=0 for p in results) and out.read_bytes()==first
    assert publish(0).returncode>0 and out.read_bytes()==first
    counts['concurrent_publishers'] = len(results)
    out.unlink()
    # Wide-only source publishes its mature backend ELF with explicit provenance.
    wide = w/'wide.kru'
    wide.write_text('fn main()->i32{putc(65);ret 19;}\n')
    for route in ('build','unified-build'):
        ref=w/'reference'
        before=attempt([KRU,route,wide,ref])
        now=attempt([KRU,route,'--compact',wide,out])
        assert before.returncode==now.returncode==0 and not now.stdout
        assert now.stderr == before.stderr + b"kru: --compact used the wide backend's native ELF layout\n", (before,now)
        assert ref.read_bytes()==out.read_bytes()
        run([out],19,b'A')
        counts['wide_fallbacks'] += 1
        ref.unlink()
        out.unlink()
    pair = w/'recursive.kru'
    pair.write_text('struct P{x:i32,y:i32}\nfn f(n:i32)->P{if n==0{ret P{x:11,y:13};}ret f(n-1); }\nfn main()->i32{let p:=f(5);ret p.x+p.y;}\n')
    ref=w/'ir32'
    pre=attempt([KRU,'unified-build',pair,ref])
    now=attempt([KRU,'unified-build','--compact',pair,out])
    assert pre.returncode==now.returncode==0 and not pre.stdout and not now.stdout
    assert b'wide-native IR32 source route selected' in pre.stderr
    assert now.stderr==b"kru: --compact used the wide backend's native ELF layout\n"+pre.stderr
    assert ref.read_bytes()==out.read_bytes()
    run([out],24)
    counts['recursive_ir32_provenance_checks']+=1
    ref.unlink()
    out.unlink()
    # Exercise checked arithmetic and imports through compact code, including its trap path.
    trap = ROOT/'tests/r310/imported_checked_cast.kru'
    for tag, flags in [('stable',[]),('compact',['--compact'])]:
        path = w/('checked-'+tag)
        run([KRU,'build',*flags,trap,path])
        p = attempt([path])
        if tag=='stable':
            expected=(p.returncode,p.stdout,p.stderr)
            assert p.returncode>0 and p.returncode!=19 and p.stderr
        else:
            assert (p.returncode,p.stdout,p.stderr)==expected
            assert path.read_bytes()[176:] == (w/'checked-stable').read_bytes()[512:]
    pins = w / 'pins'
    pins.mkdir()
    for p in (ROOT/'.kru-current').resolve().iterdir():
        if p.name in ('kru','kru-link'):
            shutil.copy2(p,pins/p.name)
        else:
            (pins/p.name).symlink_to(p.resolve())
    with (pins/'kru-link').open('ab') as f:
        f.write(b'damage')
    for options in ([],['--compact']):
        before=set(w.iterdir())
        p=attempt([pins/'kru','link',*options,out,obj])
        assert p.returncode==78 and p.stderr and not p.stdout and set(w.iterdir())==before
        counts['damaged_linker_rejections'] += 1
    bad=w/'bad.kru'
    bad.write_text('pub fn main()->i32{ret no_such_binding;}\n')
    for route in ('build','unified-build'):
        pre=attempt([KRU,route,bad,out])
        post=attempt([KRU,route,'--compact',bad,out])
        assert pre.returncode==post.returncode>0 and pre.stderr==post.stderr and not out.exists()
        counts['invalid_source_diagnostic_matches']+=1
    return dict(counts)


if __name__=='__main__':
    parser=ArgumentParser(description=__doc__)
    parser.add_argument('--qemu',action='store_true')
    args=parser.parse_args()
    guest=(os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')) if args.qemu else None
    if args.qemu and not guest:
        raise SystemExit('qemu-x86_64 required for guest coverage')
    with tempfile.TemporaryDirectory(prefix='kru311-public-') as d:
        print(json.dumps(check(Path(d),guest),indent=2))
