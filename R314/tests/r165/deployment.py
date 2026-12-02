#!/usr/bin/env python3
"""Deterministic R165 deployment and installed-production parity controls."""
from pathlib import Path
import hashlib, importlib.util, json, os, stat, subprocess as S, tempfile

R = Path(__file__).resolve().parents[2]
sha = lambda b: hashlib.sha256(b).hexdigest()


def module(name):
    sp = importlib.util.spec_from_file_location(name, R/'tools/development'/(name+'.py'))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m




def main():
    deploy, qualify = module('deploy165'), module('qualify165')
    with tempfile.TemporaryDirectory(prefix='deploy165-') as td:
        d = Path(td)
        run = qualify.ObservedRunner((R, d), d/'production', R/'docs/evidence/r165/deployment-exec', 'deployment')
        run(['/bin/bash', '-c', 'exit 0'], expected_success=False, expected_denials=1)
        a, b, z1, z2 = d/'one', d/'two', d/'one.zip', d/'two.zip'
        manifest = deploy.create(a, z1)
        deploy.create(b, z2)
        assert z1.read_bytes() == z2.read_bytes(), 'non-deterministic archive'
        assert manifest['release'] == 'R165'
        for row in manifest['files']:
            p = a/row['path']
            assert sha(p.read_bytes()) == row['sha256'] and stat.S_IMODE(p.stat().st_mode) == row['mode']
        fresh, covered = qualify.extract(z1, d/'extracted')
        assert covered == len(manifest['files'])+2  # README and deployment inventory.
        names = {row['path'] for row in manifest['files']}
        assert 'runtime/pack164/provider.kru' in names
        assert {'compiler/prebuilt/kru-resolver165.elf', 'compiler/native_driver/support165.json',
                'compiler/native_driver/native165.pins'} <= names
        assert not any(name.endswith('.sh') or name.startswith('tools/') or 'modules163' in name or 'modules165' in name for name in names)
        assert not any(p.suffix == '.sh' or p.read_bytes().startswith(b'#!') for p in fresh.rglob('*') if p.is_file())
        assert deploy.inventory(fresh)['files'] == manifest['files']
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
        helper = a/'compiler/prebuilt/kru-resolver165.elf'
        helper_bytes = helper.read_bytes()
        for control in ['missing', 'corrupt', 'not-executable']:
            if helper.exists():
                helper.unlink()
            if control != 'missing':
                helper.write_bytes(helper_bytes+(b'!' if control == 'corrupt' else b''))
                helper.chmod(0o644 if control == 'not-executable' else 0o755)
            rejected, rejected_zip = d/('rejected-'+control), d/('rejected-'+control+'.zip')
            try:
                deploy.create(rejected, rejected_zip, a)
            except (ValueError, OSError):
                pass
            else:
                raise AssertionError('bad native resolver deployment accepted: '+control)
            assert not rejected.exists() and not rejected_zip.exists(), control
        helper.write_bytes(helper_bytes); helper.chmod(0o755)
        victim = a/'compiler/frontend/source37.bundle.hex'
        victim.write_bytes(victim.read_bytes()+b'\n')
        try:
            deploy.inventory(a)
        except ValueError:
            pass
        else:
            raise AssertionError('corrupted deployment accepted')
        sp = importlib.util.spec_from_file_location('r165_baseline', R/'tests/r165/baseline.py')
        baseline = importlib.util.module_from_spec(sp); sp.loader.exec_module(baseline)
        baseline.R = d/'fallback-candidate'; baseline.R.mkdir()
        supplied = os.environ.pop('KRU_R164_BASELINE', None)
        try:
            required = ('tools/modules/resolve.sh', 'stdlib/math/cx164.kru')
            frozen = baseline.baseline_root(required)
            cache = frozen/'build/bootstrap/generated'; cache.parent.mkdir(parents=True); cache.write_bytes(b'generated')
            cache = frozen/'tests/__pycache__/generated.pyc'; cache.parent.mkdir(parents=True); cache.write_bytes(b'generated')
            assert baseline.baseline_root(required) == frozen, 'baseline not reusable after generated cache'
            victim = frozen/required[1]; data, mode = victim.read_bytes(), stat.S_IMODE(victim.stat().st_mode)
            for control in ['bytes', 'mode']:
                victim.write_bytes(data+(b'!' if control == 'bytes' else b''))
                victim.chmod(mode ^ 0o111 if control == 'mode' else mode)
                try:
                    baseline.baseline_root(required)
                except ValueError:
                    pass
                else:
                    raise AssertionError('bad baseline accepted: '+control)
                victim.write_bytes(data); victim.chmod(mode)
            assert baseline.baseline_root(required) == frozen
        finally:
            if supplied is not None:
                os.environ['KRU_R164_BASELINE'] = supplied
        result = dict(status='PASS', release='R165', content_bytes=manifest['content_bytes'], files=len(manifest['files']),
                      archive_bytes=z1.stat().st_size, archive_sha256=sha(z1.read_bytes()),
                      production=gates, installed_reference_parity=parity, observed_commands=run.rows,
                      production_exec_events=sum(row['exec_events'] for row in run.rows[1:]),
                      production_exec_denials=sum(row['denied'] for row in run.rows[1:]),
                      shell_negative_control_denials=run.rows[0]['denied'],
                      checks=['deterministic ZIP bytes/modes', 'CRC and full SHA256 manifest coverage',
                              'bootstrap fixed point', 'source/import/build/object/typed parity',
                              'all15 pinned runtime objects and aliases', 'new complex/number APIs',
                              'native numeric paths', 'current all67 source and pack execute/emit',
                              'PATH=/nonexistent plus actual ELF-only exec observer', 'shell negative control rejected',
                              'zero shell files or shell wrappers in Daily', 'native imports/resolver/compiler/IR/runtime',
                              'all shipped native images and corrupt bootstrap caches repaired',
                              'resolver/source/witness tamper fail atomic',
                              'missing/corrupt/nonexecutable resolver publication rejected',
                              'exact R164 fixture SHA/CRC/manifest/modes and repeat-use generated caches',
                              'R164 fixture byte/mode tampering rejected'])
        evidence = R/'docs/evidence/r165/deployment.json'
        evidence.parent.mkdir(parents=True, exist_ok=True)
        evidence.write_text(json.dumps(result, indent=2)+'\n')
        print(json.dumps(result))


if __name__ == '__main__':
    main()
