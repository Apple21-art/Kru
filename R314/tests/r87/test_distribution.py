#!/usr/bin/env python3
"""Development-only adversarial audit of R87 portable-footprint distributions."""
from __future__ import annotations
import hashlib, json, os, shutil, subprocess, sys, tarfile, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools/development'))
from slim_release import create
from resource_audit import run

def run_cmd(command, cwd, expected=0, env=None):
    p=subprocess.run(command,cwd=cwd, env=env,capture_output=True,text=True)
    if expected == 0 and p.returncode != 0:
        raise AssertionError(f'command failed: {command}: {p.stderr[:500]}')
    if expected != 0 and p.returncode != expected:
        raise AssertionError(f'expected exit {expected}, got {p.returncode}: {command}: {p.stderr[:500]}')
    return p

def main():
    fixture=ROOT/'examples/showcase/01_mixed_integers.kru'
    with tempfile.TemporaryDirectory(prefix='kru-r87-verify-') as tmp:
        tmp=Path(tmp)
        poison=tmp/'nohost';poison.mkdir()
        for name in ('gcc','clang','cc','as','ld','python3','python','make'):
            f=poison/name
            f.write_text('#!/bin/sh\nexit 97\n')
            f.chmod(0o755)
        env=os.environ.copy();env['PATH']=str(poison) + ':'+env.get('PATH','')
        for profile,limit,modes in [('direct',480000,('fast-build',)),('linked',680000,('fast-build','build','object'))]:
            d1=tmp/(profile+'-one');d2=tmp/(profile+'-two')
            arc1=tmp/(profile+'-one.tar.gz');arc2=tmp/(profile+'-two.tar.gz')
            manifest=create(profile,d1,arc1,limit)
            create(profile,d2,arc2,limit)
            assert arc1.read_bytes() == arc2.read_bytes(), 'nonreproducible compressed archive'
            assert len(manifest['files']) == (5 if profile=='direct' else 11)
            unpack=tmp/(profile+'-extract');unpack.mkdir()
            with tarfile.open(arc1,'r:gz') as archive:
                for member in archive.getmembers():
                    assert member.name.startswith('kru-slim/') and '..' not in member.name
                archive.extractall(unpack,filter='data')
            install=unpack/'kru-slim'
            for entry in manifest['files']:
                data=(install/entry['path']).read_bytes()
                assert hashlib.sha256(data).hexdigest()==entry['sha256']
            for mode in modes:
                cmd=[str(install/'kru'),mode,str(fixture),str(tmp/(profile+'-'+mode))]
                run_cmd(cmd,install,env=env)
                if mode=='object':
                    assert (tmp/(profile+'-'+mode)).read_bytes()[:4]==b'\x7fELF'
                else:
                    run_cmd([str(tmp/(profile+'-'+mode))],tmp,env=env)
                    reference=tmp/('reference-'+mode)
                    run_cmd([str(ROOT/'kru'),mode,str(fixture),str(reference)],ROOT,env=env)
                    assert reference.read_bytes()==(tmp/(profile+'-'+mode)).read_bytes(), 'changed production codegen'
            # Pinned compiler images MUST fail closed when changed.
            victim=install/'compiler/prebuilt/kru-fused74.elf'
            original=victim.read_bytes()
            victim.write_bytes(original[:500]+bytes([original[500]^1])+original[501:])
            run_cmd([str(install/'kru'),'fast-build',str(fixture),str(tmp/'bad')],install,expected=78,env=env)
            victim.write_bytes(original);victim.chmod(0o755)
            # Bundles are also pinned, including ones not interpreted in fast mode.
            victim=install/'compiler/ssa/ssa37.bundle.hex'
            original=victim.read_bytes()
            victim.write_bytes(original+b'\n')
            run_cmd([str(install/'kru'),'fast-build',str(fixture),str(tmp/'bad2')],install,expected=78,env=env)
            victim.write_bytes(original)
            audit=run(install,fixture,['fast-build'],3,max_core_bytes=limit,max_rss_kib=8192,max_output_bytes=8192)
            assert audit['measurements']['fast-build']['max_compiler_rss_kib'] < 8192
            print(f'PASS {profile}: deterministic archive, pins, no-host build, byte parity, footprint', flush=True)
        try:
            create('direct',tmp/'overbudget',None,max_bytes=1000)
        except ValueError as e:
            assert 'budget' in str(e)
        else:
            raise AssertionError('overbudget release incorrectly accepted')
        print('R87 development distribution/adversarial tests passed',flush=True)
if __name__=='__main__':
    main()
