#!/usr/bin/env python3
"""Native complete-resolver parity/security tests; Bash is a developer oracle only."""
from pathlib import Path
from baseline import baseline_root
import hashlib, json, os, shutil, subprocess, tempfile

R = Path(__file__).resolve().parents[2]
B = baseline_root(required=('tools/modules/resolve.sh',))
H = R/'compiler/prebuilt/kru-resolver165.elf'
counts = {}

def native(inp, root=R):
    p = subprocess.run([str(H),str(root),str(inp)],capture_output=True,env={'PATH':'/nonexistent'})
    return p.returncode,p.stdout

def oracle(inp, out):
    out.unlink(missing_ok=True)
    p = subprocess.run(['/bin/bash','-c','root=$1; source "$2"; kru_resolve_source "$3" "$4"',
        '_',str(R),str(B/'tools/modules/resolve.sh'),str(inp),str(out)],capture_output=True)
    return p.returncode,out.read_bytes() if out.exists() else b''

def case(inp, out, label, expected=None):
    a = native(inp)
    b = oracle(inp,out) if expected is None else expected
    # Frozen resolver historically folds nested path errors into status2.
    assert a == b or (a[0]==3 and b[0]==2 and a[1]==b[1]==b''), (label,a,b)
    if a[0]: assert not a[1], (label,'partial stdout',a)
    counts[label.split(':')[0]]=counts.get(label.split(':')[0],0)+1
    return a

with tempfile.TemporaryDirectory(prefix='kru-native-resolver165-') as tmp:
    d=Path(tmp); libs=d/'libs';libs.mkdir(); inp=d/'main.kru';out=d/'oracle.out'
    def put(name,data):
        p=d/name;p.parent.mkdir(parents=True,exist_ok=True)
        p.write_bytes(data.encode() if isinstance(data,str) else data)
    for i,data in enumerate([b'',b'fn main(){}',b' \t// comment no LF',b'// a.b( self::x\r\n',b'fn main(){x.y();}',b'use\nfn main(){x.y();}']):
        put('main.kru',data);case(inp,out,f'noimport:{i}')
    put('libs/pkg.kru','fn f(){ ret 7; }\n')
    put('libs/pkg','unrelated extensionless regular file')
    put('main.kru','use pkg;\n');case(inp,out,'path:extensionless')
    (libs/'pkg').unlink()
    for i,text in enumerate([
        'use pkg;\nfn main(){pkg.f();}\n',
        'use pkg as p;\nfn main(){p.f();p::f();p ( );} //p.f() p::f()\n',
        'use pkg;\nuse pkg;\nfn main(){v.x; pkg.f(); pkg.more.deep();}\n',
        'use pkg as p;\nfn p(){}\n',
        'use pkg as p;\nuse pkg as p;\n',
        'use pkg as self;\n',
        'use pkg::;\n',
        'use pkg ::: nope;\n',
        'use pkg; // import comment\nfn main(){}',
        'use pkg as p;\nfn main(){ xp::f();other::p::f();_p::f(); p::f(); p2(); }\n',
        'use pkg as p;\nfn main(){v.x;v.x.y;p.f;v.p.f();p::f();}\n',
    ]):
        put('main.kru',text);case(inp,out,f'alias:{i}')
    put('libs/pkg.kru','use other as p;\nfn f(){p.f();self::f();}\n// self::f() a.b()\n')
    put('libs/other.kru','fn f(){ret 3;}\n')
    put('main.kru','use pkg as p;\nfn main(){p.f();}\n');case(inp,out,'scope:isolated')
    put('libs/pkg.kru','fn other::f(){}\n');case(inp,out,'namespace:foreign')
    put('libs/pkg.kru','fn pkg::f(){}\n');case(inp,out,'namespace:own')
    put('libs/pkg.kru','fn pkg(){}\n');case(inp,out,'namespace:bare')
    put('libs/pkg.kru','fn pkg2::f(){}\n');case(inp,out,'namespace:suffix')
    put('libs/pkg.kru','fn f(){}\nfn g(){}\n');case(inp,out,'alias:multifunction')
    (libs/'pkg.kru').unlink();put('libs/pkg/mod.kru','fn f(){}\n')
    put('libs/pkg/sub.kru','fn g(){}\n')
    put('main.kru','use pkg as p;\nuse p::sub as q;\nfn main(){p.f();q();q.g();}\n');case(inp,out,'alias:nested')
    put('main.kru','use pkg::sub as pkg;\nfn main(){pkg.g();pkg();pkg::g();}\n');case(inp,out,'alias:selfprefix')
    put('libs/pkg.kru','fn f(){}\n');case(inp,out,'path:ambiguous')
    (libs/'pkg.kru').unlink();(libs/'pkg/mod.kru').unlink()
    put('libs/pkg/Z.kru','fn z(){}\n');put('libs/pkg/a.kru','fn a(){}\n');put('libs/pkg/_x.kru','fn x(){}\n')
    put('main.kru','use pkg;\nfn main(){}\n');case(inp,out,'folder:order')
    put('libs/pkg/bad-name.kru','fn f(){}\n');case(inp,out,'folder:badname');(libs/'pkg/bad-name.kru').unlink()
    put('libs/pkg/a.kru','use pkg;\nfn a(){}\n');case(inp,out,'cycle:directory')
    put('libs/pkg/a.kru','use other;\nfn a(){}\n');put('libs/other.kru','use pkg;\n');case(inp,out,'cycle:indirect')
    put('libs/pkg/a.kru','fn a(){}\n');put('libs/other.kru','fn f(){}\n')
    for token in ['math::int::max','std::math::int::max','kru::math::int::max']:
        put('main.kru',f'use {token} as top;\nfn main(){{top(1,2);}}\n');case(inp,out,'standard:'+token)
    put('modules/demo.kru','fn demo::f(){}\n');put('main.kru','use community::demo;\n');case(inp,out,'legacy:community')
    put('src/main.kru','use other;\nfn main(){}\n');case(d/'src/main.kru',out,'layout:src')
    put('main.kru','use missing;\n');case(inp,out,'path:missing')
    put('main.kru','use pkg;\n');(libs/'pkg/link.kru').symlink_to('a.kru');case(inp,out,'path:childsymlink');(libs/'pkg/link.kru').unlink()
    (libs/'link').symlink_to('pkg',target_is_directory=True);put('main.kru','use link::a;\n');case(inp,out,'path:intermediatesymlink')
    put('main.kru','use other;\n');(libs/'other.kru').unlink();os.mkfifo(libs/'other.kru');case(inp,out,'path:fifo',expected=(3,b''));(libs/'other.kru').unlink()
    put('libs/other.kru','fn f(){}\n\0');case(inp,out,'bounds:nul',expected=(2,b''))
    put('main.kru',b'fn main(){}\0');case(inp,out,'bounds:rootnul',expected=(2,b''))
    put('main.kru',b'x'*(16777216+1));case(inp,out,'bounds:rootcap',expected=(2,b''))
    put('main.kru','use other;\n');put('libs/other.kru',b'x'*(16777216+1));case(inp,out,'bounds:sourcecap',expected=(2,b''))
    put('libs/other.kru','fn f(){}\n');put('main.kru','use other;\n')
    a=native(inp);put('libs/other.kru','fn g(){}\n');b=native(inp)
    assert a[0]==b[0]==0 and a[1]!=b[1],('stale source cache',a,b)
    counts['freshness']=1
    shutil.rmtree(libs/'pkg');(libs/'pkg').mkdir()
    for i in range(254):put(f'libs/pkg/f{i:03}.kru','fn f(){}\n')
    put('main.kru','use pkg;\n');case(inp,out,'bounds:256modules')
    put('libs/pkg/f254.kru','fn f(){}\n');case(inp,out,'bounds:257modules',expected=(2,b''))
    with open('/dev/full','wb') as sink:
        put('main.kru','fn main(){}')
        p=subprocess.run([str(H),str(R),str(inp)],stdout=sink,stderr=subprocess.PIPE)
        assert p.returncode==3,('write IO',p.returncode)
    counts['writeio']=1

print(json.dumps({'result':'PASS','counts':counts,'bytes':H.stat().st_size,'sha256':hashlib.sha256(H.read_bytes()).hexdigest()},indent=2))
