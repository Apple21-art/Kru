#!/usr/bin/env python3
"""R56 source-library alias integration and safety tests. Python is test-only."""
import hashlib
import pathlib
import random
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
KRU = ROOT / 'kru'
passed = 0
rejected = 0


def put(path, source):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(source, encoding='utf-8')


def check(home, source, expected, *, error=None):
    global passed, rejected
    prog = home / 'main.kru'
    exe = home / 'main.elf'
    put(prog, source)
    exe.unlink(missing_ok=True)
    build = subprocess.run([str(KRU), 'build', str(prog), str(exe)],
                           capture_output=True, timeout=30)
    if error:
        assert build.returncode != 0 and not exe.exists(), (source, build.stderr)
        assert error in build.stderr.decode(errors='replace'), build.stderr
        rejected += 1
        return
    assert build.returncode == 0, (source, build.stderr.decode(errors='replace'))
    run = subprocess.run([str(exe)], capture_output=True, timeout=15)
    assert run.returncode == expected, (source, run.returncode)
    passed += 1


with tempfile.TemporaryDirectory(prefix='kru-libs56-') as d:
    h = pathlib.Path(d)
    put(h / 'libs/physics/mod.kru',
        'fn energy(a:i32,b:i32)->i32 {ret a*b;}\n'
        'fn boosted(a:i32,b:i32)->i32 {ret self.energy(a,b)*2;}\n')
    put(h / 'libs/physics/motion.kru',
        'fn speed(x:i32)->i32 {ret x*3;}\n')
    put(h / 'libs/arith/mod.kru', 'fn double(x:i32)->i32 {ret x+x;}\n')
    put(h / 'libs/stats/mod.kru',
        'use arith as a;\n'
        'fn adjusted(x:i32)->i32 {ret a.double(x)+1;}\n')
    # Basic module and nested module aliases.
    check(h, 'use physics as p;\npub fn main()->i32{ret p.energy(7,6);}', 42)
    check(h, 'use physics as p;\npub fn main()->i32{ret p::energy(7,6);}', 42)
    check(h, 'use physics as p;\npub fn main()->i32{ret p.boosted(3,7);}', 42)
    check(h, 'use physics::motion as m;\npub fn main()->i32{ret m.speed(14);}', 42)
    check(h, 'use physics::motion as go;\npub fn main()->i32{ret go(14);}', 42)
    check(h, 'use stats as s;\npub fn main()->i32{ret s.adjusted(20);}', 41)
    check(h, 'use physics as p;\nuse p::motion as m;\npub fn main()->i32{ret m.speed(14);}', 42)
    # Single-function modules allow aliases to behave like local functions.
    check(h, 'use math::int::max as higher;\npub fn main()->i32{ret higher(12,42);}', 42)
    check(h, 'use std::math::int::min as lower;\npub fn main()->i32{ret lower(42,7);}', 7)
    check(h, 'use math::int::square_wrapping as sq;\npub fn main()->i32{ret sq(6);}', 36)
    # Rewrite all aliases on a single line without modifying larger names.
    check(h, 'use physics::motion as m;\npub fn main()->i32{let mm:=9;ret m(11)+mm;}', 42)
    # A replacement can begin with its own alias: no loop or double expansion.
    check(h, 'use physics as physics;\npub fn main()->i32{ret physics.energy(7,6);}', 42)
    check(h, 'use physics::motion as physics;\npub fn main()->i32{ret physics.speed(14);}', 42)
    # Aliases are lexically confined to each library's source file.
    check(h, 'use physics as p;\nuse stats as s;\npub fn main()->i32{ret s.adjusted(20);}', 41)
    # Comment text cannot change what gets compiled.
    check(h, 'use physics as p;\n// p.energy(11,2)\npub fn main()->i32{ret p.energy(7,6);}', 42)
    # Failed imports must never leave an output executable behind.
    check(h, 'use physics as ret;\npub fn main()->i32{ret 42;}', 0, error='reserved import alias')
    check(h, 'use physics as p;\nuse stats as p;\npub fn main()->i32{ret 1;}', 0, error='duplicate import alias')
    check(h, 'use physics as p;\nfn p(x:i32)->i32{ret x;}\npub fn main()->i32{ret 42;}', 0, error='conflicts with import alias')
    check(h, 'use physics as 5;\npub fn main()->i32{ret 1;}', 0, error='unsupported import')
    check(h, 'use ../etc as p;\npub fn main()->i32{ret 1;}', 0, error='unsupported import')
    # Differential target for short alias and fully qualified call.
    rng = random.Random(5601)
    for n in range(80):
        x = rng.randrange(0, 80)
        expected = x * 3
        check(h, f'use physics::motion as m;\npub fn main()->i32{{ret m({x});}}', expected)
        check(h, f'use physics::motion;\npub fn main()->i32{{ret physics.motion.speed({x});}}', expected)
    src = 'use physics as p;\npub fn main()->i32{ret p.energy(7,6);}'
    put(h / 'main.kru', src)
    hashes = []
    for n in (1, 2):
        path = h / f'out{n}.elf'
        result = subprocess.run([str(KRU), 'build', str(h / 'main.kru'), str(path)],
                                capture_output=True, timeout=30)
        assert result.returncode == 0, result.stderr
        hashes.append(hashlib.sha256(path.read_bytes()).hexdigest())
    assert hashes[0] == hashes[1], hashes
    passed += 1

print(f'R56 PASS: {passed} native program executions/reproducibility checks, {rejected} invalid aliases rejected')
