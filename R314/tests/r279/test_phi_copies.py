#!/usr/bin/env python3
"""Independent offline oracle for R279's native parallel PHI-copy scheduler.

The production program is Linux x86-64 assembly; Python is only a test.
"""
from __future__ import annotations
import random
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BIN = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else ROOT / '.kru-current' / 'kru-phi-copies'
IN_MAGIC = b'KPHI279!'
OUT_MAGIC = b'KPMV279!'
SCRATCH = {1: 0xFFFFFFFE, 2: 0xFFFFFFFD}
checks = 0

def packet(moves, version=1, magic=IN_MAGIC, count=None):
    if count is None:
        count = len(moves)
    return magic + struct.pack('<II', version, count) + b''.join(struct.pack('<III', *m) for m in moves)

def run(data: bytes):
    return subprocess.run([str(BIN)], input=data, capture_output=True, timeout=8)

def check(cond, why):
    global checks
    checks += 1
    if not cond:
        raise AssertionError(why)

def oracle(moves, label):
    """Check simultaneous copy semantics against an independent initial state."""
    p = packet(moves)
    result = run(p)
    check(result.returncode == 0, (label, 'scheduler failed', result.returncode))
    check(result.stderr == b'', (label, 'unexpected diagnostic'))
    check(len(result.stdout) >= 16, (label, 'missing header'))
    hdr = result.stdout[:16]
    check(hdr[:8] == OUT_MAGIC and struct.unpack_from('<I', hdr, 8)[0] == 1,
          (label, 'bad version/magic'))
    count = struct.unpack_from('<I', hdr, 12)[0]
    check(len(result.stdout) == 16 + 12 * count and count <= 2 * len(moves),
          (label, 'bad output length', count))
    out = [struct.unpack_from('<III', result.stdout, 16 + 12*i) for i in range(count)]
    all_places = {x for dst, src, _ in moves for x in (dst, src)}
    initial = {x: ((x * 0x9e3779b1) ^ 0x4d0cba3b) & 0xFFFFFFFF for x in all_places}
    initial.update({SCRATCH[1]: 0xDEADBEEF, SCRATCH[2]: 0xCAFEBABE})
    state = dict(initial)
    input_dests = {dst for dst, _, _ in moves}
    for dst, src, bank in out:
        check(bank in (1, 2), (label, 'bad output bank'))
        check(dst in input_dests or dst == SCRATCH[bank], (label, 'corrupted destination'))
        check(src in all_places or src == SCRATCH[bank], (label, 'unknown source'))
        check(dst not in SCRATCH.values() or dst == SCRATCH[bank], (label, 'wrong scratch bank'))
        check(src not in SCRATCH.values() or src == SCRATCH[bank], (label, 'wrong source scratch bank'))
        state[dst] = state[src]
    for dst, src, _ in moves:
        check(state[dst] == initial[src], (label, 'incorrect parallel transfer', dst, src, moves, out))
    check(run(p).stdout == result.stdout, (label, 'non-deterministic schedule'))
    return out

def negative(data, name):
    p = run(data)
    check(p.returncode == 64, (name, 'unexpected status', p.returncode))
    check(p.stdout == b'', (name, 'invalid input produced output'))


def main():
    rng = random.Random(279)
    fixtures = [
        ([], 'empty'),
        ([(5, 5, 1)], 'self copy'),
        ([(1,2,1),(2,1,1)], 'swap'),
        ([(1,2,1),(2,3,1),(3,1,1)], 'three-cycle'),
        ([(1,2,1),(2,1,1),(3,2,1)], 'duplicate source with cycle'),
        ([(1,2,1),(2,1,1),(3,4,1),(4,3,1)], 'disjoint cycles'),
        ([(1,2,1),(3,4,2),(4,3,2),(2,1,1)], 'mixed class cycles'),
        ([(70000,99999,1),(99999,70000,1)], 'IDs above u16'),
        ([(0,0xFFFFFFFC,1),(0xFFFFFFFC,0,1)], 'large nonreserved IDs'),
    ]
    for moves, label in fixtures:
        oracle(moves, label)
    for t in range(400):
        count = rng.randrange(1, 90)
        destinations = rng.sample(range(1, 1000), count)
        bankmap = {d: rng.choice([1, 2]) for d in destinations}
        # No external location can overlap a destination. Keep external banks disjoint.
        moves = []
        for d in destinations:
            peers = [x for x in destinations if bankmap[x] == bankmap[d]]
            src = rng.choice(peers) if rng.randrange(5) else (10000 + t * 500 + d)
            moves.append((d, src, bankmap[d]))
        rng.shuffle(moves)
        oracle(moves, f'random-{t}')
    # High-pressure graph: 4096-element cycle and a wide chain.
    bigcycle = [(100000+i, 100000+(i+1)%4096, 1) for i in range(4096)]
    oracle(bigcycle, '4096-element cycle')
    chain = [(100000+i, 100001+i, 2) for i in range(4096)]
    oracle(chain, '4096-element chain')
    many_swaps = []
    for i in range(0, 4096, 2):
        b = 1 if (i // 2) % 2 == 0 else 2
        many_swaps.extend(((300000+i,300001+i,b),(300001+i,300000+i,b)))
    oracle(many_swaps, '2048 disjoint mixed-bank swaps')
    # Exhaustive invalid-header and semantic cases: fail without output.
    valid = packet([(11,22,1)])
    negative(b'', 'empty')
    negative(valid[:15], 'truncated header')
    negative(valid[:-1], 'truncated record')
    negative(valid+b'\0', 'trailing garbage')
    negative(packet([], magic=b'KPHI278!'), 'wrong magic')
    negative(packet([], version=2), 'wrong version')
    negative(packet([(1,2,1)], count=2), 'count mismatch')
    negative(packet([(1,2,3)]), 'invalid bank')
    negative(packet([(1,2,0)]), 'zero bank')
    negative(packet([(0xFFFFFFFE, 2,1)]), 'reserved dest')
    negative(packet([(1,0xFFFFFFFD,2)]), 'reserved src')
    negative(packet([(1,2,1),(1,3,1)]), 'duplicate dest')
    negative(packet([(1,2,1),(2,3,2)]), 'cross-bank source')
    negative(packet([(1,2,1),(2,1,2)]), 'cross-bank cycle')
    negative(packet([(1,42,1),(2,42,2)]), 'cross-bank external source')
    negative(packet([], count=4097), 'count >4096')
    negative(packet([(1,2,1)]) + b'\x00'*50000, 'oversized input')
    print(f'R279 native PHI parallel copies: {checks} independently checked assertions passed')

if __name__ == '__main__':
    main()
