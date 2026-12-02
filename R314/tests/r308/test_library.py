"""Verify first-party imports, both combinatorics APIs and exact observable results."""
from pathlib import Path
import hashlib
import json
import math
import os
import random
import shutil
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
CLI=ROOT/"kru"
MASK=(1<<64)-1
IMPORTS="""use std::math::disc160::comb as shortcomb;
use std::math::discrete160::combinatorics as longcomb;
use std::math::u32::bitops::bitlen as bits32;
use std::math::u64::bitops::bitlen as bits64;
"""
BODY="""
fn check_word(n:u64, exact:u64, wrapped:u64, narrow:u32, wide:u32, root:u64, square:u64)->i32 {
    assert_equal(shortcomb::fibonacci(n),exact)
    assert_equal(longcomb::fibonacci(n),exact)
    assert_equal(shortcomb::fibonacci_wrapping(n),wrapped)
    assert_equal(longcomb::fibonacci_wrapping(n),wrapped)
    assert_equal(bits32(cast<u32>(n & 4294967295u64)),narrow)
    assert_equal(bits64(n),wide)
    assert_equal(math::discrete160::number::isqrt(n),root)
    assert_equal(math::discrete160::number::is_square(n),square)
    ret 19
}
"""


def python_fib(n):
    # Independent full 2x2 matrix powering in the modular ring.
    a,b,c,d=1,1,1,0
    x,y=0,1
    while n:
        if n&1:
            x,y=(a*x+b*y)&MASK,(c*x+d*y)&MASK
        a,b,c,d=(a*a+b*c)&MASK,(a*b+b*d)&MASK,(c*a+d*c)&MASK,(c*b+d*d)&MASK
        n >>= 1
    return x


def invoke(argv,data=b""):
    env=dict(os.environ)
    env.pop("KRU_DEV_STDLIB",None)
    return subprocess.run(argv,input=data,capture_output=True,env=env,timeout=30)


def main(wd):
    src=wd/"public.kru"
    number_import="use std::math::discrete160::number;\n"
    smoke=IMPORTS+number_import+BODY+"pub fn main()->i32{ret check_word(93u64,12200160415121876738u64,12200160415121876738u64,7u32,7u32,9u64,0u64);}"
    src.write_text(smoke)
    for mode in ("build","unified-build"):
        r=invoke([CLI,mode,src,wd/mode])
        assert (r.returncode,r.stderr,r.stdout)==(0,b"",b""),(mode,r)
    assert (wd/"build").read_bytes()==(wd/"unified-build").read_bytes()
    rng=random.Random(308923)
    nums=sorted(set(range(256))|{v&MASK for i in range(64) for v in ((1<<i)-1,1<<i,(1<<i)+1)}|
                {MASK,MASK-1}|{rng.getrandbits(64) for _ in range(256)})
    exact=[0,1]
    for _ in range(2,94):
        exact.append(exact[-1]+exact[-2])
    batches=0
    for start in range(0,len(nums),4):
        checks=[]
        for n in nums[start:start+4]:
            bounded=exact[n] if n<94 else 0
            modulo=python_fib(n)
            r=math.isqrt(n)
            checks.append(f"status=check_word({n}u64,{bounded}u64,{modulo}u64,{(n&0xffffffff).bit_length()}u32,{n.bit_length()}u32,{r}u64,{int(r*r==n)}u64)")
        src.write_text(IMPORTS+number_import+BODY+"pub fn main()->i32{var status:=0\n"+"\n".join(checks)+"\nret status\n}\n")
        exe=wd/("batch"+str(batches))
        r=invoke([CLI,"build",src,exe])
        assert (r.returncode,r.stdout,r.stderr)==(0,b"",b""),(start,r)
        r=invoke([exe])
        assert (r.returncode,r.stdout,r.stderr)==(19,b"",b""),(start,r)
        batches+=1
    src.write_text(smoke)
    # One wrong upper bit must fail the public full-width assertion.
    negative=wd/"wrong.kru"
    negative.write_text(smoke.replace("93u64,12200160415121876738u64","93u64,12200160419416844034u64"))
    assert invoke([CLI,"build",negative,wd/"negative"]).returncode==0
    assert invoke([wd/"negative"]).returncode!=19
    prime_file=wd/"primes.kru"
    prime_text="use std::math::discrete160::primes as primes;\n"
    # Trial division over a contiguous interval is independent of the library's
    # Miller-Rabin path. The 61-bit Mersenne prime is also certified here by
    # the Lucas-Lehmer recurrence in Python.
    mersenne=(1<<61)-1
    ll=4
    for _ in range(59):
        ll=(ll*ll-2)%mersenne
    assert ll==0
    known=[(1,0),(2,1),(3,1),(4,0),(mersenne,1),(mersenne*7,0),
           (151*751*28351,0),(149491*747451*34233211,0),(MASK,0)]
    checks="\n".join(f"assert_equal(primes::is_prime({n}u64),{v}u64)" for n,v in known)
    prime_file.write_text(prime_text+"pub fn main()->i32{"+checks+"""
    for i in 0..4096 { let n:=cast<u64>(i);var want:=1u64;var d:=2u64;
    if n<2u64 {want=0u64}
    while d*d<=n {if n%d==0u64 {want=0u64}d=d+1u64}
    assert_equal(primes::is_prime(n),want) } ret 19;}""")
    r=invoke([CLI,"build",prime_file,wd/"primes"])
    assert r.returncode==0,r
    r=invoke([wd/"primes"])
    assert (r.returncode,r.stdout,r.stderr)==(19,b"",b""),r
    # Use a private copy of the resolver and library. Change only this fixture.
    # Check every installed module matches its pinned snapshot before mutation.
    generation=(ROOT/".kru-current").resolve()
    inventory_name = "stdlib314.sha256" if generation.name.startswith("r314-") else "stdlib313.sha256" if generation.name.startswith("r313-") else "stdlib312.sha256" if generation.name.startswith("r312-") else "stdlib308.sha256"
    inventory=(ROOT/"compiler/resolver165"/inventory_name).read_text().splitlines()
    assert sorted(p.relative_to(generation/"stdlib").as_posix() for p in (generation/"stdlib").rglob("*.kru"))==[row.split()[1] for row in inventory]
    for row in inventory:
        digest,name=row.split()
        p=generation/"stdlib"/name
        assert not p.is_symlink() and hashlib.sha256(p.read_bytes()).hexdigest()==digest
    isolated=wd/"private"
    isolated.mkdir()
    for n in ("kru","kru-stdlib-resolver"):
        shutil.copy2(generation/n,isolated/n)
    for n in ("compiler","runtime","build"):
        (isolated/n).symlink_to(ROOT/n,target_is_directory=True)
    shutil.copytree(generation/"stdlib",isolated/"stdlib")
    dest=wd/"changed"
    module=isolated/"stdlib/math/u64/bitops/bitlen.kru"
    original=module.read_bytes()
    module.write_bytes(original+b"\n")
    r=invoke([isolated/"kru","build",src,dest])
    assert r.returncode>0 and b"pin mismatch" in r.stderr and not dest.exists(),r
    module.unlink()
    module.symlink_to(generation/"stdlib/math/u64/bitops/bitlen.kru")
    r=invoke([isolated/"kru","build",src,dest])
    assert r.returncode>0 and r.stderr and not dest.exists(),r
    module.unlink()
    module.write_bytes(original)
    resolver=isolated/"kru-stdlib-resolver"
    resolver.write_bytes(resolver.read_bytes()+b"\0")
    r=invoke([isolated/"kru","build",src,dest])
    assert r.returncode>0 and r.stderr and not dest.exists(),r
    print(json.dumps({"input_words":len(nums),"full_width_results":8*len(nums),"source_batches":batches,"primary_prime_checks":4096+len(known),"public_commands":2,
                      "byte_identical_public_images":True,"authenticated_modules":len(inventory),
                      "damaged_or_symlinked_inputs_rejected":3},indent=2))


if __name__=="__main__":
    with tempfile.TemporaryDirectory(prefix="kru308-library-") as tmp:
        main(Path(tmp))
