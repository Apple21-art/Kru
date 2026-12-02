#!/usr/bin/env python3
"""Compare the *link-relevant* contents of two ELF64 x86-64 ET_REL objects.

Development-only test tool. Ignores ELF file layout, section header ordering,
string-table ordering, FILE symbol names and empty .note.GNU-stack placement.
Preserves exact allocatable section bytes, flags, alignment and dimensions;
resolved relocation targets/types/addends; and defined symbol contracts.
This intentionally rejects different machine bytes, even if they happen to be
semantically equivalent. The separate R0/R2 SHA-256 pin remains mandatory.
"""
from __future__ import annotations
from collections import Counter
import struct
import sys
from pathlib import Path

EHDR = struct.Struct('<16sHHIQQQIHHHHHH')
SHDR = struct.Struct('<IIQQQQIIQQ')
SYMTAB = struct.Struct('<IBBHQQ')
RELA = struct.Struct('<QQq')
REL = struct.Struct('<QQ')
SHF_ALLOC = 0x2
SHT_NOBITS, SHT_SYMTAB, SHT_RELA, SHT_REL = 8, 2, 4, 9


def elf_summary(path: Path):
    blob = path.read_bytes()
    if len(blob) < EHDR.size:
        raise ValueError(f'{path}: truncated ELF header')
    ident, etype, machine, version, _, _, shoff, _, _, _, _, shentsize, shnum, strndx = EHDR.unpack_from(blob)
    if ident[:6] != b'\x7fELF\x02\x01' or etype != 1 or machine != 62 or version != 1:
        raise ValueError(f'{path}: expected ELF64 little-endian x86-64 relocatable')
    if shentsize != SHDR.size or not (0 < shnum < 4096) or strndx >= shnum:
        raise ValueError(f'{path}: unsupported section table layout')
    if shoff + shnum * shentsize > len(blob):
        raise ValueError(f'{path}: section headers out of bounds')
    sections = [SHDR.unpack_from(blob, shoff + i * shentsize) for i in range(shnum)]

    def section_data(index):
        sec = sections[index]
        if sec[1] == SHT_NOBITS:
            return b''
        offset, size = sec[4], sec[5]
        if offset + size > len(blob):
            raise ValueError(f'{path}: section {index} outside file')
        return blob[offset:offset + size]

    string_table = section_data(strndx)

    def name_at(table, pos):
        if pos >= len(table):
            raise ValueError(f'{path}: bad string index {pos}')
        end = table.find(b'\0', pos)
        if end < 0:
            raise ValueError(f'{path}: unterminated string')
        return table[pos:end].decode('utf-8')

    names = [name_at(string_table, sec[0]) for sec in sections]
    if len(set(names[1:])) != len(names[1:]):
        raise ValueError(f'{path}: duplicate section names')
    indices = {name: i for i, name in enumerate(names)}
    alloc = {}
    for i, s in enumerate(sections):
        if i and (s[2] & SHF_ALLOC):
            alloc[names[i]] = (s[1], s[2], s[5], s[8], section_data(i))
    # Stack non-executable mark must be present and unchanged (empty is normal).
    stack = sections[indices['.note.GNU-stack']] if '.note.GNU-stack' in indices else None
    if stack is None or stack[5] or stack[2] != 0:
        raise ValueError(f'{path}: missing/nonempty .note.GNU-stack')

    tables = {}
    for i, sec in enumerate(sections):
        if sec[1] != SHT_SYMTAB:
            continue
        st = section_data(i)
        if sec[9] != SYMTAB.size or len(st) % SYMTAB.size or sec[6] >= len(sections):
            raise ValueError(f'{path}: corrupt symbol table')
        strs = section_data(sec[6]); symbols = []
        for j in range(0, len(st), SYMTAB.size):
            nm, info, other, shndx, value, size = SYMTAB.unpack_from(st, j)
            typ, bind = info & 0xf, info >> 4
            defsec = names[shndx] if shndx < len(sections) else f'SHN_{shndx}'
            label = name_at(strs, nm)
            # FILE symbols include assembler-specific input object basenames.
            ident = (label, typ, bind, other, defsec, value, size)
            symbols.append(ident)
        tables[i] = symbols
    if not tables:
        raise ValueError(f'{path}: no symbol table')
    exported = Counter(s for syms in tables.values() for s in syms
                       if s[1] not in (3, 4) and (s[2] != 0 or s[0]))
    # Local section references must be compared by section identity, not
    # their positional symbol index; unreferenced FILE metadata is omitted.
    def canonical_target(s):
        name, typ, bind, other, section, value, size = s
        if typ == 4:
            raise ValueError(f'{path}: relocation unexpectedly targets FILE')
        if typ == 3:
            return ('SECTION', section, value)
        return ('SYMBOL', name, typ, bind, other, section, value, size)

    relocs = Counter()
    for i, sec in enumerate(sections):
        if sec[1] not in (SHT_RELA, SHT_REL):
            continue
        if sec[6] not in tables or sec[7] >= len(sections):
            raise ValueError(f'{path}: relocation section missing symtab/target')
        rs = section_data(i)
        record = RELA if sec[1] == SHT_RELA else REL
        if sec[9] != record.size or len(rs) % record.size:
            raise ValueError(f'{path}: bad relocation entry size')
        symbols = tables[sec[6]]
        for off in range(0, len(rs), record.size):
            fields = record.unpack_from(rs, off)
            loc, info = fields[:2]
            index = info >> 32
            if index >= len(symbols):
                raise ValueError(f'{path}: invalid relocation symbol index')
            relocs[(names[sec[7]], loc, info & 0xffffffff,
                    canonical_target(symbols[index]), fields[2] if len(fields) == 3 else None)] += 1
    return alloc, exported, relocs


def main():
    if len(sys.argv) != 3:
        raise SystemExit('usage: compare_elf_relocatable.py FROZEN.o LOCAL.o')
    try:
        a = elf_summary(Path(sys.argv[1]))
        b = elf_summary(Path(sys.argv[2]))
        labels = ('allocated sections (including exact machine bytes)',
                  'linkage-visible symbols', 'relocations')
        for label, first, second in zip(labels, a, b):
            if first != second:
                print(f'ELF object mismatch: {label}', file=sys.stderr)
                only_a = first.keys() - second.keys() if isinstance(first, dict) else first - second
                only_b = second.keys() - first.keys() if isinstance(second, dict) else second - first
                if only_a:
                    print(f'  frozen-only: {repr(next(iter(only_a)))[:240]}', file=sys.stderr)
                if only_b:
                    print(f'  local-only: {repr(next(iter(only_b)))[:240]}', file=sys.stderr)
                # Same keys but different bytes? Still fail, with digest comparison.
                raise SystemExit(1)
        print('R43_ELF_CONTENT_PASS (machine bytes, symbols, relocations; layout independent)')
    except (ValueError, OSError, struct.error) as ex:
        raise SystemExit(str(ex)) from ex


if __name__ == '__main__':
    main()
