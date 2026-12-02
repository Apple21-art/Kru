#!/usr/bin/env python3
"""Independent, bounded Machine-IR semantic/definedness oracle (development only).

Does NOT prove physical register allocation. Compare its virtual-machine result to
an independently emitted ELF to detect semantic errors in lowering, including
observable spill/call/edge-transfer errors. No production dependency.
"""
import argparse
from dataclasses import dataclass
import json
from pathlib import Path
from struct import Struct

HEAD = Struct('<8sII')
DIR = Struct('<HHI')
REC = Struct('<BBBBI')
FORMATS = {b'KRMACH31': (64, 511, None),
           b'KRMACH60': (64, 511, b'KRMTYP60'),
           b'KRMACH62': (64, 511, b'KRMTYP62'),
           b'KRMAC161': (256, 65535, b'KRMTYP62')}
MASK32 = (1 << 32) - 1
MASK64 = (1 << 64) - 1
PAIRS = {39: 38, 41: 40, 43: 42}
CALLS = {5: 6, **PAIRS}
RETS = frozenset(CALLS.values())
UNARY = {11, 52, 53, 54, 55, 56, 57, 58, 59, 61}
UNUSED = {1, 10, 25}


class InvalidMachine(ValueError):
    pass


def need(condition, message):
    if not condition:
        raise InvalidMachine(message)


def sx(value, width):
    mask = (1 << width) - 1
    value &= mask
    return value - (1 << width) if value & (1 << (width - 1)) else value


@dataclass(frozen=True)
class Node:
    op: int
    dst: int
    left: int
    right: int
    imm: int


@dataclass
class Function:
    first: int
    argc: int
    nodes: list
    tags: bytes
    param_types: bytes
    return_types: tuple
    edges: list
    reachable: set
    peak_live: int = 0


class Program:
    def __init__(self, raw):
        need(16 <= len(raw) <= (1 << 20), 'invalid Machine IR length')
        magic, count, record_count = HEAD.unpack_from(raw)
        need(magic in FORMATS, 'unknown Machine IR format')
        max_functions, max_records, typed = FORMATS[magic]
        need(1 <= count <= max_functions and 1 <= record_count <= max_records,
             'invalid function or record count')
        off = HEAD.size
        directory = [DIR.unpack_from(raw, off + i * DIR.size) for i in range(count)]
        off += count * DIR.size
        code_end = off + REC.size * record_count
        need(code_end <= len(raw), 'truncated Machine IR records')
        records = [Node(*REC.unpack_from(raw, off + i * REC.size)) for i in range(record_count)]
        off = code_end
        if typed:
            need(len(raw) >= off + HEAD.size, 'missing type trailer')
            need(HEAD.unpack_from(raw, off) == (typed, count, record_count),
                 'type trailer differs from main header')
            off += HEAD.size
        witness_size = 273 if typed else 0
        witness_end = off + count * witness_size
        pair_types = magic in (b'KRMACH62', b'KRMAC161')
        need(len(raw) == witness_end + count * pair_types,
             'incorrect type witness length')
        position = 0
        self.functions = []
        self.magic = magic.decode('ascii')
        for idx, (first, length, argc) in enumerate(directory):
            need(first == position and 1 <= length <= 511 and first + length <= record_count,
                 f'function {idx}: invalid directory interval')
            need(argc <= (1 if idx == 0 else 16), f'function {idx}: invalid argument count')
            nodes = records[first:first + length]
            need(nodes[-1].op in RETS, f'function {idx}: missing terminal return')
            if typed:
                witness = raw[off + idx * witness_size:off + (idx + 1) * witness_size]
                tags = witness[17:273]
                params = witness[1:1 + argc]
                returns = (witness[0],) + ((raw[witness_end + idx],) if pair_types else ())
                need(all(1 <= t <= 4 for t in params) and 1 <= returns[0] <= 4,
                     f'function {idx}: invalid signature type')
                need(params == tags[:argc], f'function {idx}: parameter type mismatch')
            else:
                tags = bytes([1]) * 256
                params = tags[:argc]
                returns = (1,)
            self.functions.append(Function(first, argc, nodes, tags, params,
                                           returns, [], set()))
            position += length
        need(position == record_count, 'directory does not cover records')
        self._verify()

    def _verify(self):
        for fi, f in enumerate(self.functions):
            length = len(f.nodes)
            use = []
            define = []
            for pc, n in enumerate(f.nodes):
                ctx = f'function {fi}, record {pc}'
                need(1 <= n.op <= 61 and n.op != 13,
                     f'{ctx}: unsupported or unknown opcode {n.op}')
                if n.op in CALLS:
                    need(n.left < len(self.functions), f'{ctx}: invalid callee')
                    callee = self.functions[n.left]
                    need(n.imm == callee.argc and n.right + n.imm <= 255,
                         f'{ctx}: call signature/argument range mismatch')
                    uses = tuple(range(n.right, n.right + n.imm))
                    defines = (n.dst,) if n.op == 5 else (n.dst, n.dst + 1)
                    need(n.op == 5 or n.dst < 253, f'{ctx}: paired destination overflow')
                    if n.op != 5:
                        need(callee.nodes[-1].op == CALLS[n.op],
                             f'{ctx}: paired return mismatch')
                    elif callee.nodes[-1].op != 6:
                        raise InvalidMachine(f'{ctx}: scalar call to paired-return function')
                    # Native R58.8 ABI contract: exactly argc MOV records
                    # precede the CALL and materialize the contiguous argument
                    # staging slots. Their *sources* have real SSA type witnesses;
                    # the fresh staging destinations may intentionally be untyped.
                    if n.imm and self.magic != 'KRMACH31':
                        need(pc >= n.imm, f'{ctx}: missing argument staging')
                        for j in range(n.imm):
                            move = f.nodes[pc-n.imm+j]
                            need(move.op == 11 and move.dst == n.right+j,
                                 f'{ctx}: missing staged MOVE for argument {j}')
                            need(f.tags[move.left] == callee.param_types[j],
                                 f'{ctx}: staged argument {j} has wrong source type')
                elif n.op in RETS:
                    need(n.op == f.nodes[-1].op, f'{ctx}: inconsistent return form')
                    uses = (n.dst,) if n.op == 6 else (n.dst, n.left)
                    defines = ()
                elif n.op in (7, 8):
                    uses = () if n.op == 7 else (n.left,)
                    defines = ()
                elif n.op in UNUSED:
                    uses, defines = (), (n.dst,)
                elif n.op in UNARY:
                    uses, defines = (n.left,), (n.dst,)
                else:
                    uses, defines = (n.left, n.right), (n.dst,)
                need(all(0 <= r <= 254 for r in uses + defines),
                     f'{ctx}: reserved/out-of-range virtual register')
                # SSA lowering may introduce temporary vregs without a public type
                # witness (e.g. register 16 holding a zero neutral element). The
                # native Machine format permits these, so don't invent a type.
                if n.op in (7, 8):
                    target = n.imm - f.first
                    need(0 <= target < length, f'{ctx}: branch outside function')
                    nexts = (target,) if n.op == 7 else (target, pc + 1)
                elif n.op in RETS:
                    nexts = ()
                else:
                    nexts = (pc + 1,)
                need(all(0 <= x < length for x in nexts),
                     f'{ctx}: control flow falls outside function')
                f.edges.append(nexts)
                use.append(sum(1 << r for r in uses))
                define.append(sum(1 << r for r in defines))
            todo = [0]
            while todo:
                pc = todo.pop()
                if pc not in f.reachable:
                    f.reachable.add(pc)
                    todo.extend(f.edges[pc])
            preds = [[] for _ in f.nodes]
            for pc in f.reachable:
                for target in f.edges[pc]:
                    preds[target].append(pc)
            all_regs = (1 << 255) - 1
            have_in = [all_regs] * length
            have_out = [all_regs] * length
            initial = (1 << f.argc) - 1
            # Greatest fixed-point definite-assignment analysis. Entry is anchored
            # to the ABI arguments, including when a loop back-edge reaches it.
            for _ in range(length * 256 + 1):
                changed = False
                for pc in sorted(f.reachable):
                    incoming = initial if pc == 0 else all_regs
                    if pc != 0:
                        need(preds[pc], f'function {fi}: unreachable predecessor')
                        for pred in preds[pc]:
                            incoming &= have_out[pred]
                    outgoing = incoming | define[pc]
                    if have_in[pc] != incoming or have_out[pc] != outgoing:
                        have_in[pc], have_out[pc] = incoming, outgoing
                        changed = True
                if not changed:
                    break
            else:
                raise InvalidMachine(f'function {fi}: definedness analysis did not converge')
            for pc in f.reachable:
                missing = use[pc] & ~have_in[pc]
                need(not missing,
                     f'function {fi}, record {pc}: use without definition v{(missing & -missing).bit_length()-1}')
            # Independent backwards liveness; pressure is a useful stress metric.
            live_in = [0] * length
            live_out = [0] * length
            for _ in range(length * 256 + 1):
                changed = False
                for pc in sorted(f.reachable, reverse=True):
                    after = 0
                    for succ in f.edges[pc]:
                        after |= live_in[succ]
                    before = use[pc] | (after & ~define[pc])
                    if live_in[pc] != before or live_out[pc] != after:
                        live_in[pc], live_out[pc] = before, after
                        changed = True
                if not changed:
                    break
            else:
                raise InvalidMachine(f'function {fi}: liveness did not converge')
            f.peak_live = max(live_in[i].bit_count() for i in f.reachable)

    def evaluate(self, args=(), fuel=250_000, depth=0):
        remaining = [fuel]

        def run(fi, arguments, depth):
            if depth > 64:
                raise InvalidMachine('interpreter recursion limit')
            f = self.functions[fi]
            need(len(arguments) == f.argc, 'interpreter arguments disagree with ABI')
            reg = [None] * 255
            for i, value in enumerate(arguments):
                reg[i] = value
            pc = 0
            while True:
                remaining[0] -= 1
                if remaining[0] < 0:
                    raise InvalidMachine('interpreter instruction budget exhausted')
                n = f.nodes[pc]
                op = n.op
                tag = f.tags[n.dst] if op not in (7, 8) else 1
                width = 32 if tag in (0, 1, 4) or op in (12, 14, 15, 16, 19, 20, 21, 22, 23, 36) else 64
                mask = MASK32 if width == 32 else MASK64
                if op in CALLS:
                    result = run(n.left, reg[n.right:n.right+n.imm], depth+1)
                    if op != 5:
                        raise InvalidMachine('paired calls not modeled by integer oracle')
                    reg[n.dst] = result
                elif op == 6:
                    return reg[n.dst]
                elif op in RETS:
                    raise InvalidMachine('paired returns not modeled by integer oracle')
                elif op == 7:
                    pc = n.imm - f.first
                    continue
                elif op == 8:
                    pc = (n.imm - f.first) if reg[n.left] == 0 else pc + 1
                    continue
                elif op == 1:
                    reg[n.dst] = sx(n.imm, 32) & mask
                elif op == 11:
                    reg[n.dst] = reg[n.left] & mask
                elif op in (2, 15):
                    reg[n.dst] = (reg[n.left] + reg[n.right]) & mask
                elif op in (3, 16):
                    reg[n.dst] = (reg[n.left] - reg[n.right]) & mask
                elif op == 4:
                    reg[n.dst] = (reg[n.left] * reg[n.right]) & mask
                elif op in (9, 14):
                    bitwidth = 32 if op == 14 else 64
                    m = (1 << bitwidth) - 1
                    reg[n.dst] = int((reg[n.left] & m) == (reg[n.right] & m))
                elif op == 12:
                    reg[n.dst] = int(sx(reg[n.left], 32) < sx(reg[n.right], 32))
                elif op == 24:
                    reg[n.dst] = int(sx(reg[n.left], 64) < sx(reg[n.right], 64))
                elif op == 33:
                    reg[n.dst] = int((reg[n.left] & MASK64) < (reg[n.right] & MASK64))
                elif op in (19, 26):
                    reg[n.dst] = reg[n.left] & reg[n.right]
                elif op in (20, 27):
                    reg[n.dst] = reg[n.left] ^ reg[n.right]
                elif op in (21, 28):
                    reg[n.dst] = reg[n.left] | reg[n.right]
                elif op in (22, 29):
                    reg[n.dst] = (reg[n.left] << (reg[n.right] & 63)) & mask
                elif op in (23, 30):
                    reg[n.dst] = sx(reg[n.left], width) >> (reg[n.right] & 63) & mask
                elif op in (36, 34):
                    reg[n.dst] = (reg[n.left] & mask) >> (reg[n.right] & 63)
                else:
                    raise InvalidMachine(f'function {fi}, record {pc}: oracle does not model opcode {op}')
                pc += 1
        return run(0, args, depth) & 255

    def describe(self):
        return {'format': self.magic, 'function_count': len(self.functions),
                'record_count': sum(len(f.nodes) for f in self.functions),
                'peak_live': max(f.peak_live for f in self.functions),
                'reachable_records': sum(len(f.reachable) for f in self.functions)}


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('packet', type=Path)
    ap.add_argument('--evaluate', action='store_true', help='evaluate supported integer subset')
    ap.add_argument('--fuel', type=int, default=250_000)
    options = ap.parse_args()
    try:
        p = Program(options.packet.read_bytes())
        report = p.describe()
        if options.evaluate:
            report['exit_code'] = p.evaluate((0,) if p.functions[0].argc else (), options.fuel)
    except (InvalidMachine, OSError) as error:
        ap.error(str(error))
    print(json.dumps(report, sort_keys=True))


if __name__ == '__main__':
    main()
