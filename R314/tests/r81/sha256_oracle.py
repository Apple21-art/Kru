#!/usr/bin/env python3
"""Test the exact production SHA module with independent answers; development only."""
from pathlib import Path
import argparse
import ctypes as C
import hashlib
import json
import mmap
import platform
import random
import struct
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
SEED = 0x81A256


def build(source, folder, symbols=()):
    assert source.is_file(), "missing production SHA-256 implementation"
    subprocess.run(["as", "--64", *symbols, "-o", folder/"sha.o", source], check=True, capture_output=True)
    subprocess.run(["as", "--64", "-o", folder/"abi.o", ROOT/"tests/r81/sha256_harness.S"], check=True, capture_output=True)
    subprocess.run(["ld", "-shared", "-z", "noexecstack", "--build-id=none", "-o", folder/"sha.so",
                    folder/"sha.o", folder/"abi.o"], check=True, capture_output=True)
    lib = C.CDLL(str(folder/"sha.so"))
    lib.kru_sha256_init.argtypes = [C.c_void_p]
    lib.kru_sha256_update.argtypes = [C.c_void_p, C.c_void_p, C.c_uint64]
    lib.kru_sha256_update.restype = C.c_int
    lib.kru_sha256_final.argtypes = [C.c_void_p, C.c_void_p]
    lib.sha256_abi_check.argtypes = [C.c_void_p, C.c_void_p, C.c_uint64, C.c_void_p]
    lib.sha256_abi_check.restype = C.c_int
    return lib


def context():
    # Sentinels catch writes outside the documented 112-byte context.
    raw = C.create_string_buffer(b"\xa5"*144, 144)
    return raw, C.byref(raw, 16)


def check_guards(raw):
    assert raw.raw[:16] == raw.raw[-16:] == b"\xa5"*16, "context overrun"


def digest(lib, chunks):
    raw, ctx = context()
    out = C.create_string_buffer(b"\x5a"*64, 64)
    lib.kru_sha256_init(ctx)
    for data in chunks:
        buf = C.create_string_buffer(data) if data else None
        assert lib.kru_sha256_update(ctx, buf, len(data)) == 1
        check_guards(raw)
    lib.kru_sha256_final(ctx, C.byref(out, 16))
    check_guards(raw)
    assert out.raw[:16] == out.raw[-16:] == b"\x5a"*16, "digest overrun"
    return out.raw[16:48]


def records(path):
    current = {}
    for line in path.read_text().splitlines():
        if " = " not in line or line.startswith("#"):
            continue
        key, value = line.split(" = ", 1)
        current[key] = value
        if key == "MD":
            yield current
            current = {}


def test(lib, monte=True):
    rng = random.Random(SEED)
    counts = {"nist_examples": 0, "cavp_short": 0, "cavp_long": 0,
              "cavp_monte_hashes": 0, "cavp_monte_checkpoints": 0,
              "differential": 0, "segmented": 0, "guard_pages": 0, "abi": 0}
    # Published NIST NSRL SHA-256 examples; literals are independent of hashlib.
    examples = [
        (b"abc", "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"),
        (b"abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq", "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1"),
        (b"a"*1_000_000, "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0")]
    for data, answer in examples:
        assert digest(lib, [data]).hex() == answer
        counts["nist_examples"] += 1
    for tag, name in [("cavp_short", "SHA256ShortMsg.rsp"), ("cavp_long", "SHA256LongMsg.rsp")]:
        for case in records(ROOT/"tests/r81/vectors"/name):
            bits = int(case["Len"])
            assert bits % 8 == 0
            data = bytes.fromhex(case["Msg"])[:bits//8]
            assert len(data)*8 == bits
            answer = bytes.fromhex(case["MD"])
            assert digest(lib, [data]) == answer, (name, bits)
            counts[tag] += 1
        assert counts[tag] == (65 if tag == "cavp_short" else 64), ("incomplete CAVP corpus", name, counts[tag])
    lengths = list(range(130)) + [255, 256, 257, 511, 512, 513, 4095, 4096, 4097,
                                 16383, 16384, 16385, 32767, 32768, 65537]
    lengths += [rng.randrange(0, 131073) for _ in range(200)]
    for n in lengths:
        data = rng.randbytes(n)
        want = hashlib.sha256(data).digest()
        assert digest(lib, [data]) == want, ("differential", n)
        counts["differential"] += 1
        chunks = [b""]
        pos = 0
        while pos < n:
            size = rng.choice([1, 7, 31, 55, 56, 63, 64, 65, 127, 4096, 16384])
            chunks.extend([data[pos:pos+size], b""])
            pos += size
        assert digest(lib, chunks) == want, ("segmented", n)
        counts["segmented"] += 1
    # ABI checks include direct block processing and buffered/final blocks.
    for n in [0, 1, 55, 56, 63, 64, 65, 127, 128, 16385]:
        data = rng.randbytes(n)
        raw, ctx = context()
        buf = C.create_string_buffer(data)
        out = C.create_string_buffer(32)
        assert lib.sha256_abi_check(ctx, buf, n, out) == 1, ("nonvolatile clobber", n)
        assert out.raw == hashlib.sha256(data).digest()
        check_guards(raw)
        counts["abi"] += 1
    # Place the last input byte against an inaccessible page to catch overreads.
    libc = C.CDLL(None, use_errno=True)
    libc.mprotect.argtypes = [C.c_void_p, C.c_size_t, C.c_int]
    for n in [0, 1, 55, 56, 63, 64, 65, 127, 128]:
        memory = mmap.mmap(-1, 2*mmap.PAGESIZE, prot=mmap.PROT_READ | mmap.PROT_WRITE)
        address = C.addressof(C.c_char.from_buffer(memory))
        data = rng.randbytes(n)
        memory[mmap.PAGESIZE-n:mmap.PAGESIZE] = data
        assert libc.mprotect(address+mmap.PAGESIZE, mmap.PAGESIZE, 0) == 0
        raw, ctx = context()
        out = C.create_string_buffer(32)
        lib.kru_sha256_init(ctx)
        assert lib.kru_sha256_update(ctx, address+mmap.PAGESIZE-n, n) == 1
        lib.kru_sha256_final(ctx, out)
        assert out.raw == hashlib.sha256(data).digest()
        check_guards(raw)
        memory.close()
        counts["guard_pages"] += 1
    # Synthetic near-limit context tests counter validation, not huge-message hashing.
    raw, ctx = context()
    lib.kru_sha256_init(ctx)
    struct.pack_into("<QQ", raw, 16+32, (1 << 61)-2, 62)
    byte = C.create_string_buffer(b"x")
    before = raw.raw
    assert lib.kru_sha256_update(ctx, byte, 2) == 0 and raw.raw == before
    assert lib.kru_sha256_update(ctx, byte, (1 << 64)-1) == 0 and raw.raw == before
    assert lib.kru_sha256_update(ctx, byte, 1) == 1
    assert struct.unpack_from("<Q", raw, 16+32)[0] == (1 << 61)-1
    before = raw.raw
    assert lib.kru_sha256_update(ctx, None, 0) == 1 and raw.raw == before
    assert lib.kru_sha256_update(ctx, byte, 1) == 0 and raw.raw == before
    check_guards(raw)
    if monte:
        path = ROOT/"tests/r81/vectors/SHA256Monte.rsp"
        cases = list(records(path))
        assert len(cases) == 100, "incomplete CAVP Monte Carlo corpus"
        seedline = next(line for line in path.read_text().splitlines() if line.startswith("Seed = "))
        seed = bytes.fromhex(seedline.split(" = ", 1)[1])
        for index, case in enumerate(cases):
            assert int(case["COUNT"]) == index
            a = b = c = seed
            for _ in range(1000):
                a, b, c = b, c, digest(lib, [a+b+c])
                counts["cavp_monte_hashes"] += 1
            assert c.hex() == case["MD"], ("Monte Carlo", case["COUNT"])
            seed = c
            counts["cavp_monte_checkpoints"] += 1
    return counts


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, default=ROOT/"compiler/native_driver/sha256.S")
    parser.add_argument("--no-monte", action="store_true")
    parser.add_argument("--dispatch", action="store_true")
    parser.add_argument("--force-scalar", action="store_true")
    parser.add_argument("--json", type=Path, default=ROOT/"docs/verification/r81/sha256-oracle.json")
    args = parser.parse_args()
    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="kru-r81-sha-") as td:
        flags = ["--defsym", "KRU_SHA_DISPATCH=1"] if args.dispatch or args.force_scalar else []
        if args.force_scalar:
            flags += ["--defsym", "KRU_SHA_FORCE_SCALAR=1"]
        lib = build(args.source, Path(td), flags)
        counts = test(lib, not args.no_monte)
    report = {"revision": "R81", "source_sha256": hashlib.sha256(args.source.read_bytes()).hexdigest(),
              "seed": SEED, "platform": platform.platform(), "counts": counts,
              "seconds": round(time.monotonic()-started, 3),
              "length_limit": "2^61-1 bytes; synthetic counter rejection tested, not actually streamed",
              "validation": "known-answer/differential testing, not formal NIST CAVP validation"}
    args.json.parent.mkdir(parents=True, exist_ok=True)
    args.json.write_text(json.dumps(report, indent=2)+"\n")
    print("SHA-256 PASS", json.dumps(counts), flush=True)


if __name__ == "__main__":
    main()
