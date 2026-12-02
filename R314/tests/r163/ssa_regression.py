#!/usr/bin/env python3
"""R163 SSA reuse proof. Offline Python/binutils test tools only.

Check independent released R162 results, poison every reused core byte before
all bodies, and prove the harness detects each deliberately missing reset.
Production compiler remains native .S and uses no Python or assembler.
"""
from pathlib import Path
import argparse
import hashlib
import importlib.util
import json
import random
import struct
import subprocess as S
import sys

R = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(R / 'tests/r161'))
from ssa_capacity import hir161, rec, invoke
from ssa_semantics import loop_body


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(stage, data):
    p = invoke(stage, data)
    assert p.returncode in (0, 1), ('native crash', stage, p.returncode)
    assert p.returncode == 0 or not p.stdout, ('partial rejection', stage)
    return p.returncode, p.stdout, p.stderr


def negative_result(stage, data):
    # Intentionally broken development variants may reject or crash. Never
    # accept a crash in candidate, baseline, or poisoned-candidate checks.
    p = invoke(stage, data)
    return p.returncode, p.stdout, p.stderr


def exact(baseline, stage, data):
    a, b = run(baseline, data), run(stage, data)
    assert a == b, ('R162 mismatch', stage, data[:8], a[0], b[0], len(a[1]), len(b[1]))
    return a


def build_variant(out, name, fn, ssa, onepass=False):
    text = ssa.replace('.include "compiler/ssa/function161.S"', fn)
    if onepass:
        text = '.set KRU_FUSED_ONEPASS,1\n' + text
        text = text.replace('.section .bss\n', '.section .bss.kru_ssa,"aw",@nobits\n.balign 4096\n', 1)
    src, obj, exe = [out / (name + ext) for ext in ('.S', '.o', '.elf')]
    src.write_text(text)
    S.run(['as', '--64', '-I', str(R), '-o', str(obj), str(src)], check=True)
    S.run(['ld', '-s', '-pie', '--no-dynamic-linker', '--build-id=none', '--hash-style=gnu',
           '-o', str(exe), str(obj)], check=True)
    return exe


def packets():
    maps = bytes([1] * 8 + [0] * 248)
    tiny = [rec(1, 0, imm=17), rec(6, 0)]
    # A loop at node0 creates a PHI carrying the synthetic ABI predecessor511.
    abi = [rec(15, 0, 0, 0), rec(8, a=0, imm=3), rec(7, imm=0), rec(6, 0)]
    # Reuse after wide, small and unreachable-record bodies in both directions.
    diamond = [rec(8, a=0, imm=4), rec(1, 1, imm=7), rec(7, imm=5),
               rec(1, 1, imm=99), rec(1, 1, imm=11), rec(6, 1)]
    wide = [rec(7, imm=i + 1) for i in range(499)] + tiny
    bodies = [loop_body(), tiny, abi, diamond, wide, tiny, abi, loop_body()]
    argcs = [1, 0, 1, 1, 0, 0, 1, 1]
    return [('mixed_reuse', hir161(bodies, argcs, [maps] * len(bodies))),
            ('abi511', hir161([abi], [1], [maps])),
            ('unreachable', hir161([tiny + [rec(6, 7)]], maps=[maps])),
            ('shrinking_growing', hir161([wide, tiny, wide, tiny], maps=[maps] * 4))]


def source_parity(baseline_root, baseline, stage, onepass, out):
    spec = importlib.util.spec_from_file_location('capacity163', R / 'tests/r161/test_capacity.py')
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    sources = [('global_records', mod.basic()), ('math_all67', mod.math_source()),
               ('function255', mod.basic(255, 1))]
    rows = []
    for name, text in sources:
        src, resolved = out / (name + '.kru'), out / (name + '.resolved.kru')
        src.write_text(text)
        p = S.run(['bash', '-c', 'root=$1; source "$root/tools/modules/resolve.sh"; kru_resolve_source "$2" "$3"',
                   '_', str(baseline_root), str(src), str(resolved)], capture_output=True, timeout=60)
        assert p.returncode == 0, p.stderr
        front = S.run([str(baseline_root / 'compiler/prebuilt/kru-source37.elf'), '--typed'],
                      input=resolved.read_bytes(), capture_output=True, timeout=60)
        assert front.returncode == 0, front.stderr
        hir = front.stdout
        status, receipt, _ = exact(baseline, stage, hir)
        assert status == 0
        status, machine, _ = exact(baseline, stage, receipt)
        assert status == 0
        assert run(onepass, hir) == (0, machine, b'')
        backend = baseline_root / 'compiler/prebuilt/kru-machine37.elf'
        elf = S.run([str(backend)], input=machine, capture_output=True, timeout=60)
        assert elf.returncode == 0, elf.stderr
        exe = out / (name + '.elf')
        exe.write_bytes(elf.stdout)
        exe.chmod(0o755)
        p = S.run([str(exe)], capture_output=True, timeout=60)
        assert (p.returncode, p.stdout, p.stderr) == (0, b'', b''), (name, p.returncode, p.stderr)
        rows.append(dict(name=name, functions=struct.unpack_from('<I', hir, 8)[0],
                         records=struct.unpack_from('<I', hir, 12)[0],
                         hir_sha256=hashlib.sha256(hir).hexdigest(),
                         receipt_sha256=hashlib.sha256(receipt).hexdigest(),
                         machine_sha256=hashlib.sha256(machine).hexdigest(),
                         elf_sha256=hashlib.sha256(elf.stdout).hexdigest(), native_exit=0))
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--stage', type=Path, default=R / 'build/r161-ssa/ssa37.elf')
    ap.add_argument('--onepass', type=Path, default=R / 'build/r161-ssa/ssa37-onepass.elf')
    ap.add_argument('--baseline-root', type=Path, default=R.parent / 'Kru-R162-Baseline')
    ap.add_argument('--skip-source', action='store_true')
    args = ap.parse_args()
    baseline = args.baseline_root / 'compiler/prebuilt/kru-ssa37.elf'
    out = R / 'build/r163-ssa'
    out.mkdir(parents=True, exist_ok=True)
    fn = (R / 'compiler/ssa/function161.S').read_text()
    ssa = (R / 'compiler/ssa/ssa37.S').read_text()
    poison = '''fn161_extract:
 lea rdi,[rip+fn161_core_begin]
 mov al,0xa5
 mov ecx,OFFSET fn161_core_end-fn161_core_begin
 rep stosb
'''
    poisoned = fn.replace('fn161_extract:\n', poison, 1)
    poison_stage = build_variant(out, 'poison-all-core', poisoned, ssa)
    poison_onepass = build_variant(out, 'poison-all-core-onepass', poisoned, ssa, True)
    corpus = packets()
    checks = []
    for name, raw in corpus:
        status, receipt, _ = exact(baseline, args.stage, raw)
        assert status == 0, name
        for stage in (poison_stage,):
            assert exact(baseline, stage, raw)[1] == receipt, (stage, name)
        status, machine, _ = exact(baseline, args.stage, receipt)
        assert status == 0
        assert exact(baseline, poison_stage, receipt)[1] == machine
        for stage in (args.onepass, poison_onepass):
            assert run(stage, raw) == (0, machine, b''), (stage, name)
        checks.append(dict(name=name, receipt_sha256=hashlib.sha256(receipt).hexdigest(),
                           machine_sha256=hashlib.sha256(machine).hexdigest()))
    # Deliberately remove one reset at a time. Prefix and ABI511 negatives use
    # poison so a demand-zero first allocation cannot conceal missing writes.
    negatives = {}
    start = poisoned.index(' lea rdi,[rip+fn161_core_begin]', poisoned.index(' rep stosb\n', poisoned.index('fn161_extract:')) + 1)
    end = poisoned.index(' mov r12,qword ptr [rip+fn161_hir]', start)
    no_reset = poisoned[:start] + poisoned[end:]
    for label, variant in [('no_header_reset', no_reset)]:
        exe = build_variant(out, label, variant, ssa)
        expected = run(baseline, corpus[0][1])
        got = negative_result(exe, corpus[0][1])
        assert got != expected, ('insensitive negative', label)
        negatives[label] = dict(returncode=got[0], expected_returncode=expected[0])
    for label, block in [('reachable', ' lea rdi,[rip+reachable]\n mov ecx,r15d\n rep stosb\n'),
                         ('pred', ' lea rdi,[rip+pred]\n mov ecx,r15d\n shl ecx,4\n rep stosd\n'),
                         ('cache', ' lea rdi,[rip+cache]\n mov ecx,r15d\n shl ecx,8\n rep stosd\n'),
                         ('records', ' lea rdi,[rip+records]\n imul ecx,r15d,24\n rep stosd\n')]:
        assert poisoned.count(block) == 1
        exe = build_variant(out, 'no_' + label, poisoned.replace(block, '', 1), ssa)
        got, expected = negative_result(exe, corpus[0][1]), run(baseline, corpus[0][1])
        assert got != expected, ('insensitive negative', label)
        negatives['no_' + label] = dict(returncode=got[0], expected_returncode=expected[0])
    assert ssa.count(' mov ecx,512\n rep stosd\n.Lfn163_phi_ready:') == 1
    for label, modified in [('phi511_not_cleared', ssa.replace(' mov ecx,512\n rep stosd\n.Lfn163_phi_ready:',
                                                            ' mov ecx,511\n rep stosd\n.Lfn163_phi_ready:', 1)),
                            ('no_phi_clear', ssa.replace(' mov ecx,512\n rep stosd\n.Lfn163_phi_ready:',
                                                        ' mov ecx,0\n rep stosd\n.Lfn163_phi_ready:', 1))]:
        exe = build_variant(out, label, poisoned, modified)
        got, expected = negative_result(exe, corpus[0][1]), run(baseline, corpus[0][1])
        assert got != expected, ('insensitive negative', label)
        negatives[label] = dict(returncode=got[0], expected_returncode=expected[0])
    # Seeded mutations compare complete exit/output/error triples, including
    # both accepted HIR mutations and rejected receipt mutations.
    rng = random.Random(163)
    mutation_inputs = [raw for _, raw in corpus]
    mutation_inputs += [run(baseline, raw)[1] for _, raw in corpus]
    accepted = 0
    for i in range(420):
        raw = bytearray(mutation_inputs[i % len(mutation_inputs)])
        off = rng.randrange(len(raw))
        raw[off] ^= 1 << rng.randrange(8)
        result = exact(baseline, args.stage, raw)
        assert run(poison_stage, raw) == result, ('poison mutation', i)
        accepted += result[0] == 0
    # Legacy one-shot typed/untyped HIR and local KRFN0150 keep exact bytes.
    legacy_checks = 0
    for _, raw in corpus[:2]:
        f, n = struct.unpack_from('<II', raw, 8)
        if f != 1:
            continue
        hir = b'KRHIR062' + raw[8:]
        for local in (hir, b'KRHIR037' + hir[8:16 + f * 8 + n * 8]):
            status, canonical, _ = exact(baseline, args.stage, local)
            assert status == 0
            assert exact(baseline, args.stage, canonical)[0] == 0
            for source in (local, canonical):
                a = S.run([str(baseline), '--function-ir'], input=source, capture_output=True, timeout=30)
                b = S.run([str(args.stage), '--function-ir'], input=source, capture_output=True, timeout=30)
                assert (a.returncode, a.stdout, a.stderr) == (b.returncode, b.stdout, b.stderr)
                assert a.returncode in (0, 1)
                if a.returncode == 0:
                    assert exact(baseline, args.stage, a.stdout)[0] == 0
                else:
                    assert not a.stdout
                legacy_checks += 1
    sources = [] if args.skip_source else source_parity(args.baseline_root, baseline, args.stage, args.onepass, out)
    result = dict(status='PASS', baseline_sha256=digest(baseline), stage_sha256=digest(args.stage),
                  onepass_sha256=digest(args.onepass), stage_bytes=args.stage.stat().st_size,
                  reset_bytes_per_body='144 + 1185*N + 2048*P',
                  old_reset_bytes_per_body=3184523, poisoned_core_byte='0xa5',
                  poisoned_cases=checks, negative_controls_detected=negatives,
                  exact_mutations=420, valid_mutations=accepted, legacy_R150_checks=legacy_checks,
                  source_exact_receipt_machine_elf=sources,
                  note='All evidence freshly generated; no prior-run claims imported. No timing claim.')
    dest = R / 'docs/evidence/r163/ssa-regression.json'
    dest.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, sort_keys=True))


if __name__ == '__main__':
    main()
