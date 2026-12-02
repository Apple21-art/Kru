#!/usr/bin/env python3
"""Independent hashes, RFC vectors, boundary/lifecycle and native ABI checks."""
import argparse
import ctypes as C
import hashlib
import hmac
import json
import mmap
import struct
import tempfile
import random
import subprocess as S
from pathlib import Path

R = Path(__file__).resolve().parents[2]
DEFAULT_OBJECT = R / 'build/r169/libkru_crypto169.o'
ASSEMBLY = R / 'runtime/crypto169/kru_crypto169.S'
P, N = C.c_void_p, C.c_size_t
OK, INVALID, ALIAS, CAPACITY, STATE, LENGTH, OS, AUTH = 0, -1, -2, -3, -4, -5, -6, -7
U64 = (1 << 64) - 1


def make_lib(obj):
    so = D / (obj.stem + '.so')
    S.run(['ld', '-shared', '-z', 'noexecstack', '-o', so, obj], check=True)
    return C.CDLL(str(so))


def bind(lib, name, args):
    f = getattr(lib, 'kru_crypto169_' + name)
    f.argtypes, f.restype = args, C.c_int
    return f


def buffer(n, marker=0xA5):
    return (C.c_ubyte * n)(*([marker] * n))


def derive(prk, info, n):
    result = b''
    prev = b''
    for counter in range(1, (n + 31) // 32 + 1):
        prev = hmac.digest(prk, prev + info + bytes([counter]), 'sha256')
        result += prev
    return result[:n]


def hash_tests(lib, kind, context_len, rng):
    init = bind(lib, kind + '_init', [P, N])
    update = bind(lib, kind + '_update', [P, N, P, N])
    final = bind(lib, kind + '_final', [P, N, P, N])
    clear = bind(lib, kind + '_clear', [P, N])
    oneshot = bind(lib, kind, [P, N, P, N])
    oracle = getattr(hashlib, kind)
    digest_len = oracle().digest_size
    marker = 0xA5
    output = buffer(digest_len + 7)
    context = buffer(context_len + 9, 0)
    ctx_cap, out_cap = len(context), len(output)
    assert init(context, context_len - 1) == CAPACITY
    assert init(None, context_len) == INVALID
    assert init(C.addressof(context) + 1, context_len) == INVALID
    assert init(U64 - 7, context_len) == INVALID
    assert update(context, ctx_cap, None, 0) == STATE
    assert final(context, ctx_cap, output, out_cap) == STATE
    assert bytes(output) == bytes([marker]) * out_cap
    abc = {
        'sha256': 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
        'sha512': ('ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a'
                   '2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f'),
    }
    assert oneshot(b'abc', 3, output, out_cap) == OK
    assert bytes(output[:digest_len]).hex() == abc[kind]
    messages = [b'', b'abc', b'a' * 1000000]
    messages += [rng.randbytes(n) for n in (1, 55, 56, 57, 63, 64, 65, 111, 112, 113, 127, 128, 129, 511, 512, 513, 4095, 4096, 4097)]
    messages += [rng.randbytes(rng.randrange(20000)) for _ in range(60)]
    for m in messages:
        want = oracle(m).digest()
        assert oneshot(m, len(m), output, out_cap) == OK
        assert bytes(output[:digest_len]) == want
        assert bytes(output[digest_len:]) == bytes([marker]) * 7
        assert init(context, ctx_cap) == OK
        assert bytes(context[context_len:]) == bytes(9)
        assert update(context, ctx_cap, None, 0) == OK
        for pos in range(0, len(m), 173):
            chunk = m[pos:pos + 173]
            assert update(context, ctx_cap, chunk, len(chunk)) == OK
        snapshot = bytes(context)
        assert update(context, ctx_cap, C.addressof(context) + context_len, 1) == ALIAS
        assert update(context, ctx_cap, U64 - 7, 9) == INVALID
        assert update(context, ctx_cap, None, 1) == INVALID
        assert final(context, ctx_cap, output, digest_len - 1) == CAPACITY
        assert final(context, ctx_cap, context, ctx_cap) == ALIAS
        assert bytes(context) == snapshot
        assert final(context, ctx_cap, output, out_cap) == OK
        assert bytes(output[:digest_len]) == want
        assert bytes(context) == bytes(ctx_cap)
        assert update(context, ctx_cap, None, 0) == STATE
        assert final(context, ctx_cap, output, out_cap) == STATE
    assert init(context, ctx_cap) == OK and clear(context, ctx_cap) == OK
    assert bytes(context) == bytes(ctx_cap)
    assert oneshot(output, 1, output, out_cap) == ALIAS
    assert oneshot(None, 1, output, out_cap) == INVALID
    assert oneshot(b'', 0, U64 - 7, out_cap) == INVALID
    if kind == 'sha256':
        assert oneshot(1, 1 << 61, output, out_cap) == LENGTH
        assert init(context, ctx_cap) == OK
        assert update(context, ctx_cap, 1, 1 << 61) == LENGTH
        assert final(context, ctx_cap, output, out_cap) == OK
        assert bytes(output[:digest_len]) == oracle(b'').digest()
    if kind == 'sha512':
        # Test the otherwise impractical carry and rejection boundaries by
        # planting counters in an initialized private context in this fixture.
        assert init(context, ctx_cap) == OK
        C.memmove(C.addressof(context) + 64, struct.pack('<QQ', U64 - 127, 17), 16)
        assert update(context, ctx_cap, bytes(128), 128) == OK
        assert struct.unpack_from('<QQ', context, 64) == (0, 18)
        C.memmove(C.addressof(context) + 64, struct.pack('<QQ', U64, (1 << 61) - 1), 16)
        snapshot = bytes(context)
        assert update(context, ctx_cap, b'x', 1) == LENGTH
        assert bytes(context) == snapshot
        assert clear(context, ctx_cap) == OK
    return len(messages)


def mac_tests(lib, rng):
    mac = bind(lib, 'hmac_sha256', [P, N, P, N, P, N])
    verify = bind(lib, 'hmac_sha256_verify', [P, N, P, N, P, N])
    output = buffer(41)
    vectors = [
        (bytes([0x0b]) * 20, b'Hi There', 'b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7'),
        (b'Jefe', b'what do ya want for nothing?', '5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843'),
        (bytes([0xaa]) * 131, b'Test Using Larger Than Block-Size Key - Hash Key First', '60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54'),
    ]
    cases = [(k, m, bytes.fromhex(w)) for k, m, w in vectors]
    for klen in (0, 1, 16, 32, 63, 64, 65, 128, 131, 512):
        for mlen in (0, 1, 55, 56, 63, 64, 65, 511, 4096):
            k, m = rng.randbytes(klen), rng.randbytes(mlen)
            cases.append((k, m, hmac.digest(k, m, 'sha256')))
    for k, m, want in cases:
        assert mac(k, len(k), m, len(m), output, len(output)) == OK
        assert bytes(output[:32]) == want and bytes(output[32:]) == bytes([0xA5]) * 9
        assert verify(k, len(k), m, len(m), want, 32) == OK
        for pos in (0, 15, 31):
            bad = bytearray(want)
            bad[pos] ^= 1
            assert verify(k, len(k), m, len(m), bytes(bad), 32) == AUTH
        assert verify(k, len(k), m, len(m), want, 31) == INVALID
    snap = bytes(output)
    assert mac(output, 1, b'', 0, output, len(output)) == ALIAS
    assert mac(b'', 0, output, 1, output, len(output)) == ALIAS
    assert mac(b'', 0, b'', 0, output, 31) == CAPACITY
    assert mac(b'', 0, 1, 1 << 61, output, len(output)) == LENGTH
    assert bytes(output) == snap
    return len(cases)


def kdf_tests(lib, rng):
    extract = bind(lib, 'hkdf_sha256_extract', [P, N, P, N, P, N])
    expand = bind(lib, 'hkdf_sha256_expand', [P, N, P, N, P, N, N])
    combined = bind(lib, 'hkdf_sha256', [P, N, P, N, P, N, P, N, N])
    vectors = [
        (bytes(range(13)), b'\x0b' * 22, bytes(range(0xf0, 0xfa)), 42,
         '077709362c2e32df0ddc3f0dc47bba6390b6c73bb50f9c3122ec844ad7c2b3e5',
         '3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf34007208d5b887185865'),
        (bytes(range(0x60, 0xb0)), bytes(range(0x50)), bytes(range(0xb0, 0x100)), 82,
         '06a6b88c5853361a06104c9ceb35b45cef760014904671014a193f40c15fc244',
         'b11e398dc80327a1c8e7f78c596a49344f012eda2d4efad8a050cc4c19afa97c59045a99cac7827271cb41c65e590e09da3275600c2f09b8367793a9aca3db71cc30c58179ec3e87c14c01d5c1f3434f1d87'),
        (b'', b'\x0b' * 22, b'', 42,
         '19ef24a32c717b167f33a91d6f648bdf96596776afdb6377ac434c1c293ccb04',
         '8da4e775a563c18f715f802a063c5a31b8a11f5c5ee1879ec3454e5f3c738d2d9d201395faa4b61a96c8'),
    ]
    cases = [(s, k, i, n, bytes.fromhex(p), bytes.fromhex(o)) for s, k, i, n, p, o in vectors]
    for n in (0, 1, 31, 32, 33, 64, 65, 4096, 8159, 8160):
        salt, ikm, info = (rng.randbytes(rng.randrange(180)) for _ in range(3))
        prk = hmac.digest(salt, ikm, 'sha256')
        cases.append((salt, ikm, info, n, prk, derive(prk, info, n)))
    for salt, ikm, info, n, prk, want in cases:
        out = buffer(n + 11)
        p = buffer(35)
        assert extract(salt, len(salt), ikm, len(ikm), p, len(p)) == OK
        assert bytes(p[:32]) == prk and bytes(p[32:]) == b'\xa5' * 3
        assert expand(prk, 32, info, len(info), out, n, len(out)) == OK
        assert bytes(out[:n]) == want and bytes(out[n:]) == b'\xa5' * 11
        out = buffer(n + 11)
        assert combined(salt, len(salt), ikm, len(ikm), info, len(info), out, n, len(out)) == OK
        assert bytes(out[:n]) == want and bytes(out[n:]) == b'\xa5' * 11
    out = buffer(100)
    assert expand(b'x' * 31, 31, None, 0, out, 1, len(out)) == LENGTH
    assert expand(b'x' * 32, 32, None, 0, out, 8161, len(out)) == LENGTH
    assert expand(b'x' * 32, 32, None, 0, out, 101, len(out)) == CAPACITY
    assert expand(b'x' * 32, 32, out, 1, out, 1, len(out)) == ALIAS
    assert combined(out, 1, b'', 0, b'', 0, out, 1, len(out)) == ALIAS
    assert combined(b'', 0, out, 1, b'', 0, out, 1, len(out)) == ALIAS
    assert combined(b'', 0, b'', 0, out, 1, out, 1, len(out)) == ALIAS
    assert bytes(out) == b'\xa5' * len(out)
    return len(cases)


def rng_tests(lib):
    getrandom = bind(lib, 'getrandom', [P, N, N])
    assert getrandom(None, 0, 0) == OK
    assert getrandom(None, 1, 1) == INVALID
    assert getrandom(U64 - 7, 0, 9) == INVALID
    for n in (1, 32, 255, 256, 257, 8193):
        out = buffer(n + 16)
        assert getrandom(out, n + 1, n) == CAPACITY
        assert bytes(out) == b'\xa5' * len(out)
        assert getrandom(out, n, len(out)) == OK
        assert bytes(out[n:]) == b'\xa5' * 16
        if n >= 32:
            assert bytes(out[:n]) != b'\xa5' * n
    return 6


class Guarded:
    """One readable/writable page between PROT_NONE neighbors."""
    def __init__(self, size):
        page = mmap.PAGESIZE
        assert 0 < size <= page
        self.map = mmap.mmap(-1, page * 3)
        address = C.addressof(C.c_ubyte.from_buffer(self.map))
        protect = C.CDLL(None).mprotect
        protect.argtypes, protect.restype = [P, N, C.c_int], C.c_int
        assert protect(address, page, 0) == protect(address + 2 * page, page, 0) == 0
        self.ptr = address + 2 * page - size

    def __enter__(self):
        return self.ptr

    def __exit__(self, *_):
        self.map.close()


def guard_tests(lib, sha512=True):
    checks = 0
    for kind, ctx_len, digest_len in [('sha256', 120, 32), ('sha512', 216, 64)][:1 + sha512]:
        one = bind(lib, kind, [P, N, P, N])
        init = bind(lib, kind + '_init', [P, N])
        update = bind(lib, kind + '_update', [P, N, P, N])
        final = bind(lib, kind + '_final', [P, N, P, N])
        for n in (1, 55, 56, 64, 111, 112, 128, mmap.PAGESIZE):
            msg = bytes(j % 256 for j in range(n))
            want = getattr(hashlib, kind)(msg).digest()
            with Guarded(n) as data, Guarded(digest_len) as out, Guarded(ctx_len) as ctx:
                C.memmove(data, msg, n)
                assert one(data, n, out, digest_len) == OK
                assert C.string_at(out, digest_len) == want
                assert init(ctx, ctx_len) == OK
                assert update(ctx, ctx_len, data, n) == OK
                assert final(ctx, ctx_len, out, digest_len) == OK
                assert C.string_at(out, digest_len) == want
                assert C.string_at(ctx, ctx_len) == bytes(ctx_len)
            checks += 2
    mac = bind(lib, 'hmac_sha256', [P, N, P, N, P, N])
    verify = bind(lib, 'hmac_sha256_verify', [P, N, P, N, P, N])
    expand = bind(lib, 'hkdf_sha256_expand', [P, N, P, N, P, N, N])
    getrandom = bind(lib, 'getrandom', [P, N, N])
    with Guarded(131) as key, Guarded(65) as message, Guarded(32) as tag, Guarded(33) as out:
        k, m = bytes(range(131)), bytes(range(65))
        C.memmove(key, k, len(k))
        C.memmove(message, m, len(m))
        assert mac(key, 131, message, 65, tag, 32) == OK
        assert C.string_at(tag, 32) == hmac.digest(k, m, 'sha256')
        assert verify(key, 131, message, 65, tag, 32) == OK
        assert expand(tag, 32, message, 65, out, 33, 33) == OK
        assert C.string_at(out, 33) == derive(C.string_at(tag, 32), m, 33)
        assert getrandom(out, 33, 33) == OK
    return checks + 4


def rng_fault_tests():
    # Replace only the syscall instruction with a helper that models EINTR,
    # then a short success, then an OS error or completed fill.
    source = ASSEMBLY.read_text()
    needle = '\tsyscall\n'
    assert source.count(needle) == 1
    source = source.replace(needle, '\tcall .Ltest_getrandom\n') + """
.text
.globl crypto169_fault_reset
crypto169_fault_reset:
    mov byte ptr [rip+.Ltest_mode],dil
    mov dword ptr [rip+.Ltest_calls],0
    ret
.Ltest_getrandom:
    inc dword ptr [rip+.Ltest_calls]
    cmp dword ptr [rip+.Ltest_calls],1
    je .Ltest_eintr
    cmp dword ptr [rip+.Ltest_calls],2
    je .Ltest_short
    cmp byte ptr [rip+.Ltest_mode],0
    jne .Ltest_eio
    mov rax,rsi
    jmp .Ltest_write
.Ltest_short:
    mov eax,17
.Ltest_write:
    mov rcx,rax
    push rax
    push rdi
    mov al,0x3c
    rep stosb
    pop rdi
    pop rax
    ret
.Ltest_eintr:
    mov rax,-4
    ret
.Ltest_eio:
    mov rax,-5
    ret
.bss
.balign 4
.Ltest_calls: .skip 4
.Ltest_mode: .skip 1
"""
    asm = D / 'crypto_rng_fault.S'
    obj = D / 'crypto_rng_fault.o'
    asm.write_text(source)
    S.run(['as', '--64', '-I', R, '-o', obj, asm], check=True)
    lib = make_lib(obj)
    reset = lib.crypto169_fault_reset
    reset.argtypes, reset.restype = [C.c_int], None
    getrandom = bind(lib, 'getrandom', [P, N, N])
    out = buffer(310)
    reset(0)
    assert getrandom(out, 300, len(out)) == OK
    assert bytes(out) == b'\x3c' * 300 + b'\xa5' * 10
    reset(1)
    out = buffer(310)
    assert getrandom(out, 300, len(out)) == OS
    assert bytes(out) == bytes(17) + b'\xa5' * 293
    return 2


def native_link_tests(obj):
    asm, entry, executable = (D / name for name in ('entry.S', 'entry.o', 'hash-native'))
    asm.write_text(""".intel_syntax noprefix
.text
.globl _start
_start:
    lea rdi,[rip+.Labc]
    mov esi,3
    lea rdx,[rip+.Lresult]
    mov ecx,64
    call kru_crypto169_sha256
    test eax,eax
    jnz .Lfail
    movabs rdx,0xeacf018fbf1678ba
    cmp [rip+.Lresult],rdx
    jne .Lfail
    lea rdi,[rip+.Labc]
    mov esi,3
    lea rdx,[rip+.Lresult]
    mov ecx,64
    call kru_crypto169_sha512
    test eax,eax
    jnz .Lfail
    movabs rdx,0xba7a6193a135afdd
    cmp [rip+.Lresult],rdx
    jne .Lfail
    lea rdi,[rip+.Lresult]
    mov esi,32
    mov edx,64
    call kru_crypto169_getrandom
    mov edi,eax
    jmp .Lexit
.Lfail:
    mov edi,1
.Lexit:
    mov eax,60
    syscall
.section .rodata
.Labc: .ascii "abc"
.bss
.Lresult: .skip 64
.section .note.GNU-stack,"",@progbits
""")
    S.run(['as', '--64', '-o', entry, asm], check=True)
    S.run([R / 'kru', 'link', executable, entry, obj], check=True)
    S.run([executable], check=True)
    image = executable.read_bytes()
    assert struct.unpack_from('<HH', image, 16) == (3, 62)
    phoff, _, _, _, ent, num = struct.unpack_from('<QQIHHH', image, 32)
    assert all(struct.unpack_from('<I', image, phoff + i * ent)[0] not in (2, 3) for i in range(num))
    return len(image)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--object', type=Path)
    args = parser.parse_args()
    global D
    with tempfile.TemporaryDirectory(prefix='kru-crypto169-') as work:
        D = Path(work)
        obj = args.object or DEFAULT_OBJECT
        if args.object is None and not obj.exists():
            obj = D / 'crypto169.o'
            frozen = R / 'runtime/crypto169/libkru_crypto169.o.hex'
            obj.write_bytes(bytes.fromhex(frozen.read_text()))
        lib = make_lib(obj)
        rng = random.Random(169256)
        results = {'sha256_messages': hash_tests(lib, 'sha256', 120, rng),
                   'sha512_messages': hash_tests(lib, 'sha512', 216, rng),
                   'hmac_sha256_cases': mac_tests(lib, rng),
                   'hkdf_sha256_cases': kdf_tests(lib, rng),
                   'getrandom_sizes': rng_tests(lib),
                   'guarded_calls': guard_tests(lib),
                   'getrandom_fault_controls': rng_fault_tests(),
                   'native_linked_executable_bytes': native_link_tests(obj),
                   'object_sha256': hashlib.sha256(obj.read_bytes()).hexdigest()}
    print(json.dumps({'status': 'PASS', **results}, sort_keys=True))


if __name__ == '__main__':
    main()
