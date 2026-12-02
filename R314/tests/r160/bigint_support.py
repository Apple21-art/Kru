"""Development-only full-source probes; no runtime instrumentation is retained."""
from pathlib import Path
import ctypes as C
import os
import subprocess as S

ROOT = Path(__file__).resolve().parents[2]
U = C.c_uint64
Z = C.c_size_t
P = C.POINTER(U)


def load_probe(directory, native=False):
    # This is a rejected experiment. Production remains byte-identical to R159;
    # the retained candidate is the explicit default under test here.
    base = Path(os.environ.get('KRU_BIG160_SOURCE_DIR', ROOT / 'benchmarks/r160/bigint/candidate'))
    body = (base / 'kru_bigint53.c').read_text()
    bz = (base / 'bz_div.c').read_text()
    invariant = '  if(!n || !(B[n-1]>>63) || bz_cmp(A+n,B,n)>=0)return BAD;'
    assert bz.count(invariant) == 1
    bz = bz.replace(invariant, invariant + '\n  stat160[1]++;if(stat160[2] && B[n-1]!=stat160[2])stat160[3]++;')
    body = body.replace('#include "../math52/toom52.c"',
                        '#include "' + str(ROOT / 'runtime/math52/toom52.c') + '"')
    body = body.replace('#include "bz_div.c"', '#include "' + str(directory / 'bz.c') + '"')
    needle = 'static limb wide_div(limb hi,limb lo,limb d,limb *remainder){'
    assert body.count(needle) == 1
    body = body.replace(needle, needle + '\n stat160[0]++;')
    (directory / 'bz.c').write_text(bz)
    body = 'unsigned long stat160[4];\n' + body + '''
int probe2(const limb*a,const limb*b,size_t n,limb*q,limb*r,limb*w,size_t cap){return bz_2n(a,b,n,q,r,w,cap);}
int probe3(const limb*a,const limb*b,size_t n,limb*q,limb*r,limb*w,size_t cap){return bz_3n(a,b,n,q,r,w,cap);}
'''
    (directory / 'probe.c').write_text(body)
    extra = []
    if native:
        helpers = directory / 'helpers.S'
        helpers.write_text(''.join((ROOT / ('runtime/bigint53/' + name)).read_text() + '\n'
                                  for name in ['submul148.S', 'submul157.S', 'div155.S']))
        extra = ['-DKRU_NATIVE_SUBMUL148', '-DKRU_NATIVE_DIV155', str(helpers)]
    S.run(['gcc', '-O2', '-march=x86-64', '-shared', '-fPIC', '-DKRU_BZ_STRICT',
           *extra, directory / 'probe.c', '-o', directory / 'probe.so'], check=True, capture_output=True)
    lib = C.CDLL(str(directory / 'probe.so'))
    for name in ['probe2', 'probe3']:
        f = getattr(lib, name)
        f.argtypes = [P, P, Z, P, P, P, Z]
        f.restype = C.c_int
    f = lib.kru_big53_udivrem_compact
    f.argtypes = [P, Z, P, Z, P, Z, P, Z, P, Z]
    f.restype = C.c_int
    lib.kru_big53_fast_div_scratch_limbs.argtypes = [Z, Z]
    lib.kru_big53_fast_div_scratch_limbs.restype = Z
    return lib


def array(value, count):
    return (U * count).from_buffer_copy(value.to_bytes(8 * count, 'little'))


def number(value):
    return int.from_bytes(bytes(value), 'little')


def count(lib):
    return (C.c_ulong * 4).in_dll(lib, 'stat160')
