#!/usr/bin/env python3
"""Independent native module vs immutable R162 Bash oracle, no production edits."""
from pathlib import Path
import hashlib,json,os,random,shutil,subprocess,tempfile
R=Path(__file__).resolve().parents[4];BASE=R.parent/'Kru-R162-Baseline';OUT=Path(__file__).resolve().parent
HELPER=R/'compiler/prebuilt/kru-modules163.elf'
pad=b'//'+b'p'*1600+b'\n'
runner='root=$1; source "$2"; kru_resolve_source "$3" "$4"'

def resolve(root,script,main,out):
    p=subprocess.run(['bash','-c',runner,'review',str(root),str(script),str(main),str(out)],capture_output=True,timeout=10)
    return p.returncode,out.read_bytes() if out.exists() else None,p.stderr

fixtures={
 'qualified':b'pub fn pkg::f() { ret 2; }\n',
 'unqualified':b'pub fn f() { ret 2; }\n',
 'exact-unqualified':b'fn pkg() { ret 2; }\n',
 'exact-qualified-leaf':b'fn pkg::leaf() { ret 2; }\n',
 'nested-namespace':b'fn pkg::sub::f() { ret 2; }\n',
 'forbidden':b'fn foreign::f() { ret 2; }\n',
 'prefix-spoof':b'fn pkg2::f() { ret 2; }\n',
 'incomplete-colons':b'fn pkg:::f() { ret 2; }\n',
 'self-code':b'fn pkg::f() { ret self::g(); }\n',
 'self-comment':b'fn pkg::f() { ret 2; } // self::hi\n',
 'dot-code':b'fn pkg::f() { ret pkg.g(); }\n',
 'dot-comment':b'fn pkg::f() { ret 2; } // pkg.g()\n',
 'use-import':b'use math::int::max;\nfn pkg::f() { ret 2; }\n',
 'use-malformed':b'use 7;\nfn pkg::f() { ret 2; }\n',
 'use-at-EOF':b'use ',
 'CRLF':b'\r\n\tpub\vfn\fpkg::f() { ret 2; }\r\n',
 'final-no-LF':b'fn pkg::f() { ret 2; }',
 'blank-final-no-LF':b'\t\r',
 'NUL-late':b'fn pkg::f() { ret 2; }\x00\n',
 'NUL-early':b'\x00fn pkg::f() { ret 2; }\n',
 'empty':b'',
 'line-leading-comments':b'// fn elsewhere::f()\n// use bad;\n',
 'unicode':b'// \xc3\xa9\nfn pkg::f() { ret 2; }\n',
}
results=[]; helper_copied=0
with tempfile.TemporaryDirectory(prefix='review-r163-modules-') as temp:
    T=Path(temp);(T/'libs').mkdir(); main=T/'main.kru';out=T/'resolved.kru';leaf=T/'libs/pkg.kru'
    for name,data in fixtures.items():
        ns='pkg::leaf' if name=='exact-qualified-leaf' else 'pkg'
        if ns=='pkg::leaf':
            (T/'libs/pkg').mkdir(exist_ok=True);leaf=T/'libs/pkg/leaf.kru'
        else:leaf=T/'libs/pkg.kru'
        main.write_text(f'use {ns};\nfn main() {{ ret 0; }}\n')
        for size in ('small','large'):
            payload=(pad if size=='large' else b'')+data
            if name=='NUL-early' and size=='large':payload=data+pad
            leaf.write_bytes(payload)
            ref=resolve(BASE,BASE/'tools/modules/resolve.sh',main,out)
            got=resolve(R,R/'tools/modules/resolve.sh',main,out)
            assert ref[:2]==got[:2],(name,size,ref,got)
            p=subprocess.run([str(HELPER),str(leaf),'library',ns],capture_output=True,timeout=10)
            assert p.returncode in (0,2),(name,p.returncode,p.stderr)
            if p.returncode==0:
                helper_copied+=1
                assert ref[0]==0 and ref[1]==p.stdout+b'fn main() { ret 0; }\n',(name,size,ref,p.stdout)
            else:assert not p.stdout,(name,'fallback emitted output')
            results.append({'name':name,'size':size,'resolver_status':got[0],'helper_status':p.returncode})
    # Vary C-locale whitespace/declaration spelling independently of maintained tests.
    rng=random.Random(0x163b)
    for i in range(128):
        ws=lambda: bytes(rng.choice([9,11,12,13,32]) for _ in range(rng.randrange(1,5)))
        ns='pkg'; ident=rng.choice([b'pkg::f',b'pkg',b'f',b'pkg2::f',b'pkg::',b'pkg::f:g',b'else::x'])
        data=pad+ws()+(b'pub'+ws() if rng.randrange(2) else b'')+b'fn'+ws()+ident+ws()+b'(){ret 1;}'+rng.choice([b'',b'\n',b'// hi.dot\r\n'])
        leaf=T/'libs/pkg.kru';leaf.write_bytes(data);main.write_text('use pkg;\nfn main(){ret 0;}\n')
        ref=resolve(BASE,BASE/'tools/modules/resolve.sh',main,out);got=resolve(R,R/'tools/modules/resolve.sh',main,out)
        assert ref[:2]==got[:2],(i,data,ref,got)
    # Exact gate bounds and lazy verification: shim records helper hashes.
    shim=T/'bin';shim.mkdir();hashlog=T/'hash-count'
    (shim/'sha256sum').write_text('#!/bin/bash\nprintf "hash\\n" >> "$REVIEW_HASHLOG"\nexec /usr/bin/sha256sum "$@"\n');(shim/'sha256sum').chmod(0o755)
    env=os.environ.copy();env['PATH']=str(shim)+':'+env['PATH'];env['REVIEW_HASHLOG']=str(hashlog)
    gate=[]
    for length in (1535,1536,1537):
        (T/'libs/pkg.kru').write_bytes(b'//'+b'p'*(length-3)+b'\n');main.write_text('use pkg;\nfn main(){ret 0;}\n')
        if hashlog.exists():hashlog.unlink()
        p=subprocess.run(['bash','-c',runner,'review',str(R),str(R/'tools/modules/resolve.sh'),str(main),str(out)],env=env,capture_output=True,timeout=10)
        assert p.returncode==0,(length,p.stderr)
        n=len(hashlog.read_text().splitlines()) if hashlog.exists() else 0
        assert n==(length>=1536),(length,n)
        gate.append([length,n])
    (T/'libs/pkg.kru').write_bytes(pad);(T/'libs/other.kru').write_bytes(pad);main.write_text('use pkg;\nuse other;\nfn main(){ret 0;}\n');hashlog.unlink()
    p=subprocess.run(['bash','-c',runner,'review',str(R),str(R/'tools/modules/resolve.sh'),str(main),str(out)],env=env,capture_output=True,timeout=10)
    assert p.returncode==0 and len(hashlog.read_text().splitlines())==1,'helper is not verified once'
report={'helper_sha256':hashlib.sha256(HELPER.read_bytes()).hexdigest(),'helper_bytes':HELPER.stat().st_size,'fixture_results':results,'helper_copied_fixture_count':helper_copied,'C_whitespace_namespace_randomized_resolver_parity':128,'prefix_gate_input_bytes_and_sha256sum_calls':gate,'two_eligible_imports_sha256sum_calls':1}
(OUT/'module-results.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps({k:v for k,v in report.items() if k!='fixture_results'},sort_keys=True))
