"""Native post-verification SIMD emission and ordered scalar fallbacks."""
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
WIDE = Path(os.environ.get("KRU_R230_BIN", ROOT / "kru-wide180")).resolve()

SOURCE = """
fn sum_bytes(b:buffer,n:i32,start:i32,seed:i32)->i32 {
    var sum:i32=seed;
    for i in start..n { sum+=b[i]; }
    ret sum;
}
fn fill_bytes(b:buffer,n:i32,start:i32,v:i32)->i32 {
    for i in start..n { b[i]=v; }
    ret n;
}
fn main()->i32 {
    let a:buffer=buf(137);
    let b:buffer=subbuf(a,7,129);
    let n:i32=getc();
    let start:i32=getc()-1;
    let v:i32=getc();
    let count:i32=fill_bytes(b,n,start,v);
    ret sum_bytes(b,count,start,5)+a[0]+a[6]+a[136];
}
"""

with tempfile.TemporaryDirectory(prefix="kru-r230-vectors-") as temporary:
    t = Path(temporary)
    source, elf = t / "bytes.kru", t / "vector"
    source.write_text(SOURCE)
    subprocess.run([WIDE, source, elf, "--ssa-cfg", "--baseline"], check=True)
    text = subprocess.check_output([os.environ.get("OBJDUMP", "objdump"),
                                    "-D", "-b", "binary", "-m", "i386:x86-64",
                                    "-M", "intel", "--start-address=256", elf], text=True)
    assert re.search(r"\bpsadbw\b", text), "checked byte sum did not vectorize"
    assert re.search(r"\bmovdqu\s+XMMWORD PTR \[rdi", text), "checked fill did not vectorize"
    plain = t / "plain"
    subprocess.run([WIDE, source, plain, "--ssa-cfg", "--scalar-loops"], check=True)
    public = t / "public"
    subprocess.run([ROOT / "kru", "wide-build", source, public, "--scalar-loops"], check=True)
    assert plain.read_bytes() == public.read_bytes()
    public_strict = t / "public-strict"
    subprocess.run([ROOT / "kru", "ssa-cfg-build", source, public_strict,
                    "--scalar-loops", "--baseline"], check=True)
    assert plain.read_bytes() == public_strict.read_bytes()
    packet, replay = t / "bytes.krmach", t / "replay"
    subprocess.run([ROOT / "kru", "emit-ssa-machine", source, packet], check=True)
    subprocess.run([ROOT / "kru", "wide-build", packet, replay, "--baseline"], check=True)
    assert elf.read_bytes() == replay.read_bytes()
    for n in (0, 1, 15, 16, 17, 19, 31, 32, 33, 63, 64, 65, 66, 95, 96, 128, 129, 130, 255):
        for start in (-1, 0, 1, 7, 17, 65, 129, 130, 254):
            value = (n * 13 + start) % 256
            expected = 5 if start >= n else 101 if start < 0 or n > 129 else ((n-start)*value+5) % 256
            for binary in (elf, plain):
                actual = subprocess.run([binary], input=bytes((n,start+1,value)),
                                        capture_output=True, timeout=2)
                assert (actual.returncode, actual.stdout, actual.stderr) == (expected, b"", b""), (n,start,value,binary)
    for suffix, mutation, data, expected in (
            ("negative_value", "let v:i32=getc()-1;", bytes((65,1,0)), 101),
            ("zero_trip_bad_value", "let v:i32=getc()-1;", bytes((0,1,0)), 5),
            ("overflow", "let v:i32=getc();", bytes((129,1,255)), (2147483640+129*255)%256)):
        transformed = SOURCE.replace("let v:i32=getc();", mutation)
        if suffix == "overflow":
            transformed = transformed.replace("count,start,5", "count,start,2147483640")
        source.write_text(transformed)
        sample = t / suffix
        subprocess.run([WIDE, source, sample, "--ssa-cfg"], check=True)
        assert subprocess.run([sample], input=data, timeout=2).returncode == expected

print("R230 automatic SSE2 byte reduction/fill, bounds, alignment, tails and overflow passed")

COPY = """
fn copy_bytes(dst:buffer,src:buffer,n:i32,start:i32)->i32 {
    for i in start..n { dst[i]=src[i]; }
    ret n;
}
fn main()->i32 {
    let first:buffer=buf(162);
    let separate:buffer=buf(162);
    let loaded:i32=readbuf(first,162);
    let n:i32=getc();
    let offset:i32=getc();
    let aliased:i32=getc();
    var src:buffer=subbuf(first,1,129);
    var dst:buffer=subbuf(separate,3,129);
    if aliased==1 {dst=subbuf(first,1+offset,129);}
    if aliased==2 {src=subbuf(first,1+offset,129); dst=subbuf(first,1,129);}
    let done:i32=copy_bytes(dst,src,n,0);
    let written:i32=writebuf(dst,129);
    ret done;
}
"""

with tempfile.TemporaryDirectory(prefix="kru-r230-copy-") as temporary:
    t = Path(temporary)
    source, elf, plain = t / "bytes.kru", t / "vector", t / "plain"
    source.write_text(COPY)
    subprocess.run([WIDE, source, elf, "--ssa-cfg", "--baseline"], check=True)
    subprocess.run([WIDE, source, plain, "--ssa-cfg", "--scalar-loops"], check=True)
    text = subprocess.check_output(["objdump", "-D", "-b", "binary",
                                    "-m", "i386:x86-64", "-M", "intel",
                                    "--start-address=256", elf], text=True)
    assert re.search(r"\bmovdqu\s+xmm\d+,XMMWORD PTR \[rsi", text), "checked byte copy did not vectorize"
    pattern = bytes(i*13 % 256 for i in range(162))
    for n in (0, 15, 31, 32, 33, 64, 129, 130):
        for mode in (0, 1, 2):
            for offset in (0, 1, 15, 31):
                first, separate = bytearray(pattern), bytearray(162)
                src = first
                dst, dst_at = (separate, 3) if mode == 0 else (first, 1 + (offset if mode == 1 else 0))
                src_at = 1 + (offset if mode == 2 else 0)
                want = (101, b"") if n > 129 else (n, None)
                if want[1] is None:
                    for i in range(n):
                        dst[dst_at+i] = src[src_at+i]
                    want = (n, dst[dst_at:dst_at+129])
                for sample in (elf, plain):
                    actual = subprocess.run([sample], input=pattern+bytes((n,offset,mode)),
                                            capture_output=True, timeout=2)
                    assert (actual.returncode, actual.stdout, actual.stderr) == (*want, b""), (n,mode,offset,sample)

print("R230 automatic SSE2 byte copy and ordered overlapping aliases passed")

WIDE_SOURCE = """
fn reduce(b:buffer,start:i64,end:i64)->i32 {
    var sum:i32=7;
    for i in start..end {sum+=get64(b,i);}
    ret sum;
}
fn main()->i32 {
    let a:buffer=buf64(129);
    let fill:i64=fillbuf64(a,255,129);
    let mode:i32=getc();
    if mode==1 {
        let gone:i32=releasebuf(a);
        ret reduce(a,0,129);
    }
    if mode==2 {ret reduce(a,-1,129);}
    if mode==3 {ret reduce(a,0,4294967425);}
    if mode==4 {
        let gone:i32=releasebuf(a);
        ret reduce(a,129,129);
    }
    ret reduce(a,0,129);
}
"""
with tempfile.TemporaryDirectory(prefix="kru-r230-64-") as temporary:
    t = Path(temporary)
    source, elf = t / "wide.kru", t / "wide"
    source.write_text(WIDE_SOURCE)
    subprocess.run([WIDE, source, elf, "--ssa-cfg", "--baseline"], check=True)
    text = subprocess.check_output(["objdump", "-D", "-b", "binary", "-m", "i386:x86-64",
                                    "--start-address=256", elf], text=True)
    assert "psadbw" in text, "signed i64 byte reduction did not vectorize"
    for mode, expected in enumerate(((7+129*255)%256,101,101,101,7)):
        assert subprocess.run([elf], input=bytes([mode]), timeout=2).returncode == expected
print("R230 signed i64 SIMD bounds and revoked descriptor checks passed")
