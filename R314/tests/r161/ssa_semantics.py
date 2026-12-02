#!/usr/bin/env python3
"""Control flow, signatures and reset tests for the native local SSA boundary."""
from pathlib import Path
import argparse
import hashlib
import json
import struct
import subprocess
import sys

from ssa_capacity import ROOT, hir161, rec, require_bad, require_ok, invoke


def loop_body():
    # sum(0..n-1), with two loop PHIs and an unreachable constant.
    return [rec(1, 1), rec(11, 2, 1), rec(11, 3, 1), rec(1, 4, imm=1),
            rec(12, 5, 3, 0), rec(8, a=5, imm=10), rec(15, 2, 2, 3),
            rec(15, 3, 3, 4), rec(7, imm=4), rec(1, 1, imm=99), rec(6, 2)]


def run_machine(raw, args=()):
    assert raw[:8] == b'KRMAC161'
    f, n = struct.unpack_from('<II', raw, 8)
    dirs = [struct.unpack_from('<HHI', raw, 16 + i * 8) for i in range(f)]
    records = [struct.unpack_from('<BBBBI', raw, 16 + f * 8 + i * 8) for i in range(n)]
    steps = 0

    def call(fn, actuals):
        nonlocal steps
        first, count, argc = dirs[fn]
        assert len(actuals) == argc, (fn, actuals, argc)
        regs = list(actuals) + [None] * (254 - len(actuals))
        pc = first
        while True:
            steps += 1
            assert steps < 100000, 'control flow did not converge'
            assert first <= pc < first + count, ('cross function Machine branch', fn, pc)
            op, dst, a, b, imm = records[pc]
            pc += 1
            if op == 1:
                regs[dst] = imm if imm < 2**31 else imm - 2**32
            elif op == 25:
                regs[dst] = imm << 32
            elif op == 11:
                assert regs[a] is not None
                regs[dst] = regs[a]
            elif op == 15:
                regs[dst] = (regs[a] + regs[b]) & 0xffffffff
            elif op == 12:
                x, y = regs[a] & 0xffffffff, regs[b] & 0xffffffff
                x = x if x < 2**31 else x - 2**32
                y = y if y < 2**31 else y - 2**32
                regs[dst] = int(x < y)
            elif op == 7:
                pc = imm
            elif op == 8:
                if regs[a] == 0:
                    pc = imm
            elif op in (5, 39):
                result = call(a, regs[b:b + imm])
                if op == 39:
                    regs[dst], regs[dst + 1] = result
                else:
                    regs[dst] = result
            elif op == 6:
                assert regs[dst] is not None
                return regs[dst]
            elif op == 38:
                return regs[dst], regs[a]
            else:
                raise AssertionError(('unimplemented development oracle opcode', op))
    return call(0, args)


def pipeline(stage, raw, onepass=None):
    receipt = require_ok(stage, raw, 'HIR -> receipt')
    machine = require_ok(stage, receipt, 'receipt -> Machine')
    if onepass:
        direct = require_ok(onepass, raw, 'onepass HIR -> Machine')
        assert direct == machine, 'fused and independent replay Machine differ'
    return receipt, machine


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--stage', type=Path, default=ROOT / 'build/r161-ssa/ssa37.elf')
    ap.add_argument('--onepass', type=Path)
    args = ap.parse_args()
    stage = args.stage
    maps = [bytes([1] * 6 + [0] * 250)] * 80
    bodies = [loop_body() if i % 2 == 0 else [rec(1, 0, imm=i), rec(6, 0)]
              for i in range(80)]
    raw = hir161(bodies, [1 if i % 2 == 0 else 0 for i in range(80)], maps)
    receipt, machine = pipeline(stage, raw, args.onepass)
    hashes = [receipt[32 + 32 * i:64 + 32 * i] for i in range(80)]
    assert all(hashes[i] == hashes[0] for i in range(0, 80, 2)), 'per-body PHI/cache state leaked'
    assert run_machine(machine, [5]) == 10
    assert run_machine(machine, [0]) == 0
    # A late function with three parameters must use local ABI value IDs.
    bodies[0] = [rec(1, 0, imm=3), rec(1, 1, imm=8), rec(1, 2, imm=7),
                 rec(5, 3, 79, 0, 3), rec(6, 3)]
    bodies[79] = [rec(15, 3, 0, 1), rec(15, 4, 3, 2), rec(6, 4)]
    argcs = [0] + [1 if i % 2 == 0 else 0 for i in range(1, 79)] + [3]
    raw = hir161(bodies, argcs, maps)
    receipt, machine = pipeline(stage, raw, args.onepass)
    assert run_machine(machine) == 18
    # Change only the late callee formal type; caller must reject atomically.
    bad = bytearray(raw)
    f, n = struct.unpack_from('<II', raw, 8)
    mapoff = 16 + f * 8 + n * 8 + 16 + f
    bad[mapoff + 79 * 256] = 3
    require_bad(stage, bad, 'late global formal type mismatch')
    # Dual-return calls must preserve both global signature tags and results.
    bodies = [[rec(1, 0, imm=i), rec(6, 0)] for i in range(80)]
    bodies[0] = [rec(1, 0, imm=17), rec(1, 1, imm=23), rec(41, 2, 79, 0, 2),
                 rec(42, 3, 2), rec(6, 3)]
    bodies[79] = [rec(40, 0, 1)]
    maps = [bytes([1] + [0] * 255)] * 80
    maps[0] = bytes([2, 3, 2, 3] + [0] * 252)
    maps[79] = bytes([2, 3] + [0] * 254)
    low, high = [1] * 80, [0] * 80
    low[0], low[79], high[79] = 3, 2, 3
    raw = hir161(bodies, [0] * 79 + [2], maps, low, high)
    receipt, machine = pipeline(stage, raw, args.onepass)
    assert run_machine(machine) == 23
    # Last signature high-tag changes affect CALL2/HIGHRESULT validation too.
    bad = bytearray(raw)
    bad[-1] = 2
    require_bad(stage, bad, 'global second-return type mismatch')
    # Undefined reads on a late body's conditional edge must not publish bytes.
    bodies[79] = [rec(8, a=0, imm=3), rec(1, 3, imm=9), rec(7, imm=3), rec(6, 3)]
    low[79], high[79] = 2, 0
    maps[79] = bytes([2, 3, 0, 2] + [0] * 252)
    # Use a scalar caller so only the undefined edge is malformed.
    bodies[0] = [rec(1, 0, imm=17), rec(1, 1, imm=23), rec(5, 2, 79, 0, 2), rec(6, 2)]
    low[0] = 2
    raw = hir161(bodies, [0] * 79 + [2], maps, low, high)
    require_bad(stage, raw, 'late undefined CFG edge')
    print('PASS SSA semantics: alternating PHIs/reset, late three-arg calls, global branch rebasing, dual returns, late semantic faults')


if __name__ == '__main__':
    main()
