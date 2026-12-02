#!/usr/bin/env python3
"""Frozen-R81/native-R82 CFG-fact differential and structural oracle.

Python supplies independent modular expectations and parses wire records only.
No Python/compiler/LLVM enters the actual Kru compilation pipeline.
"""
from pathlib import Path
import argparse
import ctypes as C
import hashlib
import json
import mmap
import multiprocessing as MP
import random
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
OLD = ROOT/"tests/r82/r81-ssa37.elf"
NEW = ROOT/"compiler/prebuilt/kru-ssa37.elf"
FRONT = ROOT/"compiler/prebuilt/kru-source37.elf"
MACHINE = ROOT/"compiler/prebuilt/kru-machine37.elf"
CTYPES = {"i32": C.c_int32, "u32": C.c_uint32, "i64": C.c_int64, "u64": C.c_uint64}
SEED = 820082
KINDS = ("dominating", "join_one", "join_zero", "copies", "nested", "stable_loop",
         "conflicting", "changing_loop", "call_stable", "call_result", "checked_cast", "large_constant")
ELIGIBLE = {"dominating", "join_one", "join_zero", "copies", "nested", "stable_loop", "call_stable"}


def stage(exe, data, *args):
    cp = subprocess.run([exe, *args], input=data, capture_output=True, timeout=20)
    assert cp.returncode == 0, (str(exe), cp.returncode, cp.stderr)
    return cp.stdout


def normalize(value, typ):
    width = int(typ[1:])
    value &= (1 << width)-1
    return value-(1 << width) if typ[0] == "i" and value >= 1 << (width-1) else value


def source(typ, kind):
    z, one, three, five = (str(n)+typ for n in (0, 1, 3, 5))
    branch = f"if c != 0 {{r += {three}}} else {{r += {five}}}"
    helper = ""
    if kind == "dominating":
        body = f"let one:={one};var r:=x;{branch};ret r*one"
        calc = lambda c, x: x+(3 if c != 0 else 5)
    elif kind in ("join_one", "join_zero", "conflicting"):
        yes, no = (one, one) if kind == "join_one" else ((z, z) if kind == "join_zero" else (one, z))
        body = f"var factor:={z};if c != 0 {{factor = {yes}}} else {{factor = {no}}};ret x*factor"
        calc = lambda c, x: x*(1 if kind == "join_one" else (0 if kind == "join_zero" else int(c != 0)))
    elif kind == "copies":
        body = f"let one:={one};var r:=x;{branch};let a:=one;let b:=a;ret r*b"
        calc = lambda c, x: x+(3 if c != 0 else 5)
    elif kind == "nested":
        body = f"let one:={one};var r:=x;{branch};if c > 2 {{r += 7{typ}}} else {{r += 11{typ}}};ret r*one"
        calc = lambda c, x: x+(3 if c != 0 else 5)+(7 if c > 2 else 11)
    elif kind == "stable_loop":
        body = f"let one:={one};var r:=x;var i:i32:=0i32;while i<c {{r = r*one+{three};i+=1i32}};ret r"
        calc = lambda c, x: x+3*max(c, 0)
    elif kind == "changing_loop":
        body = f"var factor:={one};var i:i32:=0i32;while i<c {{factor += {one};i+=1i32}};ret x*factor"
        calc = lambda c, x: x*(1+max(c, 0))
    elif kind == "checked_cast":
        other = {"i32": "u64", "u32": "i64", "i64": "u64", "u64": "i32"}[typ]
        body = f"let input:=1{other};let one:=cast<{typ}>(input);var r:=x;{branch};ret r*one"
        calc = lambda c, x: x+(3 if c != 0 else 5)
    elif kind == "large_constant":
        big = {"i32": (1 << 31)-1, "u32": (1 << 32)-1, "i64": 1 << 32, "u64": 1 << 32}[typ]
        body = f"let big:={big}{typ};var r:=x;{branch};ret r*big"
        calc = lambda c, x: (x+(3 if c != 0 else 5))*big
    else:
        helper = f"fn helper(n:i32,a:{typ})->{typ} {{if n<=0 {{ret a}};ret helper(n-1,a+{one})}}\n"
        if kind == "call_stable":
            body = f"let one:={one};let r:=helper(c,x);ret r*one"
            calc = lambda c, x: x+max(c, 0)
        else:
            body = "let factor:=helper(c,x);ret x*factor"
            calc = lambda c, x: x*(x+max(c, 0))
    text = f"pub fn main()->i32 {{ret 0}}\nfn tested(c:i32,x:{typ})->{typ} {{{body}}}\n"+helper
    return text.replace("};", "}\n"), calc


def hir_from_ssa(ssa):
    assert ssa[:8] == b"KRSSA059"
    size = struct.unpack_from("<I", ssa, 8)[0]
    return ssa[32:32+size]


def mul_count(hir, fn=1):
    nf, ni = struct.unpack_from("<II", hir, 8)
    first, count = struct.unpack_from("<HH", hir, 16+fn*8)
    offset = 16+nf*8
    return sum(hir[offset+i*8] in (4, 25) for i in range(first, first+count))


def load(image, typ):
    assert image[:4] == b"\x7fELF" and image[0x204] == 0xe8
    start = 0x209+struct.unpack_from("<i", image, 0x205)[0]
    assert image[start:start+8] == bytes.fromhex("48 c7 c0 00 00 00 00 c3")
    memory = mmap.mmap(-1, len(image), prot=mmap.PROT_READ | mmap.PROT_WRITE | mmap.PROT_EXEC)
    memory.write(image)
    fn = C.CFUNCTYPE(CTYPES[typ], C.c_int32, CTYPES[typ])(
        C.addressof(C.c_char.from_buffer(memory))+start+8)
    return memory, fn


def run_native_pair(old_image, new_image, typ, values, expected):
    """Isolate native loops so a compiler regression is a timed failure."""
    context = MP.get_context("fork")
    reader, writer = context.Pipe(duplex=False)
    def child():
        try:
            old_mem, old_fn = load(old_image, typ)
            new_mem, new_fn = load(new_image, typ)
            for c, x in values:
                want = expected(c, x)
                old_value, new_value = old_fn(c, x), new_fn(c, x)
                assert old_value == new_value == want, (typ, c, x, want, old_value, new_value)
            del old_fn, new_fn
            old_mem.close()
            new_mem.close()
            writer.send(None)
        except BaseException as exc:
            writer.send(repr(exc))
        finally:
            writer.close()
    proc = context.Process(target=child)
    proc.start()
    writer.close()
    proc.join(5)
    if proc.is_alive():
        proc.terminate()
        proc.join()
        reader.close()
        raise TimeoutError("native differential program exceeded5 seconds")
    assert proc.exitcode == 0 and reader.poll(), ("native crash/panic/no result", proc.exitcode)
    error = reader.recv()
    reader.close()
    proc.close()
    assert error is None, error
    return len(values)*2


def undefined_join(backend, kind="absorber"):
    # A parameter-controlled path bypasses the only v5 definition, then
    # v5*zero is read. Global facts must not erase that invalid read.
    records = [(1, 1, 0, 0, 0), (8, 0, 0, 0, 4), (1, 5, 0, 0, 1),
               (7, 0, 0, 0, 5), (7, 0, 0, 0, 5), (4, 6, 5, 1, 0), (6, 6, 0, 0, 0)]
    if kind == "self_cancel":
        records[5] = (20, 6, 5, 5, 0)
    elif kind == "neutral":
        records[0] = (1, 1, 0, 0, 1)
    elif kind == "producer":
        records[5:] = [(17, 7, 5, 0, 0), (4, 6, 7, 1, 0), (6, 6, 0, 0, 0)]
    tags = bytearray(256)
    for reg in (0, 1, 5, 6, 7):
        tags[reg] = 1
    hir = (b"KRHIR059"+struct.pack("<II", 1, len(records))+struct.pack("<HHBxxx", 0, len(records), 1)
           +b"".join(struct.pack("<BBBBI", *r) for r in records)
           +b"KRHTYP59"+struct.pack("<II", 1, len(records))+b"\x01"+tags)
    cp = subprocess.run([backend], input=hir, capture_output=True, timeout=10)
    assert cp.returncode != 0 and not cp.stdout, (backend, "undefined join accepted", cp)


def undefined_entry_backedge(backend, tag, opcode):
    records = [(8, 0, 0, 0, 4), (1, 5, 0, 0, 1), (1, 0, 0, 0, 1),
               (7, 0, 0, 0, 0), (opcode, 6, 5, 5, 0), (6, 6, 0, 0, 0)]
    tags = bytes([tag]*8)+bytes(248)
    hir = (b"KRHIR059"+struct.pack("<II", 1, 6)+struct.pack("<HHBxxx", 0, 6, 1)
           +b"".join(struct.pack("<BBBBI", *r) for r in records)
           +b"KRHTYP59"+struct.pack("<II", 1, 6)+bytes([tag])+tags)
    cp = subprocess.run([backend], input=hir, capture_output=True, timeout=10)
    assert cp.returncode != 0 and not cp.stdout, (backend, tag, opcode, "entry backedge invented an initialized local")


def main():
    global NEW
    parser = argparse.ArgumentParser()
    parser.add_argument("--expect-local-only", action="store_true", help="RED gate: old pipeline retains all target MULs")
    parser.add_argument("--backend", type=Path, default=NEW)
    parser.add_argument("--kind", choices=KINDS)
    parser.add_argument("--json", type=Path, default=ROOT/"docs/verification/r82/cfg-oracle.json")
    args = parser.parse_args()
    NEW = args.backend
    rng = random.Random(SEED)
    kinds = [args.kind] if args.kind else KINDS
    results = []
    calls = 0
    folder = ROOT/"build/r82/corpus"
    folder.mkdir(parents=True, exist_ok=True)
    for typ in CTYPES:
        width = int(typ[1:])
        values = [normalize(n, typ) for n in (0, 1, 2, 3, (1 << (width-1))-1, 1 << (width-1),
                                              (1 << width)-2, (1 << width)-1)]
        values += [normalize(rng.getrandbits(width), typ) for _ in range(32)]
        for kind in kinds:
            text, calc = source(typ, kind)
            (folder/f"{typ}-{kind}.kru").write_text(text)
            hir = stage(FRONT, text.encode(), "--typed")
            old = stage(OLD, hir)
            new = stage(NEW, hir)
            old_count = mul_count(hir_from_ssa(old))
            new_count = mul_count(hir_from_ssa(new))
            assert old_count >= 1, (typ, kind, "baseline fixture did not retain MUL")
            if args.expect_local_only:
                assert new_count == old_count, (typ, kind, new_count, old_count)
                assert new == old, (typ, kind, "fallback changed canonical SSA")
                continue
            if kind in ELIGIBLE:
                assert new_count == 0, (typ, kind, "missed cross-CFG simplification", old_count, new_count)
            else:
                assert new_count == old_count, (typ, kind, "conflicting fact incorrectly used", old_count, new_count)
            old_image = stage(MACHINE, stage(OLD, old))
            new_image = stage(MACHINE, stage(NEW, new))
            inputs = [(c, x) for c in (-3, 0, 1, 2, 3, 7, 12) for x in values]
            count = run_native_pair(old_image, new_image, typ, inputs, lambda c, x: normalize(calc(c, x), typ))
            calls += count
            row = {"type": typ, "kind": kind, "old_mul": old_count, "new_mul": new_count,
                   "calls": count, "old_elf_bytes": len(old_image), "new_elf_bytes": len(new_image),
                   "hir_records": struct.unpack_from("<I", hir, 12)[0]}
            results.append(row)
            print("PASS", typ, kind, old_count, "->", new_count, flush=True)
    if args.expect_local_only:
        print(f"Local-only baseline confirmed: {len(kinds)*4} canonical SSA outputs match frozenR81")
        return
    for backend in (OLD, NEW):
        for kind in ("absorber", "self_cancel", "neutral", "producer"):
            undefined_join(backend, kind)
        for tag, opcode in [(1, 16), (1, 20), (2, 3), (2, 28), (3, 3), (3, 28), (4, 16), (4, 20)]:
            undefined_entry_backedge(backend, tag, opcode)
    with tempfile.TemporaryDirectory(prefix="kru-r82-panic-") as td:
        work = Path(td)
        src = work/"panic.kru"
        src.write_text("fn f(x:u64,c:i32)->u64 {let z:=0u64;let bad:=x/z;"
                       "var r:=bad;if c!=0 {r+=1u64}\nret r*z}\n"
                       "pub fn main()->i32 {let r:=f(4u64,1);ret 0}\n")
        out = work/"panic"
        cp = subprocess.run([ROOT/"kru", "fast-build", src, out], capture_output=True, timeout=10)
        assert cp.returncode == 0, cp.stderr
        cp = subprocess.run([out], capture_output=True, timeout=10)
        assert cp.returncode == 101 and b"kru:" in cp.stderr and not cp.stdout, cp
        src.write_text("fn boom(n:i32)->u64 {if n>0 {ret boom(n-1)}\npanic();ret 0u64}\n"
                       "fn f(c:i32)->u64 {let z:=0u64;var r:=boom(2);if c!=0 {r+=1u64}\nret r*z}\n"
                       "pub fn main()->i32 {let r:=f(1);ret 0}\n")
        cp = subprocess.run([ROOT/"kru", "fast-build", src, out], capture_output=True, timeout=10)
        assert cp.returncode == 0, cp.stderr
        cp = subprocess.run([out], capture_output=True, timeout=10)
        assert cp.returncode == 101 and b"kru:" in cp.stderr and not cp.stdout, cp
        src.write_text("fn f(x:i32,c:i32)->u64 {let casted:=cast<u64>(x);var r:=casted;"
                       "if c!=0 {r+=1u64}\nret r*0u64}\n"
                       "pub fn main()->i32 {let r:=f(-1i32,1);ret 0}\n")
        cp = subprocess.run([ROOT/"kru", "fast-build", src, out], capture_output=True, timeout=10)
        assert cp.returncode == 0, cp.stderr
        cp = subprocess.run([out], capture_output=True, timeout=10)
        assert cp.returncode == 101 and b"kru:" in cp.stderr and not cp.stdout, cp
    report = {"revision": "R82", "seed": SEED, "programs": len(results), "native_calls": calls,
              "newly_simplified": sum(r["new_mul"] < r["old_mul"] for r in results),
              "results": results, "undefined_join_rejections": 8, "entry_backedge_rejections": 16,
              "panic_producers_preserved": ["division", "checked cast", "recursive call"],
              "old_ssa_sha256": hashlib.sha256(OLD.read_bytes()).hexdigest(),
              "new_ssa_sha256": hashlib.sha256(NEW.read_bytes()).hexdigest()}
    args.json.parent.mkdir(parents=True, exist_ok=True)
    args.json.write_text(json.dumps(report, indent=2)+"\n")
    print("CFG oracle PASS", len(results), "shapes,", calls, "native calls")


if __name__ == "__main__":
    main()
