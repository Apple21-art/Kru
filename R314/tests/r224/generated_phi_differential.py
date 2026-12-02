#!/usr/bin/env python3
"""Development-only R224 SSA optimization differential runner.

This is deliberately independent of the freestanding native Kru compiler.
The native production compiler/driver do not execute or import Python.
"""
from pathlib import Path
import os
import random
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
WIDE = Path(os.environ.get('KRU_R224_BIN', ROOT / 'kru-wide180'))
REFERENCE = Path(os.environ.get('KRU_R223_REFERENCE', ROOT / 'tests/r224/reference-r223-wide'))
SEED = 0x2242026
TRIALS = int(os.environ.get('KRU_R224_TRIALS', '64'))
rng = random.Random(SEED)
ops = ['+', '-', '*', '^', '&', '|']

def run(args, *, input=None):
    try:
        return subprocess.run(args, input=input, capture_output=True, timeout=20)
    except subprocess.TimeoutExpired as exc:
        raise RuntimeError(f'timeout executing {args}') from exc

if not WIDE.is_file() or not REFERENCE.is_file():
    raise SystemExit('R224/untouched R223 native binaries must both be present')

checks = 0
with tempfile.TemporaryDirectory(prefix='kru-r224-fuzz-') as tmp:
    tmp = Path(tmp)
    for case in range(TRIALS):
        a = rng.randrange(-70, 71)
        b = a if case % 2 == 0 else rng.randrange(-70, 71)
        k = rng.randrange(0, 21)
        loop = rng.randrange(0, 5)
        operator = ops[rng.randrange(len(ops))]
        else_val = rng.randrange(-30, 31)
        # The result is deliberately unknown from the compiler's direct
        # straight-line fact table until the PHI/CFG proof is evaluated.
        code = f'''fn choose(seed:i32)->i32 {{
 var x:i32=0;
 if seed>0 {{ x={a}; }} else {{ x={b}; }}
 var z:i32=x {operator} {k};
 if z>0 {{ z=z+{rng.randrange(1,20)}; }} else {{ z=z-{rng.randrange(1,20)}; }}
 var j:i32=0;
 while j<{loop} {{
   if (j&1)==0 {{ z=z+1; }} else {{z=z-1;}}
   j=j+1;
 }}
 ret z;
}}
fn other(x:i32)->i32 {{
 var a:i32=0;
 if x>0 {{a={else_val};}} else {{a={else_val};}}
 ret a+2;
}}
fn main()->i32 {{ret choose(1)+choose(0)+other(1);}}
'''
        src = tmp / 'program.kru'
        src.write_text(code)
        for mode in ('opt', 'baseline'):
            flags = [] if mode == 'opt' else ['--baseline']
            ref = tmp / 'ref.elf'
            new = tmp / 'new.elf'
            ref.unlink(missing_ok=True)
            new.unlink(missing_ok=True)
            r1 = run([str(REFERENCE), str(src), str(ref), *flags])
            r2 = run([str(WIDE), str(src), str(new), '--ssa-opt', *flags])
            if r1.returncode or r2.returncode:
                raise AssertionError(f'compile fail case={case} mode={mode}\n{code}\nref={r1}\nnew={r2}')
            aout = run([str(ref)])
            bout = run([str(new)])
            if (aout.returncode, aout.stdout, aout.stderr) != (bout.returncode, bout.stdout, bout.stderr):
                raise AssertionError(f'native mismatch case={case} mode={mode}\n{code}\nold={aout}\nnew={bout}')
            if aout.returncode < 0:
                raise AssertionError(f'crashed generated Kru program in {case}/{mode}: {aout.returncode}')
            checks += 4
print(f'R224 randomized SSA differential: {checks} checks passed, {TRIALS} programs x 2 ISA modes, seed {SEED}')
