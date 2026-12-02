#!/usr/bin/env python3
"""Exercise the freestanding R169 AEAD object through its exported ABI."""

import argparse
import ctypes as C
import hashlib
import json
from pathlib import Path
import random
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OBJECT = ROOT / 'build/r169/libkru_cryptoaead169.o'
TEXT_MAX = (2**32 - 1) * 64
UINTPTR_MAX = 2**64 - 1
INVALID, ALIAS, CAPACITY, AUTH = -1, -2, -3, -4

# RFC 8439, Section 2.8.2. Octets are kept verbatim for the known-answer test.
RFC_KEY = bytes(range(0x80, 0xa0))
RFC_NONCE = bytes.fromhex('070000004041424344454647')
RFC_AAD = bytes.fromhex('50515253c0c1c2c3c4c5c6c7')
RFC_PLAINTEXT = bytes.fromhex('''
    4c616469657320616e642047656e746c 656d656e206f662074686520636c6173
    73206f66202739393a20496620492063 6f756c64206f6666657220796f75206f
    6e6c79206f6e652074697020666f7220 746865206675747572652c2073756e73
    637265656e20776f756c642062652069 742e
''')
RFC_CIPHERTEXT = bytes.fromhex('''
    d31a8d34648e60db7b86afbc53ef7ec2 a4aded51296e08fea9e2b5a736ee62d6
    3dbea45e8ca9671282fafb69da92728b 1a71de0a9e060b2905d6a5b67ecd3b36
    92ddbd7f2d778b8c9803aee328091b58 fab324e4fad675945585808b4831d7bc
    3ff4def08e4b7a9de576d26586cec64b 6116
''')
RFC_TAG = bytes.fromhex('1ae10b594f09e26a7e902ecbd0600691')

# RFC 8439, Appendix A.5. This vector crosses four ChaCha block boundaries.
APPENDIX_KEY = bytes.fromhex('1c9240a5eb55d38af333888604f6b5f0473917c1402b80099dca5cbc207075c0')
APPENDIX_NONCE = bytes.fromhex('000000000102030405060708')
APPENDIX_AAD = bytes.fromhex('f33388860000000000004e91')
APPENDIX_PLAINTEXT = bytes.fromhex('''
    496e7465726e65742d44726166747320 61726520647261667420646f63756d65
    6e74732076616c696420666f72206120 6d6178696d756d206f6620736978206d
    6f6e74687320616e64206d6179206265 20757064617465642c207265706c6163
    65642c206f72206f62736f6c65746564 206279206f7468657220646f63756d65
    6e747320617420616e792074696d652e 20497420697320696e617070726f7072
    6961746520746f2075736520496e7465 726e65742d4472616674732061732072
    65666572656e6365206d617465726961 6c206f7220746f206369746520746865
    6d206f74686572207468616e20617320 2fe2809c776f726b20696e2070726f67
    726573732e2fe2809d
''')
APPENDIX_CIPHERTEXT = bytes.fromhex('''
    64a0861575861af460f062c79be643bd 5e805cfd345cf389f108670ac76c8cb2
    4c6cfc18755d43eea09ee94e382d26b0 bdb7b73c321b0100d4f03b7f355894cf
    332f830e710b97ce98c8a84abd0b9481 14ad176e008d33bd60f982b1ff37c855
    9797a06ef4f0ef61c186324e2b350638 3606907b6a7c02b0f9f6157b53c867e4
    b9166c767b804d46a59b5216cde7a4e9 9040c5a40433225ee282a1b0a06c523e
    af4534d7f83fa1155b0047718cbc546a 0d072b04b3564eea1b422273f548271a
    0bb2316053fa76991955ebd63159434e cebb4e466dae5a1073a6727627097a10
    49e617d91d361094fa68f0ff77987130 305beaba2eda04df997b714d6c6f2c29
    a6ad5cb4022b02709b
''')
APPENDIX_TAG = bytes.fromhex('eead9d67890cbb22392336fea1851f38')


def exact_buffer(data):
    return C.create_string_buffer(data, len(data))


def load_api(obj, directory):
    assert obj.is_file(), f'missing native AEAD object: {obj}'
    assert obj.stat().st_size <= 49152
    assert subprocess.check_output(['nm', '-u', obj]) == b'', 'undefined object symbols'
    defined = subprocess.check_output(['nm', '-g', '--defined-only', obj], text=True)
    assert {line.split()[-1] for line in defined.splitlines()} == {
        'kru_aead169_seal', 'kru_aead169_open',
    }
    so = directory / 'aead.so'
    subprocess.run(['ld', '-shared', '-z', 'noexecstack', '-o', so, obj], check=True)
    assert '(NEEDED)' not in subprocess.check_output(['readelf', '-d', so], text=True)
    lib = C.CDLL(str(so))
    args = [C.c_void_p, C.c_size_t, C.c_void_p, C.c_void_p, C.c_size_t,
            C.c_void_p, C.c_size_t, C.c_void_p, C.c_void_p]
    for fn in (lib.kru_aead169_seal, lib.kru_aead169_open):
        fn.argtypes = args
        fn.restype = C.c_int
    return lib.kru_aead169_seal, lib.kru_aead169_open


def expect_seal(seal, key, nonce, aad, plaintext, ciphertext, expected_tag):
    n = len(plaintext)
    out = exact_buffer(b'\xa5' * (n + 5))
    tag = exact_buffer(b'\x5a' * 16)
    assert seal(out, len(out), tag, plaintext or None, n, aad or None,
                len(aad), key, nonce) == 0
    assert out.raw == ciphertext + b'\xa5' * 5, ('ciphertext/tail', n, len(aad))
    assert tag.raw == expected_tag, ('tag', n, len(aad), tag.raw.hex(), expected_tag.hex())


def expect_open(open_, key, nonce, aad, ciphertext, tag, plaintext):
    n = len(ciphertext)
    out = exact_buffer(b'\xc3' * (n + 7))
    assert open_(out, len(out), tag, ciphertext or None, n, aad or None,
                 len(aad), key, nonce) == 0
    assert out.raw == plaintext + b'\xc3' * 7, ('plaintext/tail', n, len(aad))


def vectors(seal, open_):
    for key, nonce, aad, plaintext, ciphertext, tag in (
        (RFC_KEY, RFC_NONCE, RFC_AAD, RFC_PLAINTEXT, RFC_CIPHERTEXT, RFC_TAG),
        (APPENDIX_KEY, APPENDIX_NONCE, APPENDIX_AAD, APPENDIX_PLAINTEXT,
         APPENDIX_CIPHERTEXT, APPENDIX_TAG),
    ):
        expect_seal(seal, key, nonce, aad, plaintext, ciphertext, tag)
        expect_open(open_, key, nonce, aad, ciphertext, tag, plaintext)


def flipped(data, bit):
    out = bytearray(data)
    out[bit // 8] ^= 1 << (bit % 8)
    return bytes(out)


def tamper(open_):
    n = len(RFC_CIPHERTEXT)
    sentinel = b'\x9b' * (n + 9)
    out = exact_buffer(sentinel)
    cases = [(RFC_CIPHERTEXT, flipped(RFC_TAG, bit), RFC_AAD, RFC_KEY, RFC_NONCE)
             for bit in range(128)]
    cases.extend([
        (flipped(RFC_CIPHERTEXT, 1), RFC_TAG, RFC_AAD, RFC_KEY, RFC_NONCE),
        (RFC_CIPHERTEXT, RFC_TAG, flipped(RFC_AAD, 93), RFC_KEY, RFC_NONCE),
        (RFC_CIPHERTEXT, RFC_TAG, RFC_AAD, flipped(RFC_KEY, 255), RFC_NONCE),
        (RFC_CIPHERTEXT, RFC_TAG, RFC_AAD, RFC_KEY, flipped(RFC_NONCE, 95)),
    ])
    for i, (ct, tag, aad, key, nonce) in enumerate(cases):
        assert open_(out, len(out), tag, ct, n, aad, len(aad), key, nonce) == AUTH, i
        assert out.raw == sentinel, ('unauthenticated plaintext escaped', i)
    return len(cases)


def contracts(seal, open_):
    n = len(RFC_PLAINTEXT)
    # Unaligned in-place text with a detached tag immediately after the text.
    buf = exact_buffer(b'\x13' * 3 + RFC_PLAINTEXT + b'\x49' * 19)
    text, tag = C.byref(buf, 3), C.byref(buf, 3 + n)
    assert seal(text, n, tag, text, n, RFC_AAD, len(RFC_AAD), RFC_KEY, RFC_NONCE) == 0
    encrypted = b'\x13' * 3 + RFC_CIPHERTEXT + RFC_TAG + b'\x49' * 3
    assert buf.raw == encrypted
    assert open_(text, n, flipped(RFC_TAG, 127), text, n, RFC_AAD, len(RFC_AAD),
                 RFC_KEY, RFC_NONCE) == AUTH
    assert buf.raw == encrypted
    assert open_(text, n, tag, text, n, RFC_AAD, len(RFC_AAD), RFC_KEY, RFC_NONCE) == 0
    assert buf.raw == b'\x13' * 3 + RFC_PLAINTEXT + RFC_TAG + b'\x49' * 3

    # A zero-capacity, zero-length text span may be null.
    empty_tag = exact_buffer(b'\xa5' * 16)
    assert seal(None, 0, empty_tag, None, 0, None, 0, RFC_KEY, RFC_NONCE) == 0
    assert open_(None, 0, empty_tag, None, 0, None, 0, RFC_KEY, RFC_NONCE) == 0
    assert open_(None, 0, flipped(empty_tag.raw, 127), None, 0, None, 0,
                 RFC_KEY, RFC_NONCE) == AUTH

    out = exact_buffer(b'\x82' * (n + 16))
    tag = exact_buffer(b'\x24' * 16)
    text = exact_buffer(RFC_PLAINTEXT + b'\xa4' * 16)
    snapshots = [b.raw for b in (out, tag, text)]
    base = (out, n, tag, text, n, RFC_AAD, len(RFC_AAD), RFC_KEY, RFC_NONCE)
    failures = [
        (CAPACITY, {1: n - 1}),
        (INVALID, {0: None}), (INVALID, {2: None}), (INVALID, {3: None}),
        (INVALID, {5: None}), (INVALID, {7: None}), (INVALID, {8: None}),
        (ALIAS, {0: C.byref(text, 1)}), (ALIAS, {3: C.byref(out, 1)}),
        (ALIAS, {2: C.byref(out, n), 1: n + 16}),
        (ALIAS, {5: C.byref(out, n), 1: n + 16}),
        (ALIAS, {7: out}), (ALIAS, {8: out}),
        (INVALID, {1: TEXT_MAX + 1, 4: TEXT_MAX + 1}),
        (CAPACITY, {0: None, 1: 0, 4: TEXT_MAX}),
        (INVALID, {0: UINTPTR_MAX - 7}), (INVALID, {1: UINTPTR_MAX}),
        (INVALID, {2: UINTPTR_MAX - 7}), (INVALID, {3: UINTPTR_MAX - 7}),
        (INVALID, {5: UINTPTR_MAX - 7}), (INVALID, {6: UINTPTR_MAX}),
        (INVALID, {7: UINTPTR_MAX - 7}), (INVALID, {8: UINTPTR_MAX - 7}),
    ]
    count = 0
    for fn in (seal, open_):
        for expected, changes in failures:
            args = list(base)
            for index, value in changes.items():
                args[index] = value
            got = fn(*args)
            assert got == expected, (fn.__name__, changes, expected, got)
            assert [b.raw for b in (out, tag, text)] == snapshots, (fn.__name__, changes)
            count += 1
    for src in (text, RFC_AAD + b'\x00' * 4, RFC_KEY, RFC_NONCE + b'\x00' * 4):
        args = list(base)
        args[2] = src
        if src is not text:
            # Point the corresponding declared input at the same buffer as tag.
            args[5 if src.startswith(RFC_AAD) else 7 if src == RFC_KEY else 8] = src
        assert seal(*args) == ALIAS
        assert [b.raw for b in (out, tag, text)] == snapshots
        count += 1
    # Read-only inputs may share storage, including key/nonce and AAD/plaintext.
    shared = exact_buffer(bytes(range(32)))
    ct = exact_buffer(b'\0' * 32)
    assert seal(ct, 32, tag, shared, 32, shared, 19, shared, shared) == 0
    assert open_(out, len(out), tag, ct, 32, shared, 19, shared, shared) == 0
    assert out.raw[:32] == shared.raw and out.raw[32:] == snapshots[0][32:]
    return count


def differential(seal, open_):
    try:
        import cryptography
        from cryptography.hazmat.primitives.ciphers.aead import ChaCha20Poly1305
    except ImportError:
        return {'cases': 0, 'oracle': 'cryptography unavailable'}
    rng = random.Random(0x1698439)
    sizes = (0, 1, 2, 15, 16, 17, 31, 32, 33, 63, 64, 65, 127, 128, 129, 4097)
    lengths = [(p, a) for p in sizes for a in sizes]
    lengths += [(rng.randrange(8193), rng.randrange(257)) for _ in range(256)]
    lengths += [(1 << 20, 255), (255, 1 << 20), (0, 0)]
    for p, a in lengths:
        key, nonce = rng.randbytes(32), rng.randbytes(12)
        plaintext, aad = rng.randbytes(p), rng.randbytes(a)
        packet = ChaCha20Poly1305(key).encrypt(nonce, plaintext, aad)
        expect_seal(seal, key, nonce, aad, plaintext, packet[:-16], packet[-16:])
        expect_open(open_, key, nonce, aad, packet[:-16], packet[-16:], plaintext)
    return {'cases': len(lengths), 'oracle': f'cryptography {cryptography.__version__}'}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--object', type=Path, default=DEFAULT_OBJECT)
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    obj = args.object.resolve()
    with tempfile.TemporaryDirectory() as tmp:
        seal, open_ = load_api(obj, Path(tmp))
        vectors(seal, open_)
        tamper_count = tamper(open_)
        rejected_contracts = contracts(seal, open_)
        diff = differential(seal, open_)
    evidence = {
        'object_bytes': obj.stat().st_size,
        'object_sha256': hashlib.sha256(obj.read_bytes()).hexdigest(),
        'rfc8439_vectors': ['2.8.2', 'A.5'],
        'tamper_cases': tamper_count,
        'validation_and_atomicity_rejections': rejected_contracts,
        'differential': diff,
        'undefined_symbols': 0,
        'shared_test_harness_dependencies': 0,
    }
    result = json.dumps(evidence, indent=2) + '\n'
    if args.output:
        args.output.write_text(result)
    print(result, end='')


if __name__ == '__main__':
    main()
