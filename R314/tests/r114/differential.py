#!/usr/bin/env python3
"""External development-only oracle for R114 value copies, never production dependency."""
import argparse, random, subprocess, tempfile
from pathlib import Path
root = Path(__file__).resolve().parents[2]
ap = argparse.ArgumentParser()
ap.add_argument('--seed', type=int, default=114)
ap.add_argument('--cases', type=int, default=200)
a = ap.parse_args()
rng = random.Random(a.seed)
types = ('i32','u32','i64','u64')
def literal(value,typ): return str(value)+({'i32':'','u32':'u32','i64':'i64','u64':'u64'}[typ])
def random_value(typ):
    if typ == 'i32': return rng.randrange(-1_000_000,1_000_000)
    if typ == 'u32': return rng.getrandbits(32)
    if typ == 'i64': return rng.randrange(-(1<<58),1<<58)
    return rng.getrandbits(64)
with tempfile.TemporaryDirectory(prefix='kru-r114-random-') as d:
    wd=Path(d)
    for i in range(a.cases):
        pairs=[(f'f{n}',rng.choice(types)) for n in range(rng.randint(1,5))]
        first={name:random_value(typ) for name,typ in pairs}
        second={name:random_value(typ) for name,typ in pairs}
        defs=','.join(f'{name}:{typ}' for name,typ in pairs)
        values1=','.join(f'{name}:{literal(first[name],typ)}' for name,typ in pairs)
        values2=','.join(f'{name}:{literal(second[name],typ)}' for name,typ in pairs)
        stmts=['var p:S:=S{'+values1+'};','let saved:S:=p;', 'var q:S:=S{'+values2+'};','q=p;']
        for name,typ in pairs:
            stmts.append('assert_equal(q.'+name+','+literal(first[name],typ)+');')
        # Mutation of source must not retroactively change `saved` or `q`.
        for name,typ in pairs:
            stmts.append('p.'+name+'='+literal(second[name],typ)+';')
        for name,typ in pairs:
            stmts.append('assert_equal(saved.'+name+','+literal(first[name],typ)+');')
            stmts.append('assert_equal(q.'+name+','+literal(first[name],typ)+');')
        stmts.extend(['q=p;'])
        for name,typ in pairs:
            stmts.append('assert_equal(q.'+name+','+literal(second[name],typ)+');')
        stmts.extend(['q=q;', 'ret 0;'])
        src='struct S{'+defs+'}pub fn main()->i32{' + ''.join(stmts)+'}\n'
        inp=wd/'case.kru'; exe=wd/'case.elf'; inp.write_text(src)
        build=subprocess.run([str(root/'kru'),'fast-build',str(inp),str(exe)],capture_output=True)
        if build.returncode:
            raise SystemExit(f'FAIL build case {i}: {build.stderr.decode(errors="replace")}\n{src}')
        run=subprocess.run([str(exe)],capture_output=True)
        if run.returncode or run.stdout or run.stderr:
            raise SystemExit(f'FAIL runtime case {i}: {run.returncode}, {run.stderr!r}\n{src}')
print(f'R114 PASS: {a.cases} independent randomized value-copy/assignment programs, seed {a.seed}')
