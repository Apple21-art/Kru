"""Actual native object public ABI, guarded exact results and callee saves."""
from pathlib import Path
import ctypes as C
import hashlib
import json
import mmap
import random
import subprocess as S
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
U, Z = C.c_uint64, C.c_size_t
P = C.POINTER(U)
page = mmap.PAGESIZE
libc = C.CDLL(None)
libc.mprotect.argtypes = [C.c_void_p, Z, C.c_int]


def guarded(n, end):
    size = ((n * 8 + page - 1) // page) * page
    memory = mmap.mmap(-1, size + 2 * page, prot=3)
    address = C.addressof(C.c_char.from_buffer(memory))
    assert libc.mprotect(address, page, 0) == 0
    assert libc.mprotect(address + page + size, page, 0) == 0
    return memory, C.cast(address + page + (size - n * 8 if end else 0), P)


def close(memory):
    assert libc.mprotect(C.addressof(C.c_char.from_buffer(memory)), len(memory), 3) == 0
    memory.close()


obj = Path(sys.argv[1]).resolve()
g = random.Random(16005)
calls = 0
with tempfile.TemporaryDirectory() as td:
    d = Path(td)
    abi = (ROOT / 'tests/r146/abi.S').read_text()
    abi = abi.replace('test_speed146_abi', 'test_div160_abi').replace('sub rsp,24', 'sub rsp,40').replace('add rsp,24', 'add rsp,40')
    abi = abi.replace('mov rax,[rsp+80]\n mov [rsp],rax\n mov rax,[rsp+88]\n mov [rsp+8],rax',
                      'mov rax,[rsp+96]\n mov [rsp],rax\n mov rax,[rsp+104]\n mov [rsp+8],rax\n mov rax,[rsp+112]\n mov [rsp+16],rax\n mov rax,[rsp+120]\n mov [rsp+24],rax')
    abi = abi.replace('call kru_mp52_mul_speed', 'call kru_big53_udivrem_compact')
    (d / 'abi.S').write_text(abi)
    S.run(['as', '--64', '-o', d / 'abi.o', d / 'abi.S'], check=True)
    S.run(['ld', '-shared', '-z', 'noexecstack', '-o', d / 'abi.so', obj, d / 'abi.o'], check=True)
    lib = C.CDLL(str(d / 'abi.so'))
    f = lib.test_div160_abi
    f.argtypes, f.restype = [P, Z, P, Z, P, Z, P, Z, P, Z], C.c_int
    query = lib.kru_big53_fast_div_scratch_limbs
    query.argtypes, query.restype = [Z, Z], Z
    for an, bn in [(38, 7), (192, 128), (194, 129), (1029, 513), (4101, 2049), (32773, 16385)]:
        for shift in [0, 1, 31, 63]:
            for end in [False, True]:
                cap, qn = max(an + bn + 1, query(an, bn)), an - bn + 1
                sizes = [an, bn, qn, bn, cap]
                pairs = [guarded(n, end) for n in sizes]
                a, b, q, r, work = [p for memory, p in pairs]
                av = g.getrandbits(64 * an) | (1 << (64 * an - 1))
                bv = (g.getrandbits(64 * bn) >> shift) | (1 << (64 * bn - shift - 1)) | 1
                C.memmove(a, av.to_bytes(8 * an, 'little'), 8 * an)
                C.memmove(b, bv.to_bytes(8 * bn, 'little'), 8 * bn)
                before = C.string_at(a, 8 * an), C.string_at(b, 8 * bn)
                assert f(a, an, b, bn, q, qn, r, bn, work, cap) == 0
                assert (int.from_bytes(C.string_at(q, 8 * qn), 'little'), int.from_bytes(C.string_at(r, 8 * bn), 'little')) == divmod(av, bv)
                assert (C.string_at(a, 8 * an), C.string_at(b, 8 * bn)) == before
                for memory, p in pairs:
                    close(memory)
                calls += 1
print(json.dumps(dict(guarded_abi_divisions=calls, object_sha256=hashlib.sha256(obj.read_bytes()).hexdigest(),
                     scope='Exact Python quotient/remainder; protected pages both edges; SysV callee saves, direction flag and stack arguments.')))
