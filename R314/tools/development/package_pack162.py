#!/usr/bin/env python3
"""Deterministic focused runtime and R161 source-overlay/evidence archives."""
from pathlib import Path
from zipfile import ZipFile,ZipInfo,ZIP_DEFLATED
import hashlib,json,stat
R=Path(__file__).resolve().parents[2];O=R.parents[1]/'deliverables';O.mkdir(exist_ok=True)
sha=lambda b:hashlib.sha256(b).hexdigest()
def archive(name,prefix,items):
    items=dict(items)
    manifest=''.join(sha(b)+'  '+n+'\n' for n,(b,m) in sorted(items.items()))
    items['SHA256SUMS']=(manifest.encode(),0o644)
    path=O/name
    with ZipFile(path,'w',ZIP_DEFLATED,compresslevel=9) as z:
        for n,(b,mode) in sorted(items.items()):
            i=ZipInfo(prefix+'/'+n,(2026,11,9,1,0,0));i.create_system=3;i.external_attr=(stat.S_IFREG|mode)<<16
            z.writestr(i,b,compress_type=ZIP_DEFLATED,compresslevel=9)
    with ZipFile(path) as z:
        assert z.testzip() is None
        for line in manifest.splitlines():
            h,n=line.split(None,1);assert sha(z.read(prefix+'/'+n))==h
    return dict(filename=name,bytes=path.stat().st_size,sha256=sha(path.read_bytes()),files=len(items))
runtime={}
for n in ['loader.elf','math162.kpack','FUNCTIONS.tsv']:
    p=R/'runtime/pack162'/n;runtime[n]=(p.read_bytes(),0o755 if n.endswith('.elf') else 0o644)
for src,target in [('docs/pack162-README.md','README.md'),('docs/pack162-report.md','REPORT.md'),('docs/math160-real.md','docs/math160-real.md'),('docs/math160-discrete.md','docs/math160-discrete.md')]:runtime[target]=((R/src).read_bytes(),0o644)
overlay={}
patterns=['compiler/pack162/*','compiler/native_driver/sha256.S','runtime/pack162/*','tests/pack162/*',
          'tools/development/build_pack162.py','tools/development/build_loader162.py','tools/development/package_pack162.py',
          'docs/pack162-*.md','docs/superpowers/specs/2026-11-09-demand-pack.md','docs/superpowers/plans/2026-11-09-demand-pack.md',
          'evidence/r162/pack/**/*','evidence/r162/loader/*','evidence/r162/pack-review/*','evidence/r162/profile-initial.json']
for pattern in patterns:
    for p in R.glob(pattern):
        if p.is_file() and '__pycache__' not in p.parts and p.suffix!='.pyc':overlay[p.relative_to(R).as_posix()]=(p.read_bytes(),p.stat().st_mode&0o777)
overlay['README-PACK162.md']=('''# R162 demand-pack source and evidence overlay

Apply these folders to a copy of the verified R161 Working Kit. This overlay
does not change the compiler or numeric kernels. Prebuilt runtime is under
runtime/pack162; only loader.elf and math162.kpack are needed for operation.
See docs/pack162-README.md, pack162-report.md and pack162-loader.md.

Developer replay (Python standard library and GNU as/ld):

```sh
python3 tools/development/build_pack162.py
python3 tools/development/build_loader162.py
python3 tests/pack162/test_pack.py
python3 tests/pack162/audit_io.py
mkdir -p build/pack162-loader
as --64 -I "$PWD" -o build/pack162-loader/loader.o compiler/pack162/loader.S
ld -o build/pack162-loader/loader.elf build/pack162-loader/loader.o
python3 evidence/r162/pack-review/replay.py
python3 tests/pack162/benchmark.py --trials 51
```

Build commands are offline origination/review only. The normal runtime calls no
Python, assembler, linker, host compiler or C runtime. The 51-trial benchmark
uses warm files and fresh processes; it is not a cold-storage/kernel comparison.
Old timed-wait polling samples and isolated A/B evidence remain included.

R161 baseline archive SHA256:
053645e833caa9433c7fbee34969ea6994f17c73e013a4a65fad6e182df076e5
https://chatgpt.com/library?file_id=libfile_c3dae61d8c648191937b570c4a1a8936&account_id=personal

This is the requested prototype, not a completed broad R162 math release.
Inverse/complex mathematics and scientific-object section support are still
pending after the user's demand-loading priority change.
'''.encode(),0o644)
rows=[archive('Kru-R162-Demand-Pack.zip','Kru-R162-Demand-Pack',runtime),
      archive('Kru-R162-Source-and-Evidence.zip','Kru-R162-Source-and-Evidence',overlay)]
(O/'R162-Pack-Archives.json').write_text(json.dumps(rows,indent=2)+'\n')
print(json.dumps(rows))
