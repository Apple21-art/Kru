#!/usr/bin/env python3
"""Development-only independent oracle. Normal Kru builds never use Python."""
import os, random, pathlib, subprocess, tempfile, hashlib, textwrap
R = pathlib.Path(__file__).resolve().parents[2]
KRU = str(R / 'kru')
rng=random.Random(545454)

def run(cmd, cwd=None):
    return subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)

def u32(x): return x & 0xffffffff

def i32(x):
    x=u32(x)
    return x if x<0x80000000 else x-0x100000000

def lit(v): return str(i32(v))

def compile_test(directory, code, expected=True):
    src=directory/'main.kru'; elf=directory/'main.elf'; src.write_text(code)
    if elf.exists(): elf.unlink()
    r=run([KRU,'build',str(src),str(elf)])
    if not expected:
        assert r.returncode, f'accepted invalid program: {code}'
        assert not elf.exists(), 'output published on failure'
        return
    assert r.returncode==0, f'compiler rejected:\n{code}\n{r.stderr.decode(errors="replace")}'
    r=run([str(elf)])
    assert r.returncode == 1, f'wrong full-width result for {code}, exit={r.returncode}, stderr={r.stderr!r}'

with tempfile.TemporaryDirectory(prefix='kru-math54-') as d:
    p=pathlib.Path(d); (p/'modules').mkdir()
    (p/'modules/extra.kru').write_text('use kru::math::int;\nfn ext::quadratic(x: i32) -> i32 { ret math::square_wrapping(x) + 2*x + 1; }\n')
    # Test first-party module and editable community extension in SAME pipeline.
    compile_test(p, 'use community::extra;\nuse kru::math::int;\npub fn main() -> i32 { ret ext::quadratic(7) == 64; }\n')
    # A second import of the same module must not duplicate its definitions.
    code='use kru::math::int;\nuse kru::math::int;\npub fn main() -> i32 { ret math::max(-3, 5) == 5; }\n'
    compile_test(p,code)
    # Selective import avoids importing seven unused definitions.
    selective='use kru::math::int::max;\n' + 'pub fn main()->i32 {ret math::max(21,22)==22;}\n'
    compile_test(p,selective)
    (p/'main.kru').write_text(selective)
    h=p/'selective.khir'
    r=run([KRU,'source-hir',str(p/'main.kru'),str(h)])
    assert r.returncode==0, r.stderr.decode(errors='replace')
    hir=h.read_bytes()
    assert hir[:8]==b'KRHIR037' and int.from_bytes(hir[8:12],'little')==2
    # Community `.kru` edits affect the actual executable, no cached binaries.
    (p/'modules/extra.kru').write_text('fn ext::answer() -> i32 {ret 41;}\n')
    edit='use community::extra;\npub fn main()->i32 {ret ext::answer()==41;}\n'
    compile_test(p,edit)
    original=(p/'main.elf').read_bytes()
    (p/'modules/extra.kru').write_text('fn ext::answer() -> i32 {ret 42;}\n')
    compile_test(p,'use community::extra;\npub fn main()->i32 {ret ext::answer()==42;}\n')
    assert (p/'main.elf').read_bytes()!=original
    count=4
    # Verify a reproducible same-source object rather than only return codes.
    a=p/'first.elf'; b=p/'second.elf'
    assert run([KRU,'build',str(p/'main.kru'),str(a)]).returncode==0
    assert run([KRU,'build',str(p/'main.kru'),str(b)]).returncode==0
    assert hashlib.sha256(a.read_bytes()).digest()==hashlib.sha256(b.read_bytes()).digest()
    for _ in range(24):
        x=i32(rng.getrandbits(32)); y=i32(rng.getrandbits(32))
        f=rng.choice(['min','max','abs_wrapping','sign','square_wrapping'])
        if f=='min': expr=f'math::min({lit(x)}, {lit(y)})';want=min(x,y)
        elif f=='max': expr=f'math::max({lit(x)}, {lit(y)})';want=max(x,y)
        elif f=='abs_wrapping': expr=f'math::abs_wrapping({lit(x)})';want=i32(abs(x))
        elif f=='sign': expr=f'math::sign({lit(x)})';want=(x>0)-(x<0)
        else: expr=f'math::square_wrapping({lit(x)})';want=i32(x*x)
        compile_test(p, f'use kru::math::int;\npub fn main() -> i32 {{ ret {expr} == {lit(want)}; }}\n');count+=1
    for _ in range(18):
        x=rng.randrange(-1_000_000,1_000_000); low=rng.randrange(-100_000,0);hi=rng.randrange(0,100_000)
        compile_test(p,f'use kru::math::int;\npub fn main() -> i32 {{ ret math::clamp_ordered({x},{low},{hi}) == {max(low,min(hi,x))}; }}\n');count+=1
    for _ in range(14):
        x=i32(rng.getrandbits(32));power=rng.randrange(0,32);want=i32(pow(x,power,2**32))
        compile_test(p,f'use kru::math::int;\npub fn main() -> i32 {{ ret math::pow_wrapping_nonneg({lit(x)},{power}) == {lit(want)}; }}\n');count+=1
    import math
    for _ in range(15):
        x=rng.randrange(0,2**31);y=rng.randrange(0,2**31);v=rng.randrange(0,2**31)
        # Cannot always include both functions and fit within 255 records, so isolate.
        name,expr,want=rng.choice([('gcd',f'math::gcd_nonnegative({x},{y})',math.gcd(x,y)),('isqrt',f'math::isqrt_nonnegative({v})',math.isqrt(v))])
        compile_test(p,f'use kru::math::number_theory;\npub fn main() -> i32 {{ ret {expr} == {want}; }}\n');count+=1
    for _ in range(15):
        x=i32(rng.getrandbits(32))
        compile_test(p,f'use kru::math::bits;\npub fn main() -> i32 {{ ret bits::popcount32({lit(x)}) == {u32(x).bit_count()}; }}\n');count+=1
    # Edge values around signed overflow.
    for x in [-2147483648,-1,0,1,2147483647]:
        compile_test(p,f'use kru::math::int;\npub fn main() -> i32 {{ ret math::abs_wrapping({x}) == {lit(abs(x))}; }}\n');count+=1
    # Unsupported imports and unsafe paths fail closed.
    compile_test(p,'use kru::math::missing;\npub fn main() -> i32 {ret 1;}\n',False)
    compile_test(p,'use community::../../etc;\npub fn main() -> i32 {ret 1;}\n',False)
    compile_test(p,'use community::not-here;\npub fn main() -> i32 {ret 1;}\n',False)
    compile_test(p,'use community::unknown;\npub fn main() -> i32 {ret 1;}\n',False)
    (p/'modules/cyclea.kru').write_text('use community::cycleb;\nfn a::x() -> i32 {ret 1;}\n')
    (p/'modules/cycleb.kru').write_text('use community::cyclea;\nfn b::x() -> i32 {ret 2;}\n')
    compile_test(p,'use community::cyclea;\npub fn main() -> i32 {ret 0;}\n',False)
    (p/'modules/symlink.kru').symlink_to(p/'modules/extra.kru')
    compile_test(p,'use community::symlink;\npub fn main() -> i32 {ret 0;}\n',False)
    # Qualified names are compiler-native, not text substitution of function calls.
    compile_test(p,'pub fn local::f(x:i32) -> i32 {ret x+3;}\npub fn main() -> i32 {ret local::f(8)==11;}\n')
    compile_test(p,'pub fn bad::(x:i32) -> i32 {ret x;}\npub fn main() -> i32 {ret 0;}\n',False)
    # Reject duplicate qualified functions (incl. library override collisions).
    compile_test(p,'use kru::math::int;\nfn math::min(a:i32,b:i32)->i32 {ret 0;}\npub fn main()->i32{ret 0;}\n',False)
    # Reject pretending a wider mathematical source type is already supported.
    compile_test(p,'pub fn main()->i32 {let x:f128 := 3;ret x;}\n',False)
    print(f'R54 MODULE+MATH PASS: {count} full-width computational cases, 9 failure-path cases, byte reproducibility')
