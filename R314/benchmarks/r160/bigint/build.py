"""Originate native candidates without changing the pinned runtime or registry."""
from pathlib import Path
import subprocess as S
import sys
import json
import hashlib

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / 'build/r160/bigint'
OUT.mkdir(parents=True, exist_ok=True)
FLAGS = ['-O3', '-march=x86-64', '-mtune=generic', '-fno-ident', '-ffreestanding',
         '-fno-builtin', '-fno-stack-protector', '-fno-asynchronous-unwind-tables',
         '-fno-unwind-tables', '-fPIC', '-DKRU_NATIVE_BASE140', '-DKRU_RADIX144',
         '-DKRU_NATIVE_EVAL145', '-DKRU_NTT146', '-DKRU_NATIVE_SUBMUL148', '-DKRU_NATIVE_DIV155']
INCLUDES = ['runtime/math52/native_base140.S', 'runtime/math52/radix144.S',
            'runtime/math52/eval145.S', 'runtime/math52/ntt146.S',
            'runtime/bigint53/submul148.S', 'runtime/bigint53/submul157.S', 'runtime/bigint53/div155.S']


def build(name, baseline=False, strict=False):
    source = ROOT / ('benchmarks/r160/bigint/baseline' if baseline else 'benchmarks/r160/bigint/candidate')
    c = (source / 'kru_bigint53.c').read_text().replace('#include "../math52/toom52.c"',
         '#include "' + str(ROOT / 'runtime/math52/toom52.c') + '"')
    c = c.replace('#include "bz_div.c"', '#include "' + str(source / 'bz_div.c') + '"')
    cpath = OUT / (name + '.c')
    cpath.write_text(c)
    asm, obj, so = [OUT / (name + suffix) for suffix in ['.S', '.o', '.so']]
    flags = FLAGS + (['-DKRU_BZ_STRICT'] if strict else [])
    S.run(['gcc', *flags, '-S', cpath, '-o', asm], check=True)
    asm.write_text(asm.read_text() + ''.join('\n.include "' + p + '"\n' for p in INCLUDES)
                   + '\n.section .note.GNU-stack,"",@progbits\n')
    S.run(['as', '--64', '-I', ROOT, '-o', obj, asm], check=True)
    S.run(['strip', '--strip-unneeded', obj], check=True)
    assert not S.check_output(['nm', '-u', obj])
    S.run(['ld', '-shared', '-z', 'noexecstack', '-o', so, obj], check=True)
    return dict(name=name, object_bytes=obj.stat().st_size, sha256=hashlib.sha256(obj.read_bytes()).hexdigest(),
                size=S.check_output(['size', obj], text=True),
                sections=S.check_output(['size', '-A', obj], text=True))


if __name__ == '__main__':
    rows = [build('r159', baseline=True), build('candidate'), build('strict', strict=True)]
    result = dict(compiler=S.check_output(['gcc', '--version'], text=True).splitlines()[0], flags=FLAGS, rows=rows)
    (ROOT / 'evidence/r160/bigint/build.json').write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, indent=2))
