#!/usr/bin/env python3
"""Exercise the X25519 native object with RFC 7748 and independent oracles."""

import argparse
import ctypes as C
import hashlib
import json
import mmap
from pathlib import Path
import random
import subprocess as S
import tempfile

import cryptography
from cryptography.hazmat.primitives.asymmetric.x25519 import X25519PrivateKey, X25519PublicKey
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OBJECT = ROOT / 'build/r169/libkru_cryptox169.o'
P, N = C.c_void_p, C.c_size_t
INVALID, ALIAS, CAPACITY, LOW_ORDER = -1, -2, -3, -7
U64 = (1 << 64) - 1
PRIME = (1 << 255) - 19
ZERO = bytes(32)
BASE = b'\x09' + bytes(31)
GUARD = 0xA5


def buffer(data):
    return C.create_string_buffer(data, len(data))


def load_api(obj, temp):
    assert obj.is_file(), f'missing native X25519 object: {obj}'
    assert obj.stat().st_size <= 49152
    assert S.check_output(['nm', '-u', obj]) == b''
    names = S.check_output(['nm', '-g', '--defined-only', obj], text=True)
    assert {line.split()[-1] for line in names.splitlines()} == {
        'kru_cryptox169_x25519', 'kru_cryptox169_x25519_public',
    }, 'native X25519 exports missing or unexpected'
    so = temp / 'x25519.so'
    S.run(['ld', '-shared', '-z', 'noexecstack', '-o', so, obj], check=True)
    assert '(NEEDED)' not in S.check_output(['readelf', '-d', so], text=True)
    lib = C.CDLL(str(so))
    exchange, public = lib.kru_cryptox169_x25519, lib.kru_cryptox169_x25519_public
    exchange.argtypes, exchange.restype = [P, N, P, P], C.c_int
    public.argtypes, public.restype = [P, N, P], C.c_int
    return exchange, public


def expect(fn, args, wanted):
    initial = bytes([GUARD]) * 43
    out = buffer(initial)
    status = fn(out, len(out), *args)
    if wanted == ZERO:
        assert status == LOW_ORDER and out.raw == initial
    else:
        assert status == 0, (status, args)
        assert out.raw[:32] == wanted, (args, out.raw[:32].hex(), wanted.hex())
        assert out.raw[32:] == initial[32:]
        assert int.from_bytes(out.raw[:32], 'little') < PRIME
    return out.raw[:32]


def vectors(exchange, public):
    # RFC 7748, section 5.2, the two scalar and coordinate test vectors.
    for scalar, peer, wanted in (
        ('a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4',
         'e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c',
         'c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552'),
        ('4b66e9d4d1b4673c5ad22691957d6af5c11b6421e0ea01d42ca4169e7918ba0d',
         'e5210f12786811d3f4b7959d0538ae2c31dbe7106fc03c3efc4cd549c715a493',
         '95cbde9476e8907d7aade45cb4b873f88b595a68799fa152e6f8f7647aac7957'),
    ):
        expect(exchange, (bytes.fromhex(scalar), bytes.fromhex(peer)), bytes.fromhex(wanted))

    # RFC 7748, section 6.1, both sides of the example key agreement.
    alice = bytes.fromhex('77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a')
    bob = bytes.fromhex('5dab087e624a8a4b79e17f8b83800ee66f3bb1292618b6fd1c2f8b27ff88e0eb')
    ap = bytes.fromhex('8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a')
    bp = bytes.fromhex('de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f')
    shared = bytes.fromhex('4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742')
    expect(public, (alice,), ap)
    expect(public, (bob,), bp)
    expect(exchange, (alice, bp), shared)
    expect(exchange, (bob, ap), shared)

    out = buffer(ZERO)
    scalar, peer = BASE, BASE
    iterations = {
        1: bytes.fromhex('422c8e7a6227d7bca1350b3e2bb7279f7897b87bb6854b783c60e80311ae3079'),
        1000: bytes.fromhex('684cf59ba83309552800ef566f2f4d3c1c3887c49360e3875f2eb94d99532c51'),
    }
    for i in range(1, 1001):
        assert exchange(out, len(out), scalar, peer) == 0
        scalar, peer = out.raw, scalar
        if i in iterations:
            assert scalar == iterations[i], (i, scalar.hex())
    return {'direct_and_agreement_vectors': 6, 'iterated_calls': 1000, 'checked_iterations': [1, 1000]}


def integer_x25519(scalar, peer):
    """RFC ladder using ordinary Python integers and modular exponentiation."""
    p = PRIME
    k = (int.from_bytes(scalar, 'little') & ((1 << 254) - 8)) | (1 << 254)
    u = (int.from_bytes(peer, 'little') & ((1 << 255) - 1)) % p
    x2, z2, x3, z3, swap = 1, 0, u, 1, 0
    for i in range(254, -1, -1):
        bit = (k >> i) & 1
        if bit != swap:
            x2, x3 = x3, x2
            z2, z3 = z3, z2
        swap = bit
        a, b, c, d = (x2 + z2) % p, (x2 - z2) % p, (x3 + z3) % p, (x3 - z3) % p
        aa, bb = a * a % p, b * b % p
        e, da, cb = (aa - bb) % p, d * a % p, c * b % p
        x3, z3 = (da + cb)**2 % p, u * (da - cb)**2 % p
        x2, z2 = aa * bb % p, e * (aa + 121665 * e) % p
    if swap:
        x2, z2 = x3, z3
    return (x2 * pow(z2, p - 2, p) % p).to_bytes(32, 'little')


def differential(exchange, public):
    rng = random.Random(0x1697748)
    for i in range(320):
        scalar, other = rng.randbytes(32), rng.randbytes(32)
        a, b = X25519PrivateKey.from_private_bytes(scalar), X25519PrivateKey.from_private_bytes(other)
        a_pub = a.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw)
        b_pub = b.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw)
        wanted = a.exchange(b.public_key())
        assert b.exchange(a.public_key()) == wanted
        expect(public, (scalar,), a_pub)
        expect(exchange, (scalar, b_pub), wanted)
        expect(exchange, (other, a_pub), wanted)
        if i < 128:
            raw = rng.randbytes(32)
            expect(exchange, (scalar, raw), a.exchange(X25519PublicKey.from_public_bytes(raw)))
        if i < 64:
            assert integer_x25519(scalar, b_pub) == wanted
    return {'cryptography_version': cryptography.__version__, 'paired_keys': 320,
            'raw_peer_coordinates': 128, 'integer_cross_checks': 64}


def edge_cases(exchange, public):
    scalar = bytes(range(32))
    p = PRIME
    extra_order = [bytes.fromhex(x) for x in (
        'e0eb7a7c3b41b8ae1656e3faf19fc46ada098deb9c32b1fd866205165f49b800',
        '5f9c95bca3508c24b1d0b1559c83ef5b04445cc4581c8e86d8224eddd09f1157',
    )]
    for peer in [x.to_bytes(32, 'little') for x in (0, 1, p - 1, p, p + 1)] + extra_order:
        for high in (0, 0x80):
            masked = peer[:-1] + bytes([peer[-1] | high])
            assert integer_x25519(scalar, masked) == ZERO
            expect(exchange, (scalar, masked), ZERO)
    for n in range(19):
        canonical = n.to_bytes(32, 'little')
        wanted = integer_x25519(scalar, canonical)
        for coordinate in (p + n, (1 << 255) | (p + n)):
            expect(exchange, (scalar, coordinate.to_bytes(32, 'little')), wanted)

    for key in (ZERO, bytes([255]) * 32, b'\x80' * 32, b'\x01' * 32, scalar):
        toggled = bytes([key[0] ^ 7]) + key[1:-1] + bytes([key[-1] ^ 0xc0])
        wanted = integer_x25519(key, BASE)
        expect(public, (key,), wanted)
        expect(public, (toggled,), wanted)
        expect(exchange, (key, BASE[:-1] + b'\x80'), wanted)
    altered = b'\x0a' + bytes(31)
    assert integer_x25519(scalar, BASE) != integer_x25519(scalar, altered)
    expect(exchange, (scalar, altered), integer_x25519(scalar, altered))
    return {'low_order_encodings': 14, 'noncanonical_encodings': 38,
            'scalar_mask_checks': 15, 'changed_peer_check': 1}


def validate_spans(exchange, public):
    scalar, peer = buffer(bytes(range(32))), buffer(BASE)
    out = buffer(bytes([GUARD]) * 96)
    address = C.addressof(out)
    original = out.raw, scalar.raw, peer.raw
    cases = (
        (exchange, (out, 31, scalar, peer), CAPACITY),
        (exchange, (None, 32, scalar, peer), INVALID),
        (exchange, (out, 32, None, peer), INVALID),
        (exchange, (out, 32, scalar, None), INVALID),
        (exchange, (U64 - 15, 32, scalar, peer), INVALID),
        (exchange, (out, 32, U64 - 15, peer), INVALID),
        (exchange, (out, 32, scalar, U64 - 15), INVALID),
        (exchange, (out, U64, scalar, peer), INVALID),
        (exchange, (out, 32, out, peer), ALIAS),
        (exchange, (out, 32, scalar, address + 31), ALIAS),
        (exchange, (out, 64, address + 32, peer), ALIAS),
        (exchange, (out, 64, scalar, address + 32), ALIAS),
        (public, (out, 31, scalar), CAPACITY),
        (public, (out, 32, None), INVALID),
        (public, (out, 64, address + 32), ALIAS),
    )
    for fn, args, want in cases:
        assert fn(*args) == want
        assert (out.raw, scalar.raw, peer.raw) == original
    expect(exchange, (scalar, scalar), integer_x25519(scalar.raw, scalar.raw))
    assert scalar.raw == original[1]

    both = buffer(bytes(range(63)))
    start = C.addressof(both)
    expect(exchange, (start, start + 31), integer_x25519(both.raw[:32], both.raw[31:]))
    assert both.raw == bytes(range(63))

    # Accept unaligned octet spans and exact adjacency to the output capacity.
    in_place = buffer(b'\x5a' + bytes([GUARD]) * 41 + scalar.raw + peer.raw)
    address = C.addressof(in_place)
    want = integer_x25519(scalar.raw, peer.raw)
    assert exchange(address + 1, 41, address + 42, address + 74) == 0
    assert in_place.raw == b'\x5a' + want + bytes([GUARD]) * 9 + scalar.raw + peer.raw
    return {'atomic_validation_failures': len(cases), 'input_overlap_calls': 2, 'adjacent_unaligned_calls': 1}


def guarded_calls(exchange, public):
    page = mmap.PAGESIZE
    libc = C.CDLL(None)
    libc.mprotect.argtypes = [P, N, C.c_int]
    libc.mprotect.restype = C.c_int
    scalar, peer = bytes(range(32)), BASE
    wanted = integer_x25519(scalar, peer)
    count = 0
    for end in (False, True):
        maps = [mmap.mmap(-1, 3 * page, prot=mmap.PROT_READ | mmap.PROT_WRITE) for _ in range(3)]
        try:
            starts = [C.addressof(C.c_char.from_buffer(memory)) for memory in maps]
            for start in starts:
                assert libc.mprotect(start, page, 0) == 0
                assert libc.mprotect(start + 2 * page, page, 0) == 0
            out, key, u = (start + page + (page - 32 if end else 0) for start in starts)
            C.memmove(key, scalar, 32)
            C.memmove(u, peer, 32)
            for start in starts[1:]:
                assert libc.mprotect(start + page, page, mmap.PROT_READ) == 0
            assert exchange(out, 32, key, u) == 0 and C.string_at(out, 32) == wanted
            assert public(out, 32, key) == 0 and C.string_at(out, 32) == wanted
            assert C.string_at(key, 32) == scalar and C.string_at(u, 32) == peer
            count += 2
        finally:
            for memory in maps:
                memory.close()
    return count


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--object', type=Path, default=DEFAULT_OBJECT)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as td:
        exchange, public = load_api(args.object, Path(td))
        result = dict(rfc7748=vectors(exchange, public), differential=differential(exchange, public),
                      edges=edge_cases(exchange, public), spans=validate_spans(exchange, public),
                      guarded_calls=guarded_calls(exchange, public), object_bytes=args.object.stat().st_size,
                      sha256=hashlib.sha256(args.object.read_bytes()).hexdigest())
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    main()
