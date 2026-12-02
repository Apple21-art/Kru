"""Exercise loader layout, independent language producers, and relocation arithmetic."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
KRU = ROOT / 'kru'
OLD, = (ROOT / '.kru-releases').glob('r310-*/kru')
MODELS = ('qemu64', 'Conroe', 'Nehalem', 'Haswell-noTSX', 'Opteron_G3,-misalignsse')
MASK = (1 << 64) - 1
counts = Counter()


def run(cmd, status=0, output=b'', env=None):
    p = subprocess.run(cmd, capture_output=True, env=env, timeout=30)
    assert (p.returncode, p.stdout, p.stderr) == (status, output, b''), (cmd, p)
    return p


def rejected(cmd, dst):
    p = subprocess.run(cmd, capture_output=True, timeout=30)
    assert p.returncode == 1 and not p.stdout and not dst.exists(), (cmd, p)
    if '--compact' in cmd:
        assert p.stderr == b'kru link: invalid or unsupported object, symbol, or relocation\n', (cmd, p)


def assemble(w, name, body):
    src = w / (name + '.S')
    obj = w / (name + '.o')
    src.write_text(body + '\n.section .note.GNU-stack,"",@progbits\n')
    run(['as', '--64', '-o', obj, src])
    return obj


def elf(path):
    data = path.read_bytes()
    assert data[:7] == b'\x7fELF\x02\x01\x01'
    assert struct.unpack_from('<HH', data, 16) == (3, 62)
    entry, phoff = struct.unpack_from('<QQ', data, 24)
    size, count = struct.unpack_from('<HH', data, 54)
    headers = [struct.unpack_from('<IIQQQQQQ', data, phoff + i * size) for i in range(count)]
    loads = [h for h in headers if h[0] == 1]
    assert size == 56 and phoff == 64 and loads[0][1] == 5
    assert phoff + count * size <= entry < loads[0][2] + loads[0][5]
    assert headers[-1][0:2] == (0x6474e551, 6)
    for _, flags, offset, addr, _, filesz, memsz, align in loads:
        assert flags in (4, 5, 6) and filesz <= memsz
        assert offset % align == addr % align and offset + filesz <= len(data)
    return entry, loads


def sections(data):
    start, = struct.unpack_from('<Q', data, 40)
    size, count, names = struct.unpack_from('<HHH', data, 58)
    strings, = struct.unpack_from('<Q', data, start + names * size + 24)
    result = {}
    for i in range(count):
        h = start + i * size
        n = strings + struct.unpack_from('<I', data, h)[0]
        name = data[n:data.index(0, n)].decode()
        result[name] = h
    return result


def layouts(w, guest):
    results = {}
    cases = [(1, False, 0, False), (16, True, 0, False), (64, False, 17, True),
             (256, True, 17, True), (4096, False, 0, False)]
    cases += [(1, False, n, False) for n in (1, 4095, 4096, 4097, 8193)]
    cases.append((16, True, 8193, False))
    for case, (align, ro, bss, data) in enumerate(cases):
        body = [f'.text\n.balign {align}\n.globl _start\n_start:']
        ends = []
        if ro:
            body.extend(('cmpb $83, lit(%rip)', 'jne fail'))
            ends.append('.section .rodata,"a",@progbits\nlit: .byte 83')
        if data:
            body.extend(('cmpl $0x64738291, d(%rip)', 'jne fail', 'incl d(%rip)',
                         'cmpl $0x64738292,d(%rip)', 'jne fail'))
            ends.append('.data\nd: .long 0x64738291')
        if bss:
            positions = sorted({0, bss // 2, bss - 1})
            for i in positions:
                body.extend((f'cmpb $0, buf+{i}(%rip)', 'jne fail'))
            for j, i in enumerate(positions, 7):
                body.append(f'movb ${j}, buf+{i}(%rip)')
            for j, i in enumerate(positions, 7):
                body.extend((f'cmpb ${j}, buf+{i}(%rip)', 'jne fail'))
            ends.append(f'.bss\n.balign 4096\nbuf: .skip {bss}')
        body.append('mov $19,%edi\njmp exit\nfail: mov $97,%edi\nexit: mov $60,%eax\nsyscall')
        obj = assemble(w, 'layout', '\n'.join(body + ends))
        sizes = {}
        for name, options in [('old', [OLD, 'link']), ('stable', [KRU, 'link']), ('compact', [KRU, 'link', '--compact'])]:
            out = w / name
            run([*options, out, obj])
            entry, loads = elf(out)
            assert len(loads) == 1 + int(ro) + int(bool(bss or data))
            assert entry == ((64 + (len(loads) + 1) * 56 if name == 'compact' else 512) + align - 1) // align * align
            run([out], 19)
            sizes[name] = out.stat().st_size
            if name == 'compact' and bss and not data:
                assert loads[-1][2] == 0 and loads[-1][5] == 0 and loads[-1][6] == bss
                assert out.stat().st_size == loads[-2][2] + loads[-2][5]
            if name == 'compact' and guest:
                for cpu in MODELS:
                    run([guest, '-cpu', cpu, out], 19)
                    counts['guest_layout_executions'] += 1
        assert (w/'old').read_bytes() == (w/'stable').read_bytes()
        assert sizes['compact'] <= sizes['old']
        for name in sizes:
            (w / name).unlink()
        counts['layout_fixtures'] += 1
        results[f'{case}: align={align} ro={ro} data={data} bss={bss}'] = sizes
    return results


def foreign(w, guest):
    entry = w / 'entry.o'
    run(['as', '--64', '-o', entry, ROOT / 'tests/r311/start.S'])
    compilers = {'gcc': os.getenv('KRU_BENCH_GCC', 'gcc'), 'clang': os.getenv('KRU_BENCH_CLANG', 'clang')}
    for tag, cc in compilers.items():
        for mod in ('foreign', 'fold'):
            run([cc, '-O2', '-ffreestanding', '-fPIE', '-fno-stack-protector', '-c',
                 ROOT / f'tests/r311/{mod}.c', '-o', w / f'{tag}{mod}.o'])
    for caller in compilers:
        for callee in compilers:
            objs = [w / f'{caller}foreign.o', entry, w / f'{callee}fold.o']
            rejected([OLD, 'link', w/'rejected', *objs], w/'rejected')
            for label, cmd in [('stable', [KRU,'link']), ('compact',[KRU,'link','--compact']),
                               ('gnu',['ld','-pie','--no-dynamic-linker','-e','_start','-o'])]:
                out = w / label
                run([*cmd, out, *objs])
                for n in range(1, 9):
                    args = ['x'] * (n - 1)
                    word = ((37 + n + 81) << 40) ^ n
                    for b in (b'compiler literal one' if n & 1 else b'constant pool two'):
                        word = ((word ^ b) * 1099511628211) & MASK
                    run([out, *args], 19, word.to_bytes(8, 'little'))
                    counts['foreign_host_full_word_results'] += 1
                    if guest and label == 'compact' and n in (1, 8):
                        for model in MODELS:
                            run([guest, '-cpu', model, out, *args], 19, word.to_bytes(8,'little'))
                            counts['foreign_guest_full_word_results'] += 1
                out.unlink()
            counts['compiler_producer_pairs'] += 1


def literals(w):
    obj = assemble(w, 'literal', '''
.text
.globl _start
_start:
 mov lit(%rip),%rdi
 add str(%rip),%di
 mov $60,%eax
 syscall
.section .rodata.cst8,"aM",@progbits,8
.balign 8
lit: .quad 0x7461626c00000008
.section .rodata.str2.2,"aMS",@progbits,2
.balign 2
str: .short 11,0''')
    original = obj.read_bytes()
    offsets = sections(original)
    c = offsets['.rodata.cst8']
    s = offsets['.rodata.str2.2']
    fileoff, = struct.unpack_from('<Q', original, s + 24)
    out = w / 'literal.elf'
    run([KRU, 'link', '--compact', out, obj])
    run([out], 19)
    out.unlink()
    for name, pos, fmt, value in [('zero width', c+56, 'Q', 0), ('partial value', c+56, 'Q', 3),
                                  ('write', c+8, 'Q', 19), ('execute', c+8, 'Q', 22),
                                  ('unsupported flags', s+8, 'Q', 0x132), ('string without merge', s+8, 'Q', 34),
                                  ('partial string', s+32, 'Q', 3), ('terminator low', fileoff+2, 'B', 1),
                                  ('terminator high', fileoff+3, 'B', 1), ('NOBITS', c+4, 'I', 8)]:
        changed = bytearray(original)
        struct.pack_into('<'+fmt, changed, pos, value)
        obj.write_bytes(changed)
        rejected([KRU, 'link', '--compact', out, obj], out)
        counts['invalid_literal_mutations'] += 1
    changed = bytearray(original)
    changed[fileoff] = 22
    obj.write_bytes(changed)
    run([KRU, 'link', '--compact', out, obj])
    run([out], 30)


def relocations(w):
    marker = b'R311Target'
    slots = b'R311Slots'
    target = assemble(w, 'target', '.section .rodata,"a",@progbits\n.globl target\ntarget: .ascii "R311Target"')
    values = [-(1 << 63), -(1 << 63)+1, -1, 0, 1, (1 << 63)-2, (1 << 63)-1]
    body = ['.text\n.globl _start\n_start: mov $19,%edi\nmov $60,%eax\nsyscall',
            '.section .rodata,"a",@progbits\n.ascii "R311Slots"']
    for i, val in enumerate(values):
        body.append(f'slot{i}: .quad 0\n.reloc slot{i}, R_X86_64_PC64, target{val:+d}')
    obj = assemble(w, 'slots', '\n'.join(body))
    for order in ([target,obj],[obj,target]):
        out = w / 'pc64'
        rejected([OLD, 'link', out, *order], out)
        for cmd in ([KRU,'link'],[KRU,'link','--compact'],['ld','-pie','--no-dynamic-linker','-e','_start','-o']):
            run([*cmd, out, *order])
            image = out.read_bytes()
            pos = image.index(slots) + len(slots)
            symbol = image.index(marker)
            for i, val in enumerate(values):
                place = pos + i * 8
                assert struct.unpack_from('<Q',image,place)[0] == (symbol + val - place) & MASK
                counts['full_width_relocation_fields'] += 1
            run([out],19)
            out.unlink()
    narrow = assemble(w,'narrow',body[0]+'\n.section .rodata,"a",@progbits\nslot: .long 0\n.reloc slot, R_X86_64_PC32, target+0x7fffffffffffffff')
    for objs in ([narrow,target], [obj], [obj,target,target]):
        rejected([KRU,'link','--compact',out,*objs],out)


def boundaries(w):
    # Keep target exactly four bytes beyond the relocation irrespective of layout.
    body = '.text\n.globl _start\n_start: mov $19,%edi\nmov $60,%eax\nsyscall\n'
    out = w/'limits.elf'
    for kind in ('PC32','PLT32'):
        for value in (-(1<<31)-1, -(1<<31), -1, 0, 1, (1<<31)-1, 1<<31):
            code = (body + '.section .rodata,"a",@progbits\n.ascii "field32"\n'
                    'slot: .long 0\n.globl target32\ntarget32: .byte 77\n'
                    f'.reloc slot, R_X86_64_{kind}, target32{value-4:+d}')
            obj = assemble(w,'narrow-limit',code)
            if -(1<<31)<=value<(1<<31):
                run([KRU,'link','--compact',out,obj])
                image = out.read_bytes()
                assert struct.unpack_from('<i',image,image.index(b'field32')+7)[0]==value
                out.unlink()
            else:
                rejected([KRU,'link','--compact',out,obj],out)
            counts['narrow_relocation_boundaries'] += 1
    # Object-count limit, distinct per-object alignments, and repeated literal bytes.
    objects = [assemble(w, 'start-limit', body)]
    for i in range(1,8):
        objects.append(assemble(w, f'part-{i}', f'.section .rodata.str1.1,"aMS",@progbits,1\n.balign {1<<i}\n.asciz "repeated-constant"'))
    raw = objects[1].read_bytes()
    headers = sections(raw)
    assert '.symtab' not in headers
    rejected([OLD,'link',out,objects[0],objects[1]],out)
    # Malformed symbol-less metadata must reject even when a sibling supplies _start.
    for kind in (4,11):
        changed = bytearray(raw)
        pos = headers['.note.GNU-stack']
        struct.pack_into('<I',changed,pos+4,kind)
        struct.pack_into('<Q',changed,pos+56,24)
        mutated=w/'symbolless-bad.o'
        mutated.write_bytes(changed)
        rejected([KRU,'link','--compact',out,objects[0],mutated],out)
        counts['symbolless_metadata_rejections']+=1
    for n in range(1,9):
        run([KRU,'link','--compact',out,*objects[:n]])
        assert out.read_bytes().count(b'repeated-constant\x00')==n-1
        run([out],19)
        out.unlink()
        counts['object_count_acceptances']+=1
    ninth = subprocess.run([KRU,'link','--compact',out,*objects,objects[-1]],capture_output=True,timeout=30)
    assert ninth.returncode>0 and not out.exists() and ninth.stderr and not ninth.stdout


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--qemu', action='store_true')
    args = parser.parse_args()
    guest = (os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')) if args.qemu else None
    if args.qemu and not guest:
        raise SystemExit('qemu-x86_64 required for guest coverage')
    with tempfile.TemporaryDirectory(prefix='kru311-link-') as d:
        w = Path(d)
        sizes = layouts(w, guest)
        foreign(w, guest)
        literals(w)
        relocations(w)
        boundaries(w)
        print(json.dumps({'counts': dict(counts), 'layout_bytes': sizes}, indent=2))
