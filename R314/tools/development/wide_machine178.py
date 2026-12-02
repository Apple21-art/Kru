#!/usr/bin/env python3
"""Kru R178 experimental wide-register Machine IR -> checked narrow native backend.

Development-only producer interface (requires Python to *translate* inputs):
  KRMAC178 / KRMTYP78: versioned 16-bit virtual register IDs, 12-byte records.
The authoritative first-party compiler and emitter remain unchanged. The bridge
uses CFG liveness and interference coloring to reuse narrow 8-bit IDs safely;
non-colorable inputs fail closed instead of producing broken Machine code.
"""
from __future__ import annotations
import argparse
from dataclasses import dataclass
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
from typing import Sequence

H = struct.Struct('<8sII')
D = struct.Struct('<HHI')
W = struct.Struct('<BHHHIx')
N = struct.Struct('<BBBBI')
WITNESS = struct.Struct('<B16sH')
MAGIC = b'KRMAC178'
TMAGIC = b'KRMTYP78'
OUT_MAGIC = b'KRMAC161'
OUT_TMAGIC = b'KRMTYP62'
MAX_REGS = 4096  # Version-1 bounded implementation; 16-bit IDs on the wire
MAX_RECORDS_PER_FN = 511
CALL = 5
RET = 6
JMP = 7
BRZ = 8
MOV = 11
UNUSED = frozenset((1, 10, 25))
UNARY = frozenset((11, 52, 53, 54, 55, 56, 57, 58, 59, 61))
# Only integer instructions validated by the current independent Machine oracle.
BINARY = frozenset((2, 3, 4, 9, 12, 14, 15, 16, 19, 20, 21, 22, 23, 24,
                    26, 27, 28, 29, 30, 33, 34, 36))
VALID = UNUSED | UNARY | BINARY | {CALL, RET, JMP, BRZ}

class WideError(ValueError):
    """Checked rejection: no truncated IDs, no partial output."""


def require(condition, detail):
    if not condition:
        raise WideError(detail)


@dataclass(frozen=True)
class Node:
    op: int
    dst: int
    a: int
    b: int
    imm: int


@dataclass
class WideFunction:
    start: int
    argc: int
    nodes: list[Node]
    tags: bytes
    ret: int
    high: int
    stages: dict[int, int] | None = None
    peak_live: int = 0


class WideProgram:
    def __init__(self, raw: bytes):
        require(len(raw) >= H.size, 'truncated wide header')
        magic, nf, nr = H.unpack_from(raw)
        require(magic == MAGIC, 'unknown wide Machine version')
        require(1 <= nf <= 256 and 1 <= nr <= 65535, 'wide function/record count out of range')
        end_records = H.size + nf * D.size + nr * W.size
        require(end_records + H.size <= len(raw), 'wide Machine records/trailer truncated')
        descriptors = [D.unpack_from(raw, H.size + D.size * i) for i in range(nf)]
        start = H.size + nf * D.size
        require(all(raw[start + i * W.size + 11] == 0 for i in range(nr)),
                'nonzero reserved byte in wide Machine record')
        records = [Node(*W.unpack_from(raw, start + i * W.size)) for i in range(nr)]
        require(H.unpack_from(raw, end_records) == (TMAGIC, nf, nr),
                'wide Machine type trailer/version mismatch')
        off = end_records + H.size
        self.functions = []
        next_record = 0
        for fi, (first, count, argc) in enumerate(descriptors):
            require(first == next_record and 1 <= count <= MAX_RECORDS_PER_FN
                    and first + count <= nr, f'f{fi}: invalid record interval')
            require(0 <= argc <= (1 if fi == 0 else 16), f'f{fi}: invalid ABI arity')
            require(off + WITNESS.size <= len(raw), f'f{fi}: truncated type witness')
            ret, all_params, nregs = WITNESS.unpack_from(raw, off)
            off += WITNESS.size
            require(1 <= nregs <= MAX_REGS and argc <= nregs,
                    f'f{fi}: wide register capacity exceeds bounded 4096-ID profile')
            require(off + nregs + 1 <= len(raw), f'f{fi}: truncated register types')
            tags = raw[off:off+nregs]
            off += nregs
            require(all(t in (0,1,2,3,4) for t in tags),
                    f'f{fi}: invalid scalar type witness')
            high = raw[off]
            off += 1
            require(high == 0 and ret in (1, 2, 3, 4),
                    f'f{fi}: paired/memory return ABI not in v1 bridge')
            require(all_params[argc:] == b'\0' * (16 - argc),
                    f'f{fi}: unused argument tags must be zero')
            require(all_params[:argc] == tags[:argc] and
                    all(1 <= t <= 4 for t in all_params[:argc]),
                    f'f{fi}: argument type witness mismatch')
            self.functions.append(WideFunction(first, argc,
                                  records[first:first+count], tags, ret, high))
            next_record += count
        require(next_record == nr and off == len(raw),
                'wide record coverage or trailing bytes invalid')

    def convert(self):
        """Validate, color and emit narrow KRMAC161 with typed witnesses."""
        compiled = []
        reports = []
        for fi, function in enumerate(self.functions):
            result, report = self._convert_function(fi, function)
            compiled.append(result)
            reports.append(report)
        directory = bytearray()
        code = bytearray()
        metadata = bytearray()
        pair = bytearray()
        for f, (nodes, tags) in zip(self.functions, compiled):
            directory += D.pack(f.start, len(nodes), f.argc)
            code += b''.join(N.pack(*n) for n in nodes)
            metadata += bytes((f.ret,)) + tags[:f.argc] + bytes(16 - f.argc) + tags
            pair.append(f.high)
        total = sum(len(f.nodes) for f in self.functions)
        blob = (H.pack(OUT_MAGIC, len(compiled), total) + directory + code +
                H.pack(OUT_TMAGIC, len(compiled), total) + metadata + pair)
        # Independent legacy Machine-format verifier; fail closed before publication.
        try:
            from verify_machine176 import Program
            verifier = Program(blob)
        except (ImportError, ValueError) as exc:
            raise WideError(f'narrow Machine verifier rejected conversion: {exc}') from exc
        return blob, {'format': MAGIC.decode(), 'functions': reports,
                      'records': total, 'peak_live': max(f.peak_live for f in self.functions),
                      'narrow_verifier': verifier.describe()}

    def _convert_function(self, fi: int, f: WideFunction):
        nodes = f.nodes
        size = len(nodes)
        defs = [set() for _ in nodes]
        uses = [set() for _ in nodes]
        edges = [[] for _ in nodes]
        staging = {}
        stage_uses = set()
        call_arg_width = 0
        # The outgoing argument packet uses an explicitly reserved 16-bit
        # contiguous window. Call-stage identifiers cannot be general values.
        for pc, n in enumerate(nodes):
            if n.op != CALL:
                continue
            ctx = f'f{fi}: r{pc}'
            require(n.a < len(self.functions), f'{ctx}: unknown callee')
            require(n.imm == self.functions[n.a].argc and n.imm <= 16,
                    f'{ctx}: callee arity mismatch')
            require(n.b + n.imm <= len(f.tags), f'{ctx}: staged argument range overflow')
            require(pc >= n.imm, f'{ctx}: missing preceding argument packet')
            call_arg_width = max(call_arg_width, n.imm)
            for j in range(n.imm):
                stage_pc = pc - n.imm + j
                move = nodes[stage_pc]
                vreg = n.b + j
                require(move.op == MOV and move.dst == vreg,
                        f'{ctx}: noncanonical argument staging at record {stage_pc}')
                require(move.a < len(f.tags) and
                        f.tags[move.a] == self.functions[n.a].tags[j],
                        f'{ctx}: staged source type mismatch, argument {j}')
                require(f.tags[vreg] == 0,
                        f'{ctx}: staging register must have type 0')
                if vreg in staging:
                    require(staging[vreg] == j,
                            f'{ctx}: reused staging ID occupies different argument slots')
                staging[vreg] = j
                stage_uses.add(stage_pc)
        f.stages = staging
        def check(r, ctx, read=True):
            require(r < len(f.tags), f'{ctx}: register ID outside type witness')
            if r not in staging:
                require(f.tags[r] in (1, 2, 3, 4), f'{ctx}: unknown scalar register type')
            return r
        for pc, n in enumerate(nodes):
            ctx = f'f{fi}: r{pc}'
            require(n.op in VALID, f'{ctx}: unsupported opcode {n.op}')
            if n.op in UNUSED:
                defs[pc].add(check(n.dst, ctx))
            elif n.op == MOV:
                defs[pc].add(check(n.dst, ctx))
                uses[pc].add(check(n.a, ctx))
            elif n.op in UNARY:
                defs[pc].add(check(n.dst, ctx))
                uses[pc].add(check(n.a, ctx))
            elif n.op in BINARY:
                defs[pc].add(check(n.dst, ctx))
                uses[pc].update((check(n.a, ctx), check(n.b, ctx)))
            elif n.op == CALL:
                require(n.dst not in staging, f'{ctx}: call result aliases argument staging')
                defs[pc].add(check(n.dst, ctx))
                uses[pc].update(range(n.b, n.b + n.imm))
            elif n.op == RET:
                uses[pc].add(check(n.dst, ctx))
            elif n.op == BRZ:
                uses[pc].add(check(n.a, ctx))
            if n.op in (JMP, BRZ):
                target = n.imm - f.start
                require(0 <= target < size, f'{ctx}: branch outside function')
                edges[pc].append(target)
                if n.op == BRZ:
                    require(pc + 1 < size, f'{ctx}: conditional fallthrough outside function')
                    edges[pc].append(pc + 1)
            elif n.op == RET:
                pass
            else:
                require(pc + 1 < size, f'{ctx}: nonterminal instruction falls off end')
                edges[pc].append(pc + 1)
            if n.op != RET and n.op != CALL:
                require((uses[pc] - set(staging)) == uses[pc] or pc in stage_uses,
                        f'{ctx}: staging register read outside CALL packet')
            require(not (defs[pc] & set(staging)) or pc in stage_uses,
                    f'{ctx}: staging register written outside CALL packet')
            if pc in stage_uses:
                require(n.op == MOV and n.a not in staging,
                        f'{ctx}: invalid staged copy source')
            elif n.op != CALL:
                require(not (uses[pc] & set(staging)),
                        f'{ctx}: staging ID escapes its call packet')
        require(nodes[-1].op == RET, f'f{fi}: final instruction must return')
        # Require all source records reachable in v1: avoids coloring unverified
        # dead code into apparently valid narrow instructions without a proof.
        reached = {0}
        work = [0]
        while work:
            here = work.pop()
            for succ in edges[here]:
                if succ not in reached:
                    reached.add(succ)
                    work.append(succ)
        require(len(reached) == size, f'f{fi}: unreachable record in v1 wide input')
        preds = [[] for _ in nodes]
        for pc, onward in enumerate(edges):
            for nxt in onward:
                preds[nxt].append(pc)
        # Definite assignment from entry: unlike a must-forward arithmetic
        # analysis, this is strictly a gate against undefined value reads.
        ALL = (1 << len(f.tags)) - 1
        entry = (1 << f.argc) - 1
        dbits = [sum(1 << r for r in d) for d in defs]
        ubits = [sum(1 << r for r in u) for u in uses]
        has_in = [ALL] * size
        has_out = [ALL] * size
        for iteration in range(size + 2):
            changed = False
            for pc in range(size):
                inc = entry if pc == 0 else ALL
                if pc:
                    require(bool(preds[pc]), f'f{fi}: disconnected predecessor')
                    for parent in preds[pc]:
                        inc &= has_out[parent]
                out = inc | dbits[pc]
                if has_in[pc] != inc or has_out[pc] != out:
                    has_in[pc], has_out[pc] = inc, out
                    changed = True
            if not changed:
                break
        else:
            raise WideError(f'f{fi}: definite assignment budget exceeded')
        for pc in range(size):
            missing = ubits[pc] & ~has_in[pc]
            require(not missing,
                    f'f{fi}: r{pc}: uninitialized v{(missing & -missing).bit_length()-1}')
        live_in = [0] * size
        live_out = [0] * size
        for iteration in range(size + 2):
            changed = False
            for pc in range(size-1, -1, -1):
                out = 0
                for succ in edges[pc]:
                    out |= live_in[succ]
                inc = ubits[pc] | (out & ~dbits[pc])
                if live_in[pc] != inc or live_out[pc] != out:
                    live_in[pc], live_out[pc] = inc, out
                    changed = True
            if not changed:
                break
        else:
            raise WideError(f'f{fi}: liveness budget exceeded')
        f.peak_live = max(x.bit_count() for x in live_in)
        # Graph edges are bitsets, not Python set-pair loops. This is linear
        # in the number of live vertices per record rather than quadratic.
        # The exact dataflow equations and coloring constraints are unchanged.
        used = set(range(f.argc))
        for use, definition in zip(uses, defs):
            used.update(use)
            used.update(definition)
        normal = used - set(staging)
        normal_mask = sum(1 << r for r in normal)
        graph = {r: 0 for r in normal}
        def connect_clique(bits):
            current = bits & normal_mask
            while current:
                low = current & -current
                r = low.bit_length() - 1
                graph[r] |= (bits & normal_mask) ^ low
                current ^= low
        for pc in range(size):
            connect_clique(live_in[pc])
            connect_clique(ubits[pc])
            for dest in defs[pc] & normal:
                graph[dest] |= live_out[pc] & normal_mask & ~(1 << dest)
                others = live_out[pc] & normal_mask & ~(1 << dest)
                while others:
                    low = others & -others
                    graph[low.bit_length() - 1] |= 1 << dest
                    others ^= low
        # ABI incoming parameters v0..v(argc-1) are fixed physical slots.
        # Reserve a canonical, untyped outgoing argument window when necessary.
        first_stage = 254 - call_arg_width
        colors = {i:i for i in range(f.argc)}
        connect_clique((1 << f.argc) - 1)
        assignments = {i:f.tags[i] for i in range(f.argc)}
        read_counts = {}
        for read_set in uses:
            for reg in read_set:
                read_counts[reg] = read_counts.get(reg, 0) + 1
        order = sorted(normal - set(colors),
                       key=lambda r: (-graph[r].bit_count(), -read_counts.get(r, 0), r))
        for src in order:
            need_type = f.tags[src]
            blocked = set()
            adj = graph[src]
            while adj:
                low = adj & -adj
                reg = low.bit_length() - 1
                if reg in colors:
                    blocked.add(colors[reg])
                adj ^= low
            color = next((c for c in range(first_stage) if c not in blocked
                          and assignments.get(c, need_type) == need_type), None)
            require(color is not None,
                    f'f{fi}: uncolorable register pressure/type partition at wide v{src} '
                    f'(peak live={f.peak_live}, available={first_stage})')
            colors[src] = color
            assignments[color] = need_type
        for r, argidx in staging.items():
            colors[r] = first_stage + argidx
        # Full semantic replay through the independent narrow verifier happens
        # before the output is written; never mask an invalid 16-bit register.
        compact = []
        for pc, n in enumerate(nodes):
            if n.op == CALL:
                dest, a, b = colors[n.dst], n.a, first_stage
            elif n.op == RET:
                dest, a, b = colors[n.dst], 0, 0
            elif n.op == JMP:
                dest, a, b = 0, 0, 0
            elif n.op == BRZ:
                dest, a, b = 0, colors[n.a], 0
            elif n.op in UNUSED:
                dest, a, b = colors[n.dst], 0, 0
            elif n.op in UNARY:
                dest, a, b = colors[n.dst], colors[n.a], 0
            else:
                dest, a, b = colors[n.dst], colors[n.a], colors[n.b]
            compact.append((n.op, dest, a, b, n.imm))
        tags_out = bytearray(256)
        for color, kind in assignments.items():
            tags_out[color] = kind
        # Check all live-edge and simultaneous-use color properties again.
        for reg, conflicts in graph.items():
            while conflicts:
                low = conflicts & -conflicts
                other = low.bit_length() - 1
                require(colors[reg] != colors[other], f'f{fi}: coloring conflict')
                conflicts ^= low
        return (compact, bytes(tags_out)), {
            'function':fi, 'wide_register_slots':len(f.tags),
            'distinct_used_registers':len(used), 'narrow_slots_used':len(set(colors.values())),
            'peak_live':f.peak_live, 'call_argument_reservation':call_arg_width,
            'records':size,
        }


def convert_file(source:Path, output:Path, report:Path|None=None):
    data = source.read_bytes()
    compact, stats = WideProgram(data).convert()
    # Atomic publication (never truncate or expose half-validated output).
    output.parent.mkdir(parents=True, exist_ok=True)
    temp = output.with_name(output.name + f'.{os.getpid()}.tmp')
    try:
        temp.write_bytes(compact)
        temp.replace(output)
    finally:
        temp.unlink(missing_ok=True)
    if report:
        report.write_text(json.dumps(stats, indent=2, sort_keys=True) + '\n')
    return stats


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='KRMAC178 input binary')
    parser.add_argument('output', type=Path, help='KRMAC161 output or ELF with --build')
    parser.add_argument('--build', action='store_true', help='also invoke bundled Kru machine-build')
    parser.add_argument('--kru', type=Path, default=Path(__file__).resolve().parents[2] / 'kru')
    parser.add_argument('--report', type=Path)
    options = parser.parse_args()
    try:
        if options.build:
            import tempfile
            with tempfile.TemporaryDirectory(prefix='kru-wide-') as folder:
                intermediate = Path(folder) / 'compact.machine'
                stats = convert_file(options.source, intermediate, options.report)
                result = subprocess.run([str(options.kru.absolute()), 'machine-build',
                                         str(intermediate), str(options.output.absolute())],
                                        capture_output=True)
                if result.returncode:
                    raise WideError(f'native Machine stage failed ({result.returncode}): '
                                    f'{result.stderr.decode(errors="replace").strip()}')
        else:
            stats = convert_file(options.source, options.output, options.report)
        print(json.dumps(stats, sort_keys=True))
    except (WideError, OSError) as err:
        print(f'wide-machine178: {err}', file=sys.stderr)
        return 2
    return 0


if __name__ == '__main__':
    sys.exit(main())
