"""Cross-check public discrete math calls against Python integers in an extracted R309 kit."""
from collections import Counter
import json
import math
from pathlib import Path
import random
import subprocess
import tempfile

MAX = (1 << 64) - 1
BATCH_SIZE = 12
IMPORTS = """use std::math::disc160::comb as sc;
use std::math::disc160::int as si;
use std::math::discrete160::combinatorics as lc;
use std::math::discrete160::number as li;
"""


def cases():
    rng = random.Random(3081122)
    scalar = set(range(105)) | {MAX, MAX - 1}
    for bit in range(1, 64):
        scalar.update(((1 << bit) - 1, 1 << bit, (1 << bit) + 1))
    for n in sorted(scalar):
        yield ("factorial", "sc::factorial", "lc::factorial", (n,), math.factorial(n) if n <= 20 else 0)
        yield ("catalan", "sc::catalan", "lc::catalan", (n,), math.comb(2*n, n) // (n+1) if n <= 36 else 0)
        yield ("floor_log2", "si::floor_log2", "li::floor_log2", (n,), n.bit_length()-1 if n else 64)
    pairs = {(n, k) for n in range(73) for k in (0, 1, 2, min(4,n), n//2, n, n+1)}
    pairs.update((n, k) for n in (MAX, MAX-1, 1 << 32) for k in (0, 1, 2, 3, 4))
    for n, k in sorted(pairs):
        for name, short, long, op in (("binomial","sc::binomial","lc::binomial",math.comb),
                                      ("permutations","sc::permute","lc::permutations",math.perm)):
            value = op(n,k) if k <= n else 0
            yield (name, short, long, (n,k), value if value <= MAX else 0)
    fixed = (0, 1, 2, 3, 1 << 32, 1 << 63, MAX-1, MAX)
    pairs = {(a,b) for a in fixed for b in fixed}
    pairs.update((rng.getrandbits(64),rng.getrandbits(64)) for _ in range(240))
    for a,b in sorted(pairs):
        lcm = math.lcm(a,b)
        for name,v in (("gcd",math.gcd(a,b)),("lcm",lcm if lcm <= MAX else 0),
                       ("ceil_div",(a+b-1)//b if b else 0)):
            yield (name,"si::"+name,"li::"+name,(a,b),v)


def main(kit):
    checks = list(cases())
    counts = Counter()
    with tempfile.TemporaryDirectory(prefix="kru-neighbor-math-") as tmp:
        tmp = Path(tmp)
        for start in range(0,len(checks),BATCH_SIZE):
            batch = checks[start:start+BATCH_SIZE]
            assertions = []
            for name,short,long,args,value in batch:
                inputs = ",".join(f"{n}u64" for n in args)
                for f in (short,long):
                    assertions.append(f"assert_equal({f}({inputs}),{value}u64)")
                    counts[name] += 1
            source = tmp / "sample.kru"
            source.write_text(IMPORTS+"pub fn main()->i32{\n"+"\n".join(assertions)+"\nret 19\n}\n")
            exe = tmp / "sample"
            mode = ("build", "unified-build")[(start//BATCH_SIZE) % 2]
            compiled = subprocess.run([kit/"kru",mode,source,exe],capture_output=True,timeout=30)
            if compiled.returncode:
                raise RuntimeError((start, compiled.stderr, source.read_text()))
            run = subprocess.run([exe], capture_output=True, timeout=30)
            if (run.returncode,run.stdout,run.stderr)!=(19,b"",b""):
                raise RuntimeError((start,run,source.read_text()))
            exe.unlink()
    result = {"release":"R309","seed":3081122,"functions_in_paired_namespaces":16,
              "public_commands":["build","unified-build"],"programs":(len(checks)+BATCH_SIZE-1)//BATCH_SIZE,
              "full_width_results":sum(counts.values()),"checks_by_operation":dict(counts)}
    print(json.dumps(result,indent=2))


if __name__=="__main__":
    main(Path(__file__).resolve().parents[2])
