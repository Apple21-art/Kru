"""Check call arity, release-kernel structure and the real module-size retry."""
from pathlib import Path
import json
import shutil
import struct
import sys
import tempfile

from test_inlining import CLI, OLD, COUNTS, Packet, check_case, checked, chunks, module, probe_compiler, run
from test_calls import ROOT, MODES


def arity_case(n, tag):
    m, f = Packet(), Packet()
    bits = 64 if tag in (2, 3) else 32
    mask = (1 << bits) - 1
    args = [m.var(tag) for _ in range(n)]
    for _ in args:
        f.var(tag)
    words = [(0x9e3779b97f4a7c15 * (j + 1)) & mask for j in args]
    for v, word in zip(args, words):
        m.const(word, tag, v)
    # The last argument also serves as the destination of the call.
    dst = args[-1] if n else m.const(41, tag)
    iterations = m.emit(43, m.var())
    i, one, cond = m.const(0), m.const(1), m.var()
    m.label('again')
    m.emit(12, cond, i, iterations)
    m.jump('out', cond)
    m.emit(5, dst, 1, 0, n)
    m.emit(2, i, i, one)
    m.jump('again')
    m.label('out')
    m.bytes(dst)
    m.emit(6, m.const(19))
    result = f.const(-49, tag)
    for j in args:
        f.emit(3 if j % 2 else 2, result, result, j)
    f.emit(6, result)
    cases = []
    for count in (0, 1, 3):
        xs = words.copy()
        value = xs[-1] if xs else 41
        for _ in range(count):
            value = (-49 + sum(v if j % 2 == 0 else -v for j, v in enumerate(xs))) & mask
            if xs:
                xs[-1] = value
        cases.append((bytes([count]), 19, value.to_bytes(bits // 8, 'little')))
    return module([(m, 0, 1), (f, n, tag)]), cases


def mixed_case():
    m, f = Packet(), Packet()
    tags = [1, 4, 2, 3] * 4
    args = [m.var(t) for t in tags]
    for t in tags:
        f.var(t)
    for i, t in enumerate(tags):
        m.const(-13 if i < 8 else 11, t, i)
    i, one, limit, cond = m.const(0), m.const(1), m.const(3), m.var()
    result = m.const(0)
    m.label('head')
    m.emit(12, cond, i, limit)
    m.jump('out', cond)
    m.emit(5, result, 1, 0, 16)
    m.emit(2, i, i, one)
    m.jump('head')
    m.label('out')
    m.emit(6, result)
    total, flag = f.const(0), f.var()
    for j, t in enumerate(tags[:8]):
        f.emit({1:12, 4:37, 2:24, 3:33}[t], flag, args[j], args[j + 8])
        f.emit(2, total, total, flag)
    f.emit(6, total)
    return module([(m, 0, 1), (f, 16, 1)]), [(b'', 4, b'')]


def large_module(n):
    m, f = Packet(), Packet()
    x, i, limit, cond = m.const(1), m.const(0), m.const(3), m.var()
    one = m.const(1)
    m.label('head')
    m.emit(12, cond, i, limit)
    m.jump('exit', cond)
    m.emit(5, x, n, x, 1)
    m.emit(2, i, i, one)
    m.jump('head')
    m.label('exit')
    m.emit(6, x)
    for _ in range(190):
        m.emit(6, x)
    m.tags.extend([1] * (210 - len(m.tags)))
    f.var()
    f.emit(2, 0, 0, f.const(1))
    f.emit(6, 0)
    f.tags.extend([1] * (42 - len(f.tags)))
    return module([(m, 0, 1)] * n + [(f, 1, 1)])


def output_limit(d):
    cap = 8 * 1024 * 1024
    src = d/'capacity.ir'
    src.write_bytes(large_module(1))
    sizes = []
    for key, tool in [('original', OLD), ('inlined', CLI)]:
        out = d/(key + '.ssa')
        checked([tool, 'emit-cfg-ssa', src, out])
        entries = chunks(out.read_bytes(), 2)
        sizes.append((16 + len(entries[0][2]), 36 + len(entries[1][2])))
    old, new = sizes
    fits = (cap - old[1]) // old[0]
    assert fits * new[0] + new[1] > cap
    for copies, succeeds in [(fits, True), (fits + 1, False)]:
        src.write_bytes(large_module(copies))
        original = d/('baseline' + str(copies))
        current = d/('current' + str(copies))
        before = run([OLD, 'emit-cfg-ssa', src, original])
        after = run([CLI, 'emit-cfg-ssa', src, current])
        assert not before.stdout and not after.stdout
        assert b'using original call graph' in after.stderr, (copies, after.stderr)
        if succeeds:
            assert before.returncode == after.returncode == 0
            assert original.read_bytes() == current.read_bytes()
            assert len(chunks(current.read_bytes(), 2)) == copies + 1
        else:
            assert before.returncode > 0 and after.returncode > 0
            assert not original.exists() and not current.exists()
        exe = d/('large' + str(copies) + '.elf')
        checked([CLI, 'cfg-native', src, exe])
        assert run([exe]).returncode == 4
    return {'callers_below_limit':fits, 'fallback_audit_bytes':(d/('current'+str(fits))).stat().st_size,
            'fallback_identical':True, 'over_limit_rejected':True}


def release_kernels(d, probe):
    cases = json.loads((ROOT/'R303-Call-Benchmarks.json').read_text())['cases']
    hot = cases['loop_call']
    v = [(bytes.fromhex(i), 19, bytes.fromhex(o)) for i, o in hot['expected_stdout_hex'].items()]
    folder = check_case(d, 'published_loop', hot['source'], v, [1,0,0], [2,0,0],
                        [True,False,True], probe, [(0,2,1)])
    assert (folder/'current.elf').stat().st_size < (folder/'frozen.elf').stat().st_size
    for name in ('recursive_fibonacci', 'tail_accumulator'):
        src = d/(name+'.kru')
        src.write_text(cases[name]['source'])
        old, new = d/(name+'.old'), d/(name+'.new')
        checked([OLD, 'cfg-native', src, old])
        checked([CLI, 'cfg-native', src, new])
        if name=='recursive_fibonacci':
            old306=next((ROOT/'.kru-releases').glob('r306-*'))/'kru'
            frozen=d/'fib306.elf'
            checked([old306,'cfg-native',src,frozen])
            assert frozen.read_bytes()==old.read_bytes()
            assert new.read_bytes()!=old.read_bytes()
            for exe in (old,new):
                for raw,want in cases[name]['expected_stdout_hex'].items():
                    result=run([exe],bytes.fromhex(raw))
                    assert (result.returncode,result.stdout,result.stderr)==(19,bytes.fromhex(want),b'')
        else:
            assert old.read_bytes()==new.read_bytes()


def high_literal(d, probe):
    for tag in (2, 3):
        m, f = Packet(), Packet()
        dst = m.const(0, tag)
        i, one, limit, cond = m.const(0), m.const(1), m.emit(43, m.var()), m.var()
        m.label('head')
        m.emit(12, cond, i, limit)
        m.jump('exit', cond)
        m.emit(5, dst, 1, 0, 0)
        m.emit(2, i, i, one)
        m.jump('head')
        m.label('exit')
        m.bytes(dst)
        m.emit(6, m.const(19))
        high = f.emit(25, f.var(tag), imm=0xa321bcde)
        f.emit(6, high)
        vectors = [(bytes([n]), 19, ((0xa321bcde << 32) if n else 0).to_bytes(8, 'little')) for n in (0, 1, 4)]
        check_case(d, 'high'+str(tag), module([(m, 0, 1), (f, 0, tag)]), vectors,
                   [0,0], [1,0], [True,False], probe)


def undefined_unused_actual(d):
    m, f = Packet(), Packet()
    a = m.var()
    initial = m.emit(43, m.var())
    m.jump('join', initial)
    m.const(42, 1, a)
    m.label('join')
    i, one, limit, cond = m.const(0), m.const(1), m.const(3), m.var()
    m.label('head')
    m.emit(12, cond, i, limit)
    m.jump('exit', cond)
    m.emit(5, m.var(), 1, a, 1)
    m.emit(2, i, i, one)
    m.jump('head')
    m.label('exit')
    m.emit(6, i)
    f.var()
    f.emit(6, f.const(19))
    src = d/'unused-undefined.ir'
    src.write_bytes(module([(m, 0, 1), (f, 1, 1)]))
    for tool in (OLD, CLI):
        for mode in MODES:
            out = d/'invalid-output'
            p = run([tool, mode, src, out])
            assert p.returncode > 0 and p.stderr and not p.stdout and not out.exists(), (tool, mode, p)
            COUNTS['diagnosed_rejections_without_output'] += 1


def affine_summary(d, probe):
    from importlib.util import spec_from_file_location, module_from_spec
    spec = spec_from_file_location('inline_benchmark', ROOT/'benchmarks/r304/calls.py')
    bench = module_from_spec(spec)
    spec.loader.exec_module(bench)
    function, main, _, _ = bench.KERNELS['affine_helper']
    source = function + bench.base.KOUT + 'fn main()->i32{' + main + '}'
    vectors = []
    for data in (b'', b'\0', b'\1', b'\6', b'\x80', b'\xff'):
        value = bench.oracle('affine_helper', data[0] if data else -1)
        vectors.append((data, 19, value.to_bytes(4, 'little')))
    folder = check_case(d, 'affine_summary', source, vectors, [1,0,0], [2,0,0],
                        [True,False,True], probe, [(0,2,1)])
    for tool, count in [(OLD,0), (CLI,1)]:
        target = folder/('audit'+str(count))
        checked([tool, 'emit-cfg-loops', folder/'source.kru', target])
        graph = chunks(target.read_bytes(), 4)[0][2]
        assert struct.unpack_from('<8sI', graph) == (b'KLOP297!', 2)
        assert struct.unpack_from('<I', graph, 20)[0] == count
        if count:
            _, _, _, _, _, _, kind, width, trips, final_iv, mul, add, reserved = struct.unpack_from('<8I5Q', graph, 24)
            assert (kind, width, trips, final_iv, reserved) == (1, 32, 1000000, 1000000, 0)
            for data, status, want in vectors:
                seed = data[0] if data else 255
                assert (seed * mul + add) % (1 << width) == int.from_bytes(want, 'little')


def main(d):
    probe = probe_compiler(d)
    for n in range(17):
        raw,cases = arity_case(n, (1,4,2,3)[n%4])
        check_case(d, 'arity'+str(n), raw, cases, [0,0], [1,0], [True,False], probe)
    raw,cases = mixed_case()
    check_case(d, 'mixed16', raw, cases, [0,0], [1,0], [True,False], probe)
    high_literal(d, probe)
    undefined_unused_actual(d)
    affine_summary(d, probe)
    release_kernels(d, probe)
    print(json.dumps({'coverage':dict(COUNTS), 'module_output_limit':output_limit(d)}, indent=2))


if __name__ == '__main__':
    directory = Path(tempfile.mkdtemp(prefix='kru304-bounds-'))
    try:
        main(directory)
    except BaseException:
        print('Failure artifacts retained in', directory, file=sys.stderr)
        raise
    else:
        shutil.rmtree(directory)
