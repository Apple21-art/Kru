#!/usr/bin/env python3
"""Inspect Kru Machine IR structure and virtual-register liveness."""
import argparse
from collections import Counter
import json
from pathlib import Path
from struct import Struct
from typing import NamedTuple


HEADER = Struct('<8sII')
DIRECTORY = Struct('<HHI')
RECORD = Struct('<BBBBI')
MAX_BYTES = 1 << 20
TYPE_WITNESS_BYTES = 273
FORMATS = {
    b'KRMACH31': (64, 511, None),
    b'KRMACH60': (64, 511, b'KRMTYP60'),
    b'KRMACH62': (64, 511, b'KRMTYP62'),
    b'KRMAC161': (256, 65_535, b'KRMTYP62'),
}
TYPES = (None, 'i32', 'i64', 'u64', 'u32')
OPCODES = (
    None, 'CONST', 'ADD', 'SUB', 'MUL', 'CALL', 'RET', 'JMP', 'BRZ', 'EQ',
    'STACKALIGN', 'MOV', 'SLT32', None, 'EQ32', 'ADD32', 'SUB32', 'DIV32',
    'REM32', 'AND32', 'XOR32', 'OR32', 'SHL32', 'SAR32', 'SLT64', 'CONST_HIGH32',
    'AND64', 'XOR64', 'OR64', 'SHL64', 'SAR64', 'DIV64', 'REM64', 'ULT64',
    'SHR64', 'UDIV64', 'UREM64', 'SHR32', 'RET2', 'CALL2', 'RET2SSE', 'CALL2SSE',
    'RET2XMM', 'CALL2XMM', 'F64_ADD_BITS', 'F64_SUB_BITS', 'F64_MUL_BITS',
    'F64_DIV_BITS', 'ROTL32', 'ROTR32', 'ROTL64', 'ROTR64', 'POPCOUNT32',
    'POPCOUNT64', 'CLZ32', 'CLZ64', 'CTZ32', 'CTZ64', 'BSWAP32', 'BSWAP64',
    'MUL_HI_U64', 'F64_SQRT_BITS',
)
CALL_RETURNS = {5: 6, 39: 38, 41: 40, 43: 42}
RETURNS = frozenset(CALL_RETURNS.values())
BRANCHES = {7, 8}
NULLARY = {1, 10, 25}
DUPLICATED_SOURCE = {*range(52, 60), 61}
UNARY = {11, *DUPLICATED_SOURCE}


class Body(NamedTuple):
    first: int
    count: int
    arguments: int


class Record(NamedTuple):
    opcode: int
    dst: int
    left: int
    right: int
    immediate: int


def decode_packet(raw):
    if len(raw) > MAX_BYTES:
        raise ValueError('input exceeds the 1 MiB Machine IR bound')
    if len(raw) < HEADER.size:
        raise ValueError('truncated Machine IR header')
    magic, functions, records = HEADER.unpack_from(raw)
    if magic not in FORMATS:
        raise ValueError('unsupported Machine IR format')
    max_functions, max_records, type_magic = FORMATS[magic]
    if not 1 <= functions <= max_functions:
        raise ValueError('function count is out of bounds')
    if not 1 <= records <= max_records:
        raise ValueError('record count is out of bounds')

    record_offset = HEADER.size + DIRECTORY.size * functions
    type_offset = record_offset + RECORD.size * records
    pair_types = type_magic == b'KRMTYP62'
    type_bytes = HEADER.size + TYPE_WITNESS_BYTES * functions + pair_types * functions
    if len(raw) != type_offset + (type_bytes if type_magic else 0):
        raise ValueError('incorrect Machine IR length')
    if type_magic and HEADER.unpack_from(raw, type_offset) != (type_magic, functions, records):
        raise ValueError('incorrect Machine IR type trailer header')

    bodies = []
    end = 0
    for index, entry in enumerate(DIRECTORY.iter_unpack(raw[HEADER.size:record_offset])):
        body = Body(*entry)
        max_args = 16 if index else 1
        if body.first != end or not 1 <= body.count <= 511 or body.arguments > max_args:
            raise ValueError(f'invalid function {index} directory entry')
        end += body.count
        if end > records:
            raise ValueError(f'function {index} directory extends beyond the record array')
        bodies.append(body)
    if end != records:
        raise ValueError('function directory does not cover the record array')
    code = [Record(*fields) for fields in RECORD.iter_unpack(raw[record_offset:type_offset])]
    return magic, bodies, code, type_offset


def signature(raw, type_offset, index, body, function_count, magic, return_opcode):
    start = type_offset + HEADER.size + TYPE_WITNESS_BYTES * index
    witness = raw[start:start + TYPE_WITNESS_BYTES]
    low = witness[0]
    parameters = witness[1:1 + body.arguments]
    high_offset = type_offset + HEADER.size + TYPE_WITNESS_BYTES * function_count + index
    high = raw[high_offset] if magic != b'KRMACH60' else 0
    if (any(tag not in range(1, len(TYPES)) for tag in (low, *parameters))
            or high >= len(TYPES) or any(witness[1 + body.arguments:17])
            or parameters != witness[17:17 + body.arguments]
            or any(tag >= len(TYPES) for tag in witness[17:])):
        raise ValueError(f'invalid function {index} type witness')
    if (bool(high) != (return_opcode != 6) or (return_opcode in (40, 42) and high != 3)
            or (return_opcode == 42 and low != 3)):
        raise ValueError(f'invalid function {index} return type witness')
    return {
        'parameter_types': [TYPES[tag] for tag in parameters],
        'return_types': [TYPES[tag] for tag in (low, high) if tag],
    }


def operands(record, bodies, return_opcodes, body_index, local, magic):
    op, dst, left, right, immediate = record
    where = f'function {body_index}, record {local}'
    if op >= len(OPCODES) or OPCODES[op] is None:
        raise ValueError(f'{where}: unknown opcode {op}')
    if (op >= 40 and magic in (b'KRMACH31', b'KRMACH60')
            or op in (38, 39) and magic == b'KRMACH60'):
        raise ValueError(f'{where}: opcode {OPCODES[op]} is unsupported by this format')
    if op in CALL_RETURNS:
        if (left >= len(bodies) or immediate != bodies[left].arguments
                or return_opcodes[left] != CALL_RETURNS[op] or right + immediate > 255):
            raise ValueError(f'{where}: invalid call target, argument range or return form')
        if op != 5 and dst >= 253:
            raise ValueError(f'{where}: invalid paired call destination')
        uses = tuple(range(right, right + immediate))
        defines = (dst,) if op == 5 else (dst, dst + 1)
    elif op in RETURNS:
        if op != return_opcodes[body_index]:
            raise ValueError(f'{where}: inconsistent return opcode')
        if op != 6 and (left == dst or right or immediate):
            raise ValueError(f'{where}: malformed paired return')
        uses, defines = ((dst,) if op == 6 else (dst, left)), ()
    elif op in BRANCHES:
        uses, defines = (() if op == 7 else (left,)), ()
    else:
        if op in DUPLICATED_SOURCE and left != right:
            raise ValueError(f'{where}: mismatching unary operand fields')
        if op >= 48 and immediate:
            raise ValueError(f'{where}: nonzero reserved immediate')
        uses = (left, right)
        if op in NULLARY:
            uses = ()
        elif op in UNARY:
            uses = (left,)
        defines = (dst,)
    if 255 in (*uses, *defines):
        raise ValueError(f'{where}: virtual register 255 is reserved')
    return uses, defines


def successors(record, body, local, body_index):
    if record.opcode in RETURNS:
        return ()
    if record.opcode in BRANCHES:
        target = record.immediate - body.first
        if not 0 <= target < body.count:
            raise ValueError(f'function {body_index}, record {local}: branch target is outside the body')
        return (target,) if record.opcode == 7 else (target, local + 1)
    return (local + 1,)


def mask(registers):
    bits = 0
    for register in registers:
        bits |= 1 << register
    return bits


def liveness(edges, uses, defines):
    reachable = set()
    pending = [0]
    while pending:
        index = pending.pop()
        if index not in reachable:
            reachable.add(index)
            pending.extend(edges[index])

    order = sorted(reachable, reverse=True)
    use_masks = [mask(registers) for registers in uses]
    def_masks = [mask(registers) for registers in defines]
    live_in = [0] * len(edges)
    live_out = [0] * len(edges)
    # Backwards may-liveness to a fixed point over the reachable CFG.
    changed = True
    while changed:
        changed = False
        for index in order:
            after = 0
            for successor in edges[index]:
                after |= live_in[successor]
            before = use_masks[index] | (after & ~def_masks[index])
            changed |= before != live_in[index]
            live_in[index], live_out[index] = before, after
    return reachable, live_in, live_out, def_masks


def summarize(index, body, code, edges, uses, defines, include_records):
    reachable, live_in, live_out, def_masks = liveness(edges, uses, defines)
    branches = [
        {'record': local, 'target': edges[local][0], 'opcode': OPCODES[record.opcode]}
        for local, record in enumerate(code) if record.opcode in BRANCHES
    ]
    calls = [
        {'record': local, 'callee': record.left, 'arguments': record.immediate,
         'live_across': (live_in[local] & live_out[local] & ~def_masks[local]).bit_count()
         if local in reachable else None}
        for local, record in enumerate(code) if record.opcode in CALL_RETURNS
    ]
    result = {
        'index': index, 'first_record': body.first, 'record_count': body.count,
        'argument_count': body.arguments, 'reachable_records': len(reachable),
        'peak_live_in': max(bits.bit_count() for bits in live_in),
        'peak_live_out': max(bits.bit_count() for bits in live_out),
        'opcode_counts': dict(sorted(Counter(OPCODES[record.opcode] for record in code).items())),
        'calls': calls, 'branches': branches,
    }
    if include_records:
        result['records'] = [
            {'record': local, 'opcode': OPCODES[record.opcode], 'immediate': record.immediate,
             'uses': uses[local], 'defines': defines[local], 'successors': edges[local],
             'live_in': live_in[local].bit_count() if local in reachable else None,
             'live_out': live_out[local].bit_count() if local in reachable else None}
            for local, record in enumerate(code)
        ]
    return result


def inspect(raw, selected, include_records):
    magic, bodies, code, type_offset = decode_packet(raw)
    if selected is not None and not 0 <= selected < len(bodies):
        raise ValueError(f'function index must be between 0 and {len(bodies) - 1}')
    return_opcodes = [code[body.first + body.count - 1].opcode for body in bodies]
    functions = []
    for index, body in enumerate(bodies):
        if return_opcodes[index] not in RETURNS:
            raise ValueError(f'function {index} does not end in a return opcode')
        types = {} if magic == b'KRMACH31' else signature(
            raw, type_offset, index, body, len(bodies), magic, return_opcodes[index])
        instructions = code[body.first:body.first + body.count]
        uses, defines = zip(*(operands(record, bodies, return_opcodes, index, local, magic)
                              for local, record in enumerate(instructions)))
        edges = [successors(record, body, local, index)
                 for local, record in enumerate(instructions)]
        if selected is None or index == selected:
            result = summarize(index, body, instructions, edges, uses, defines, include_records)
            result.update(types)
            functions.append(result)
    return {
        'format': magic.decode('ascii'), 'function_count': len(bodies),
        'record_count': len(code), 'functions': functions,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('input', type=Path, help='Machine IR from kru typed-machine or source-machine')
    parser.add_argument('--function', type=int, metavar='INDEX', help='filter by zero-based function index')
    parser.add_argument('--records', action='store_true', help='include per-record operands and CFG data')
    args = parser.parse_args()
    try:
        with args.input.open('rb') as stream:
            raw = stream.read(MAX_BYTES + 1)
        report = inspect(raw, args.function, args.records)
    except (OSError, ValueError) as error:
        parser.error(str(error))
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()
