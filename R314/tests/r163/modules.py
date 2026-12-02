#!/usr/bin/env python3
"""Fresh R163 native-copy and resolver parity controls (no timing claims)."""
from pathlib import Path
import hashlib, json, os, random, shutil, subprocess, tempfile
R = Path(__file__).resolve().parents[2]
B = Path(os.environ.get('KRU_R162_BASELINE', R.parent/'Kru-R162-Baseline'))
H = R/'compiler/prebuilt/kru-modules163.elf'
counts = dict(new_modules=0,direct=0, stdlib=0, stdlib_direct_copy=0, stdlib_direct_fallback=0, seeded=0, integration=0, integrity=0)
field_modules = {'math::real160::power', 'math::real160::trig'}

def run(root, inp, out):
    old = root == B
    script = (B/'tools/modules/resolve.sh') if old and (B/'tools/modules/resolve.sh').exists() else (R/'tests/r163/baseline/resolve162.sh') if old else root/'tools/modules/resolve.sh'
    runtime_root = R if old else root
    p = subprocess.run(['bash', '-c', 'root=$1; source "$2"; kru_resolve_source "$3" "$4"', '_', str(runtime_root),str(script),str(inp),str(out)],capture_output=True)
    return p.returncode, out.read_bytes() if out.exists() else None, p.stderr

def parity(inp, d, label):
    a, b = run(R, inp, d/'new.out'), run(B, inp, d/'old.out')
    assert a == b, (label, a[0],b[0],a[1],b[1],a[2],b[2])
    return a

with tempfile.TemporaryDirectory(prefix='kru-modules163-') as tmp:
    d=Path(tmp); (d/'libs').mkdir(); inp=d/'main.kru'; mod=d/'libs/pkg.kru'
    direct=[
      ('library','pkg',b'fn pkg::f() {}',0),
      ('library','pkg::sub',b'fn pkg::sub() {}',0),
      ('library','pkg',b'fn pkg() {}',2),
      ('library','pkg',b'fn other::f() {}',2),
      ('library','pkg',b'fn pkg2::f() {}',2),
      ('library','pkg',b'pub\tfn\tpkg::f() {}\r\n// a.b \\x\r\n',0),
      ('library','pkg',b'fn pkg::f() {}\n// self::f',2),
      ('library','pkg',b'fn pkg::f() {}\n\x00',2),
      ('library','pkg',b'fn pkg::f() { pkg.f(); }',2),
      ('library','pkg',b'use other;\nfn pkg::f() {}',2),
      ('library','pkg',b' \vuse\tbad',2),
      ('standard','pkg',b'fn unqualified() {}',0),
      ('legacy','pkg',b'fn foreign::unqualified() {}',0),
      ('library','pkg',b'',0),
      ('root','pkg',b'fn pkg::f() {}',2),
    ]
    for kind,ns,data,status in direct:
        mod.write_bytes(data)
        p=subprocess.run([str(H),str(mod),kind,ns],capture_output=True)
        expected=data+(b'\n' if data and not data.endswith(b'\n') else b'') if status==0 else b''
        assert (p.returncode,p.stdout)==(status,expected),(kind,ns,data,p.returncode,p.stdout)
        counts['direct']+=1
    legacy_modules=set((R/'tests/r163/baseline/stdlib163.txt').read_text().splitlines())
    for f in sorted((R/'stdlib').rglob('*.kru')):
        if f.relative_to(R/'stdlib').as_posix() not in legacy_modules:
            counts['new_modules']+=1
            continue
        ns='::'.join(f.relative_to(R/'stdlib').with_suffix('').parts)
        inp.write_text('use std::'+ns+';\nfn main() { ret 0; }\n')
        if ns in field_modules:
            # R162 predates aggregate field syntax and rewrites member dots
            # into namespace separators. Check these modules against the
            # field-aware production resolver instead.
            resolved = run(R, inp, d/'new.out')
            native = subprocess.run([R/'compiler/prebuilt/kru-resolver165.elf', R, inp], capture_output=True, timeout=10)
            assert resolved == (0, native.stdout, b'') and native.returncode == 0, (ns, native.stderr)
        else:
            resolved=parity(inp,d,ns)
        counts['stdlib']+=1
        p=subprocess.run([str(H),str(f),'standard',ns],capture_output=True)
        assert p.returncode in (0,2), (ns,p.returncode)
        if p.returncode==0:
            assert p.stdout+b'fn main() { ret 0; }\n'==resolved[1],ns
            counts['stdlib_direct_copy']+=1
        else:
            assert p.stdout==b'',ns
            counts['stdlib_direct_fallback']+=1
    rng=random.Random(163)
    for i in range(160):
        ns=rng.choice(['pkg','pkg::sub'])
        ident=rng.choice([ns+'::f',ns, 'other::f','f',ns+'2::f'])
        ws=rng.choice([' ', '\t','\v','\f','\r'])
        body=rng.choice(['ret 7;', 'self::f();','pkg.f();','ret 2.3;'])
        line=ws+rng.choice(['fn','pub'+ws+'fn'])+ws+ident+'() { '+body+' }'
        tail=rng.choice(['// harmless \\x.a','// self::f','use other;', '', '\x00'])
        eol=rng.choice(['\n','\r\n'])
        data=(('// padding '+('x'*80)+eol)*20+line+eol+tail+rng.choice(['',eol])).encode()
        target=d/'libs/pkg.kru'
        if ns=='pkg::sub':
            (d/'libs/pkg').mkdir(exist_ok=True);target=d/'libs/pkg/sub.kru'
        target.write_bytes(data)
        inp.write_text('use '+ns+';\nfn main() { ret 0; }\n')
        parity(inp,d,'seed '+str(i));counts['seeded']+=1
    # Resolver controls exercise untouched lowering, alias scope, deduplication,
    # namespace validation, folder ordering, cycles, cap and unsafe paths.
    shutil.rmtree(d/'libs');(d/'libs/pkg').mkdir(parents=True)
    (d/'libs/pkg/mod.kru').write_text('fn f() { ret 7; }\n')
    (d/'libs/pkg/sub.kru').write_text('fn g() { ret 2; }\n')
    cases=[
      'use pkg as p;\nuse p::sub as q;\nfn main(){ p.f(); q.g(); }\n',
      'use pkg as p;\nuse pkg::sub as q;\nfn main(){ q(); p::f(); }\n',
      'use pkg;\nuse pkg;\nfn main(){ret 0;}\n',
      'use pkg as p;\nuse pkg as p;\n',
      'use pkg as ret;\n',
      'use pkg as p;\nfn p(){ret 0;}\n',
      'use pkg::sub;\n// self::remains at root\n',
      'use pkg::../../escape;\n',
    ]
    for text in cases:
        inp.write_text(text);parity(inp,d,text);counts['integration']+=1
    (d/'libs/pkg/mod.kru').write_text('use pkg::sub as p;\nfn f(){p.g();}\n')
    (d/'libs/pkg/sub.kru').write_text('fn g(){ret 2;}\n')
    inp.write_text('use pkg as p;\nfn main(){p.f();}\n');parity(inp,d,'alias scope');counts['integration']+=1
    (d/'libs/pkg/sub.kru').write_text('use pkg;\n')
    parity(inp,d,'cycle');counts['integration']+=1
    (d/'libs/pkg.kru').write_text('fn pkg::f(){}\n')
    parity(inp,d,'ambiguous');counts['integration']+=1
    (d/'libs/pkg.kru').unlink();(d/'libs/pkg/sub.kru').unlink();(d/'libs/pkg/sub.kru').symlink_to('mod.kru')
    inp.write_text('use pkg::sub;\n');parity(inp,d,'symlink');counts['integration']+=1
    shutil.rmtree(d/'libs');(d/'libs/pkg').mkdir(parents=True)
    for i in range(256): (d/f'libs/pkg/f{i:03}.kru').write_text('fn f(){ret 0;}\n')
    inp.write_text('use pkg;\n');parity(inp,d,'256 module cap');counts['integration']+=1
    # Integrity fixtures use a private miniature checkout to avoid modifying R.
    clone=d/'checkout';(clone/'tools/modules').mkdir(parents=True);(clone/'compiler/prebuilt').mkdir(parents=True);(clone/'compiler/modules163').mkdir(parents=True)
    shutil.copy2(R/'tools/modules/resolve.sh',clone/'tools/modules/resolve.sh')
    shutil.copy2(R/'compiler/modules163/pins.sh',clone/'compiler/modules163/pins.sh')
    helper=clone/'compiler/prebuilt/kru-modules163.elf'
    shutil.rmtree(d/'libs');(d/'libs').mkdir();mod=d/'libs/pkg.kru'
    mod.write_text('//'+('x'*1600)+'\nfn pkg::f(){}\n');inp.write_text('use pkg;\n')
    expected=run(B,inp,d/'old.out')
    for mode in ['missing','valid','corrupt','symlink','notexec']:
        if helper.exists() or helper.is_symlink():helper.unlink()
        if mode!='missing':
            if mode=='symlink':helper.symlink_to(H)
            else:
                shutil.copy2(H,helper)
                if mode=='corrupt':helper.write_bytes(helper.read_bytes()+b'!')
                if mode=='notexec':helper.chmod(0o644)
        result=run(clone,inp,d/'new.out')
        if mode in ['valid','missing']:assert result==expected,(mode,result,expected)
        else:assert result[0]==3 and result[1] is None,(mode,result)
        counts['integrity']+=1
    # Corrupt helper must be unobserved by tiny imports and import-free roots.
    helper.unlink();helper.write_bytes(b'bad');helper.chmod(0o755)
    for root_text,module_text in [('use pkg;\n','fn f(){}\n'),('fn main(){}','fn pkg::f(){}\n'+'//x\n'*900)]:
        inp.write_text(root_text);mod.write_text(module_text)
        assert run(clone,inp,d/'new.out')==run(B,inp,d/'old.out')
        counts['integrity']+=1
    # Two selected modules still hash the pinned executable only once.
    helper.unlink();shutil.copy2(H,helper)
    mod.write_text('//'+('x'*1600)+'\nfn pkg::f(){}\n')
    (d/'libs/other.kru').write_text('//'+('x'*1600)+'\nfn other::f(){}\n')
    inp.write_text('use pkg;\nuse other;\n')
    wrappers=d/'wrappers';wrappers.mkdir();counter=d/'hash-count'
    real_hash=shutil.which('sha256sum')
    (wrappers/'sha256sum').write_text('#!/bin/bash\nprintf "call\\n" >> "$KRU_HASH_COUNT"\nexec '+real_hash+' "$@"\n')
    (wrappers/'sha256sum').chmod(0o755)
    old_path=os.environ['PATH'];os.environ['PATH']=str(wrappers)+':'+old_path
    os.environ['KRU_HASH_COUNT']=str(counter)
    try: result=run(clone,inp,d/'new.out')
    finally: os.environ['PATH']=old_path;del os.environ['KRU_HASH_COUNT']
    assert result[0]==0 and counter.read_text()=='call\n',(result,counter.read_text())
    counts['integrity']+=1
    # A pinned fixture simulates a native fatal error after a partial write;
    # the resolver must remove output, preserve exit 3 and avoid Bash fallback.
    helper.write_bytes(b'#!/bin/bash\nprintf partial\nexit 3\n');helper.chmod(0o755)
    fixture_digest=hashlib.sha256(helper.read_bytes()).hexdigest()
    (clone/'compiler/modules163/pins.sh').write_text('modules163_digest='+fixture_digest+'\n')
    failed=run(clone,inp,d/'new.out')
    assert failed[0]==3 and failed[1] is None,failed
    counts['integrity']+=1
    # Read errors and writes fail with fatal status 3, never a fallback.
    p=subprocess.run([str(H),str(d/'missing'),'library','pkg'],capture_output=True)
    assert p.returncode==3 and p.stdout==b'';counts['direct']+=1
    mod.write_bytes(b'fn pkg::f(){}\n')
    with open('/dev/full','wb') as sink:
        p=subprocess.run([str(H),str(mod),'library','pkg'],stdout=sink,stderr=subprocess.PIPE)
    assert p.returncode==3;counts['direct']+=1
    pipe_read,pipe_write=os.pipe();os.close(pipe_read)
    try: p=subprocess.run([str(H),str(mod),'library','pkg'],stdout=pipe_write)
    finally: os.close(pipe_write)
    assert p.returncode==3;counts['direct']+=1
result={'result':'PASS','counts':counts,'helper_bytes':H.stat().st_size,'helper_sha256':hashlib.sha256(H.read_bytes()).hexdigest(),'baseline':'frozen R162 resolver applied to current legacy standard-library modules; R164 modules have separate mathematical gates','seed':163}
print(json.dumps(result,indent=2))
