#!/usr/bin/env python3
"""Native R161 SSA boundary checks; Python is a development oracle only."""
from pathlib import Path
import argparse
import hashlib
import json
import struct
import subprocess

ROOT = Path(__file__).resolve().parents[2]
U32 = struct.Struct('<I')


def rec(op, dst=0, a=0, b=0, imm=0):
    return struct.pack('<BBBBI', op, dst, a, b, imm & 0xffffffff)


def hir161(bodies, argcs=None, maps=None, returns=None, highs=None):
    f = len(bodies)
    argcs = argcs or [0] * f
    returns = returns or [1] * f
    highs = highs or [0] * f
    maps = maps or [bytes([1] * 6 + [0] * 250)] * f
    n = sum(len(b) for b in bodies)
    out = bytearray(b'KRHIR161' + struct.pack('<II', f, n))
    first = 0
    for body, argc in zip(bodies, argcs):
        out += struct.pack('<HHI', first, len(body), argc)
        first += len(body)
    first = 0
    for body in bodies:
        for ins in body:
            if ins[0] in (7, 8):
                ins = ins[:4] + U32.pack(U32.unpack_from(ins, 4)[0] + first)
            out += ins
        first += len(body)
    out += b'KRHTYP62' + struct.pack('<II', f, n)
    out += bytes(returns) + b''.join(maps) + bytes(highs)
    return bytes(out)


def composed():
    # 560 real HIR records, eighty functions, a call to the last declaration.
    bodies = [[rec(1, r, imm=i + r) for r in range(6)] + [rec(6, 5)]
              for i in range(80)]
    bodies[0] = [rec(1, r, imm=r) for r in range(5)] + [rec(5, 5, 79), rec(6, 5)]
    return hir161(bodies)


def invoke(stage, payload):
    return subprocess.run([str(stage)], input=payload, capture_output=True, timeout=30)


def require_ok(stage, payload, name):
    p = invoke(stage, payload)
    assert p.returncode == 0, (name, p.returncode, p.stderr.decode(errors='replace'))
    assert not p.stderr, (name, p.stderr)
    return p.stdout


def require_bad(stage, payload, name):
    p = invoke(stage, payload)
    assert p.returncode == 1 and not p.stdout, (name, p.returncode, len(p.stdout), p.stderr)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--stage', type=Path, default=ROOT / 'build/r161-ssa/ssa37.elf')
    ap.add_argument('--baseline', action='store_true')
    args = ap.parse_args()
    raw = composed()
    if args.baseline:
        require_bad(args.stage, raw, 'R160 rejects large typed HIR')
        print('PASS baseline: R160 rejects 560 records / 80 functions')
        return
    receipt = require_ok(args.stage, raw, 'composed HIR produces replay receipt')
    assert receipt[:8] == b'KRFN0161'
    fields = struct.unpack_from('<6I', receipt, 8)
    assert fields == (1, 80, 560, len(raw), len(raw) + 32 + 80 * 32, 0), fields
    assert receipt[32 + 80 * 32:] == raw
    # Last body's hash must equal the unchanged native legacy canonical SSA.
    last = raw[16 + 80 * 8 + 79 * 7 * 8:16 + 80 * 8 + 80 * 7 * 8]
    local = (b'KRHIR062' + struct.pack('<IIHHI', 1, 7, 0, 7, 0) + last
             + b'KRHTYP62' + struct.pack('<II', 1, 7)
             + bytes([1]) + bytes([1] * 6 + [0] * 250) + bytes([0]))
    canonical = require_ok(args.stage, local, 'legacy local canonical SSA')
    assert receipt[32 + 79 * 32:32 + 80 * 32] == hashlib.sha256(canonical).digest()
    machine = require_ok(args.stage, receipt, 'receipt independently replays and lowers')
    assert machine[:8] == b'KRMAC161'
    f, n = struct.unpack_from('<II', machine, 8)
    assert (f, n) == (80, 560), (f, n)
    assert machine[16 + 80 * 8 + 5 * 8 + 2] == 79, 'late global callee must survive'
    assert machine[16 + 80 * 8 + 560 * 8:][:8] == b'KRMTYP62'
    damaged = bytearray(receipt)
    damaged[32 + 79 * 32 + 31] ^= 1
    require_bad(args.stage, damaged, 'last digest mismatch is output atomic')
    damaged = bytearray(raw)
    U32.pack_into(damaged, 8, 257)
    require_bad(args.stage, damaged, 'function count cannot exceed u8 call namespace')
    damaged = bytearray(raw)
    # Last body jumps into function zero: it must fail before local rebasing.
    off = 16 + 80 * 8 + 79 * 7 * 8
    damaged[off:off + 8] = rec(7, imm=0)
    require_bad(args.stage, damaged, 'cross function branch')
    damaged = bytearray(raw)
    # A mismatched last-body return declaration must fail even after 79 bodies.
    side = 16 + 80 * 8 + 560 * 8
    damaged[side + 16 + 79] = 3
    require_bad(args.stage, damaged, 'last body return type is checked')
    for cut in (0, 7, 15, 31, len(receipt) - 1):
        require_bad(args.stage, receipt[:cut], f'truncated receipt at {cut}')
    require_bad(args.stage, receipt + b'\x00', 'receipt trailing bytes')
    print('PASS SSA: 560 records / 80 functions, independent SHA256, replay, global calls, atomic rejection')


if __name__ == '__main__':
    main()
