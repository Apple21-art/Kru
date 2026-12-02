#!/usr/bin/env python3
"""Deterministic R164 deployment and installed-production parity controls."""
from pathlib import Path
import hashlib, importlib.util, json, stat, subprocess as S, tempfile

R = Path(__file__).resolve().parents[2]
sha = lambda b: hashlib.sha256(b).hexdigest()


def module(name):
    sp = importlib.util.spec_from_file_location(name, R/'tools/development'/(name+'.py'))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


def run(cmd, expected_success=True, **kw):
    p = S.run([str(x) for x in cmd], capture_output=True, timeout=180, **kw)
    assert (p.returncode == 0) == expected_success, (cmd, p.returncode, p.stderr[-3000:])
    return p.stdout


def main():
    deploy, qualify = module('deploy164'), module('qualify164')
    with tempfile.TemporaryDirectory(prefix='deploy164-') as td:
        d = Path(td)
        a, b, z1, z2 = d/'one', d/'two', d/'one.zip', d/'two.zip'
        manifest = deploy.create(a, z1)
        deploy.create(b, z2)
        assert z1.read_bytes() == z2.read_bytes(), 'non-deterministic archive'
        assert manifest['release'] == 'R164'
        for row in manifest['files']:
            p = a/row['path']
            assert sha(p.read_bytes()) == row['sha256'] and stat.S_IMODE(p.stat().st_mode) == row['mode']
        fresh, covered = qualify.extract(z1, d/'extracted')
        assert covered == len(manifest['files'])+2  # README and deployment inventory.
        names = {row['path'] for row in manifest['files']}
        assert 'runtime/pack164/provider.kru' in names
        assert not any('/pack163/' in n or n.endswith('.so') or any(x.startswith('.') for x in Path(n).parts) for n in names)
        gates = qualify.production(fresh, d/'production', run)
        parity = []
        sources = [('imports', R/'examples/showcase/20_library_composition.kru'),
                   ('complex164', R/'tests/r164/complex_composition.kru'),
                   ('number164', R/'tests/r164/number_smoke.kru')]
        for label, src in sources:
            for mode in ['fast-build', 'build', 'object', 'typed-hir', 'typed-ssa', 'typed-fnir', 'typed-machine']:
                out, ref = d/(label+'-'+mode), d/(label+'-'+mode+'-reference')
                run([fresh/'kru', mode, src, out])
                run([R/'kru', mode, src, ref])
                assert out.read_bytes() == ref.read_bytes(), (label, mode)
                if mode in ['fast-build', 'build']:
                    run([out])
                parity.append(dict(source=label, mode=mode, bytes=out.stat().st_size, sha256=sha(out.read_bytes())))
        for name in gates['runtime_object_names']:
            out = d/(name+'.reference.o')
            run([R/'kru', 'runtime', 'object', name, out])
            assert out.read_bytes() == (d/'production'/(name+'.o')).read_bytes(), name
        victim = a/'compiler/frontend/source37.bundle.hex'
        victim.write_bytes(victim.read_bytes()+b'\n')
        try:
            deploy.inventory(a)
        except ValueError:
            pass
        else:
            raise AssertionError('corrupted deployment accepted')
        result = dict(status='PASS', content_bytes=manifest['content_bytes'], files=len(manifest['files']),
                      archive_bytes=z1.stat().st_size, archive_sha256=sha(z1.read_bytes()),
                      production=gates, installed_reference_parity=parity,
                      checks=['deterministic ZIP bytes/modes', 'CRC and full SHA256 manifest coverage',
                              'bootstrap fixed point', 'source/import/build/object/typed parity',
                              'all15 pinned runtime objects and aliases', 'new complex/number APIs',
                              'native numeric paths', 'current all67 source and pack execute/emit',
                              'direct no-host', 'unfused', 'missing-image repair', 'tamper fail atomic'])
        evidence = R/'docs/evidence/r164/deployment.json'
        evidence.parent.mkdir(parents=True, exist_ok=True)
        evidence.write_text(json.dumps(result, indent=2)+'\n')
        print(json.dumps(result))


if __name__ == '__main__':
    main()
