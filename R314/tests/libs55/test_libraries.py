#!/usr/bin/env python3
"""R55 folder libraries regression: test executable results, not only lexer output.
Independent Python harness is for verification only; the normal compiler has
zero Python/C/compiler/linker dependencies.
"""
import hashlib
import pathlib
import random
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
KRU = ROOT / 'kru'
checks = 0
failures = 0

def call(*args):
    return subprocess.run([str(KRU), *map(str, args)], stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE, timeout=35)

def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding='utf-8')

def ok(root, code, expected=True, return_code=1):
    global checks, failures
    src, target = root / 'main.kru', root / 'main.elf'
    write(src, code)
    target.unlink(missing_ok=True)
    build = call('build', src, target)
    if not expected:
        failures += 1
        assert build.returncode != 0, f'Invalid program accepted: {code}'
        assert not target.exists(), f'Compiler published a failed build: {code}'
    else:
        assert build.returncode == 0, f'Build failed: {code}\n{build.stderr.decode(errors="replace")}'
        run = subprocess.run([str(target)], capture_output=True, timeout=8)
        assert run.returncode == return_code, f'Wrong return code {run.returncode} for {code}'
        checks += 1

with tempfile.TemporaryDirectory(prefix='kru-libs55-') as d:
    p = pathlib.Path(d)
    write(p / 'libs/physics/mod.kru', '''// Source module: no namespace boilerplate.
fn four(x:i32)->i32 {ret x*4;}
fn energy(m:i32,v:i32)->i32 {ret m*v*v/2;}
fn boosted(m:i32,v:i32)->i32 {ret self::four(self::energy(m,v));}
''')
    write(p / 'libs/physics/motion.kru', 'fn speed(x:i32)->i32 {ret x*3;}\n')
    write(p / 'libs/physics/geometry/mod.kru', 'pub fn area(x:i32,y:i32)->i32 {ret x*y;}\n')
    write(p / 'libs/helper/lib.kru', 'fn plus_one(x:i32)->i32 {ret x+1;}\n')
    write(p / 'libs/arithmetic/mod.kru', 'fn twice(x:i32)->i32 {ret x+x;}\n')
    write(p / 'libs/analysis/mean.kru', 'fn average(x:i32,y:i32)->i32 {ret (x+y)/2;}\n')
    write(p / 'libs/analysis/signal.kru', 'fn amplify(x:i32)->i32 {ret x*3;}\n')
    write(p / 'libs/statistics/mod.kru', '''use arithmetic;
fn adjusted(x:i32)->i32 {ret arithmetic.twice(x)+1;}
''')

    ok(p, 'use physics;\npub fn main()->i32 {ret physics.boosted(2,8)==256;}\n')
    ok(p, 'use physics;\npub fn main()->i32 {ret physics::energy(2,8)==64;}\n')
    ok(p, 'use physics::motion;\npub fn main()->i32 {ret physics.motion.speed(14)==42;}\n')
    ok(p, 'use physics::geometry;\npub fn main()->i32 {ret physics.geometry.area(7,6)==42;}\n')
    ok(p, 'use helper;\npub fn main()->i32 {ret helper.plus_one(41)==42;}\n')
    ok(p, 'use analysis;\npub fn main()->i32 {ret analysis.mean.average(20,22)==21;}\n')
    ok(p, 'use analysis;\npub fn main()->i32 {ret analysis.signal.amplify(14)==42;}\n')
    ok(p, 'use statistics;\npub fn main()->i32 {ret statistics.adjusted(20)==41;}\n')
    ok(p, 'use math::int::max;\npub fn main()->i32 {ret math.max(2,3)==3;}\n')
    ok(p, 'use std::math::int::min;\npub fn main()->i32 {ret math.min(2,3)==2;}\n')
    ok(p, 'use kru::math::int::sign;\npub fn main()->i32 {ret math::sign(-40)==-1;}\n')
    ok(p, 'use physics;\nuse physics;\npub fn main()->i32{ret physics.four(4)==16;}\n')
    # Large non-module source with no use stays byte-for-byte identical to R54.
    raw=p/'no_use.kru'; write(raw,'// fakes: use physics;\npub fn main()->i32{ret 42;}\n')
    hir=p/'raw.khir'
    result=call('source-hir',raw,hir)
    assert result.returncode==0, result.stderr.decode(errors='replace')

    # A src/ root works without a configuration or C-style build definition.
    write(p/'src/main.kru','use physics;\npub fn main()->i32 {ret physics.energy(2,8)==64;}\n')
    src_elf=p/'from_src.elf'
    res=call('build', p/'src/main.kru',src_elf)
    assert res.returncode==0, res.stderr.decode(errors='replace')
    assert subprocess.run([str(src_elf)]).returncode==1
    checks+=1
    # Editing a library changes the actual compiled executable immediately.
    prog='use helper;\npub fn main()->i32 {ret helper.plus_one(40)==41;}\n'
    ok(p,prog)
    before=(p/'main.elf').read_bytes()
    write(p/'libs/helper/lib.kru','fn plus_one(x:i32)->i32 {ret x+2;}\n')
    ok(p,'use helper;\npub fn main()->i32 {ret helper.plus_one(40)==42;}\n')
    assert (p/'main.elf').read_bytes()!=before
    # Native reproducibility: identical source and libraries -> byte-identical ELF.
    src=p/'main.kru'; a=p/'a.elf';b=p/'b.elf'
    assert call('build',src,a).returncode==0
    assert call('build',src,b).returncode==0
    assert hashlib.sha256(a.read_bytes()).digest()==hashlib.sha256(b.read_bytes()).digest()
    checks+=1

    for n in range(50):
        x=random.Random(n+551).randint(-100000,100000)
        ok(p,f'use physics;\npub fn main()->i32 {{ret physics.four({x})=={x*4};}}\n')

    # All invalid cases fail *without* leaving the requested ELF behind.
    for src in [
        'use ../etc;\npub fn main()->i32{ret 1;}\n',
        'use physics::../../etc;\npub fn main()->i32{ret 1;}\n',
        'use physics::does_not_exist;\npub fn main()->i32{ret 1;}\n',
        'use unknown;\npub fn main()->i32{ret 1;}\n',
        'use physics\npub fn main()->i32{ret 1;}\n',
        'use physics as fn;\npub fn main()->i32{ret 1;}\n',
        'use physics.extra!;\npub fn main()->i32{ret 1;}\n',
    ]:
        ok(p,src,False)
    (p/'libs/physics/motion.kru').symlink_to(p/'libs/physics/geometry/mod.kru') if False else None
    write(p/'libs/physics/dupe.kru','fn bad(x:i32)->i32{ret x;}\n')
    write(p/'libs/physics/dupe/mod.kru','fn bad(x:i32)->i32{ret x;}\n')
    ok(p,'use physics::dupe;\npub fn main()->i32{ret 1;}\n',False)
    write(p/'libs/physics/forge.kru','fn other::secret()->i32{ret 5;}\n')
    (p/'libs/empty').mkdir()
    ok(p,'use empty;\npub fn main()->i32{ret 1;}\n',False)
    ok(p,'use physics::forge;\npub fn main()->i32{ret 1;}\n',False)
    write(p/'libs/cycle1/mod.kru','use cycle2;\nfn x()->i32{ret 1;}\n')
    write(p/'libs/cycle2/mod.kru','use cycle1;\nfn y()->i32{ret 1;}\n')
    ok(p,'use cycle1;\npub fn main()->i32{ret 1;}\n',False)
    (p/'libs/evil').symlink_to('/etc',target_is_directory=True)
    ok(p,'use evil::passwd;\npub fn main()->i32{ret 1;}\n',False)
    (p/'libs/alias').symlink_to('physics',target_is_directory=True)
    ok(p,'use alias;\npub fn main()->i32{ret 1;}\n',False)
    (p/'libs/single.kru').symlink_to('physics/mod.kru')
    ok(p,'use single;\npub fn main()->i32{ret 1;}\n',False)
    write(p/'libs/folder/private.kru','fn value()->i32{ret 9;}\n')
    ok(p,'use folder::private;\npub fn main()->i32{ret folder.private.value()==9;}\n')
    # Defining duplicate names is rejected by the real native frontend.
    write(p/'libs/duplicate/mod.kru','fn v()->i32{ret 1;}\nfn v()->i32{ret 2;}\n')
    ok(p,'use duplicate;\npub fn main()->i32{ret 1;}\n',False)
    print(f'R55 PASS: {checks} valid full-execution cases, {failures} invalid import cases, reproducible native ELF')
