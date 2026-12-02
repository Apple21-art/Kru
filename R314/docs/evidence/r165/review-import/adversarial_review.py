#!/usr/bin/env python3
"""Independent R165 import/tail review. No timing qualification or checkout mutation."""
from pathlib import Path
import hashlib, json, os, random, re, shutil, struct, subprocess as S, tempfile, threading

R = Path(__file__).resolve().parents[4]
B = R.parent / 'Kru-R164-Baseline'
H = R / 'compiler/prebuilt/kru-modules165.elf'
CAP = 16777216
COUNTS = {}

def count(k): COUNTS[k] = COUNTS.get(k, 0) + 1

def native(path, kind='root', ns='', skip=0, aliases=(), **kw):
    return S.run([str(H), str(path), kind, ns, str(skip), *aliases], capture_output=True, timeout=30, **kw)

def expect(path, data, status, output, kind='root', ns='', skip=0, aliases=()):
    path.write_bytes(data)
    p = native(path, kind, ns, skip, aliases)
    assert (p.returncode, p.stdout, p.stderr) == (status, output, b''), (data[:200], kind, ns, skip, aliases, p.returncode, p.stdout[:200], p.stderr)
    count('native_cases')

def resolve(root, resolver, inp, out, env=None):
    p = S.run(['bash', '-c', 'root=$1;source "$2";kru_resolve_source "$3" "$4"', '_', str(root), str(resolver), str(inp), str(out)], capture_output=True, timeout=30, env=env)
    return p.returncode, out.read_bytes() if out.exists() else None, p.stderr

def parity(inp, out, label):
    old = resolve(R, B/'tools/modules/resolve.sh', inp, out/'old')
    new = resolve(R, R/'tools/modules/resolve.sh', inp, out/'new')
    assert old == new, (label, old, new)
    count('resolver_parity')
    return new

# Independent oracle for accepted root/standard/legacy tails, using the prior
# resolver's documented left-to-right namespace pass then direct-call pass.
def oracle(data, aliases):
    assert b'\x00' not in data
    rows = data.split(b'\n')
    if data.endswith(b'\n'): rows.pop()
    if not data: return b''
    rewritten=[]
    for row in rows:
        code, marker, comment = row.partition(b'//')
        for a, ns, direct in zip(aliases[::3], aliases[1::3], aliases[2::3]):
            a, ns, direct = a.encode(), ns.encode(), direct.encode()
            code=re.sub(rb'(^|[^a-zA-Z0-9_:])'+re.escape(a)+rb'::', lambda m: m[1]+ns+b'::', code)
            if direct:
                code=re.sub(rb'(^|[^a-zA-Z0-9_:])'+re.escape(a)+rb'[\t\v\f\r ]*\(', lambda m:m[1]+direct+b'(', code)
        rewritten.append(code+marker+comment+b'\n')
    return b''.join(rewritten)

with tempfile.TemporaryDirectory(prefix='kru-r165-review-import-') as td:
    d=Path(td); inp=d/'tail'; project=d/'project'; (project/'libs').mkdir(parents=True); main=project/'main.kru'
    aliases=('a','b::inner','b::inner::only','b','target','target::one','q','q::own','q::own::f')
    rng=random.Random(0x165B)
    # Boundary punctuation, comments, high bytes, direct-call whitespace, and
    # sequential expansions exercise both scratch maps with an interior tail.
    ws=[b'',b' ',b'\t',b'\v',b'\f',b'\r',b' \t\v\f\r']
    boundaries=[b'',b' ',b'(',b'+',b':',b'::',b'_',b'0',b'A',b'\xff',b'//']
    expressions=[b'a::f()',b'b::f()',b'q::f()',b'a (2)',b'q\t(3)',b'az::x()',b'ar.x',b'x::a::f()',b'a::b::f()',b'// a::f()+b ()']
    for i in range(180):
        body=b'\n'.join(rng.choice(boundaries)+rng.choice(expressions)+rng.choice(ws)+b' + '+rng.choice(expressions) for _ in range(rng.randint(1,4)))
        if rng.choice([False,True]): body+=b'\n'
        prefix=b'// skipped\nuse dummy;\n'
        want=oracle(body,aliases)
        expect(inp,prefix+body,0,want,skip=2,aliases=aliases)
    for kind in ['root','standard','legacy']:
        data=b' \tpub\vfn\ffree()->u64 {ret a\r(2)+q::x()} // a::comment\r\n'
        expect(inp,data,0,oracle(data,aliases),kind=kind,aliases=aliases)
    # Field access is untouched; callable dotted paths fall back before output.
    for data in [b'ret a.b+c.d+3.25\n',b'// a.b()\nret obj.field\n']:
        expect(inp,data,0,data)
    for data in [b'fn f(){a.b()}\n',b'ret a.b \t(2)\n',b'ret a.b.c\r(2)\n',b'// okay\nuse bad;\n',b'\vuse\tbad\n',b'fn f(){}\n\x00',b'// self::comment\n',b'ret self::x()\n']:
        expect(inp,data,2,b'')
    # A NUL before the selected tail is intentionally outside its contract.
    expect(inp,b'bad\x00prefix\nfn f(){}',0,b'fn f(){}\n',skip=1)
    expect(inp,b'line\nlast',0,b'last\n',skip=1)
    expect(inp,b'line',0,b'',skip=1)
    expect(inp,b'line',2,b'',skip=2)
    expect(inp,b'',0,b'')
    expect(inp,b'',2,b'',skip=-1)
    for invalid in ['','+0','0x0','16777217','9999999999999999999999999999999999999']:
        p=native(inp,skip=invalid); assert (p.returncode,p.stdout)==(2,b'');count('invalid_argv')
    for kind in ['','lib','rootx','standardx','unknown']:
        p=native(inp,kind=kind);assert (p.returncode,p.stdout)==(2,b'');count('invalid_argv')
    for data,ns,aa,status in [
        (b'fn pkg::f(){}\n','pkg',(),0),
        (b'pub\vfn\tpkg::sub::f(){}\n','pkg::sub',(),0),
        (b'fn pkg::sub(){}\n','pkg::sub',(),0),
        (b'fn pkg::f(){}\n','pkg2',(),2),
        (b'fn pkg2::f(){}\n','pkg',(),2),
        (b'fn other::f(){}\n','pkg',(),2),
        (b'fn f(){}\n','pkg',(),2),
        (b'fn pkg(){}\n','pkg',(),2),
        (b'fn pkg::f(){}\n','pkg',('pkg','other',''),2),
        (b'fn a(){}\n','pkg',('a','pkg','pkg::only'),2),
        (b'fn pkg::f(){a::f()}\n','pkg',('a','pkg','pkg::only'),0),
        (b'fn pkg::f(){a::f()}\n','pkg',('a','self::pkg',''),2),
        (b'fn pkg::f(){a()}\n','pkg',('a','pkg','self::pkg'),2),
    ]:
        expect(inp,data,status,oracle(data,aa) if status==0 else b'',kind='library',ns=ns,aliases=aa)
    # Native source/output bounds and sentinel byte, no large Baseline line loop.
    full=b'/'*(CAP-1)+b'\n'
    expect(inp,full,0,full)
    full=b'/'*CAP
    expect(inp,full,0,full+b'\n')
    expect(inp,full+b'X',2,b'')
    full=b'a::x\n'+b'/'*(CAP-5)
    expect(inp,full,2,b'',aliases=('a','a_very_long_target',''))
    many=tuple(x for i in range(256) for x in ('a'+str(i),'target'+str(i),''))
    expect(inp,b'a0::f()+a255::f()\n',0,b'target0::f()+target255::f()\n',aliases=many)
    expect(inp,b'a0::f()\n',2,b'',aliases=many+('extra','target',''))
    for name,path in [('missing',d/'missing'),('symlink',d/'link'),('fifo',d/'fifo'),('directory',d),('device',Path('/dev/null'))]:
        if name=='symlink':path.symlink_to(inp)
        if name=='fifo':os.mkfifo(path)
        p=native(path);assert (p.returncode,p.stdout)==(3,b''),(name,p.returncode,p.stdout);count('native_io')
    inp.write_bytes(b'// harmless\n'*20000)
    with open('/dev/full','wb') as sink:
        p=S.run([str(H),str(inp),'root','','0'],stdout=sink,stderr=S.PIPE,timeout=30)
    assert p.returncode==3;count('native_io')
    rd,wr=os.pipe();os.close(rd)
    try:p=S.run([str(H),str(inp),'root','','0'],stdout=wr,stderr=S.PIPE,timeout=30)
    finally:os.close(wr)
    assert p.returncode==3;count('native_io')
    p=S.Popen([str(H),str(inp),'root','','0'],stdout=S.PIPE,stderr=S.PIPE)
    part=p.stdout.read(100);p.stdout.close();p.wait(timeout=30)
    assert part and p.returncode==3,(len(part),p.returncode);count('native_io')
    # Concurrent writes/truncations cannot cause an mmap SIGBUS or expose bytes
    # beyond the read-owned input. Content snapshots across a race are not claimed.
    moving=d/'moving';moving.write_bytes(b'// '+b'X'*200000+b'\n'); stop=threading.Event()
    def mutate():
        while not stop.is_set():
            with moving.open('wb') as w:w.write(b'// '+b'X'*200000+b'\n')
    t=threading.Thread(target=mutate);t.start()
    try:
        for _ in range(30):
            p=native(moving)
            assert p.returncode in (0,2,3) and (p.returncode==0 or not p.stdout),p.returncode
            count('mutable_native')
    finally:stop.set();t.join()
    # Source mutation between independent resolutions must never use stale data.
    (project/'libs/pair.kru').write_text('fn pair::one(x:u64)->u64{ret x}\nfn pair::two(x:u64)->u64{ret x}\n')
    (project/'libs/leaf.kru').write_text('fn leaf::only(x:u64)->u64{ret x}\n')
    (project/'libs/pkg.kru').write_text('use pair as p;\n'+'// pad\n'*220+'fn pkg::f()->u64{ret p::one(1u64)}\n')
    prefix='use pair as a;\nuse leaf as b;\n'+'// pad\n'*220
    for i in range(65):
        variants=['a::one(1u64)','b\t(2u64)','az.field','q::a::x()','a.one(3u64)','a::two(1u64) // b (comment)','ar::x()','a::one(1u64) // self::comment']
        body='fn f%d()->u64{ret %s}\n'%(i,rng.choice(variants))
        if i%9==0:body+='use pkg as p;\nfn after()->u64{ret p::f()}\n'
        if i%11==0:body+='fn a()->u64{ret 0u64}\n'
        main.write_text(prefix+body)
        parity(main,d,'seed '+str(i))
    main.write_text(prefix+'fn main()->u64{ret a::one(11u64)}\n');a=parity(main,d,'before mutation')
    main.write_text(prefix+'fn main()->u64{ret a::two(99u64)}\n');b=parity(main,d,'after mutation')
    assert a!=b
    # Native after-rewrite namespace checks must yield the Bash result, including
    # aliases that would rename a package's own qualified declaration.
    for module in ['use leaf as pkg;\n','use pair as pkg;\n']:
        (project/'libs/pkg.kru').write_text(module+'// pad\n'*220+'fn pkg::f()->u64{ret 1u64}\n')
        main.write_text('use pkg;\n'+'// pad\n'*220+'fn main()->u64{ret 0u64}\n')
        parity(main,d,'library namespace alias rewrite')
    # Integrity and partial output cleanup with a private pinned helper fixture.
    clone=d/'clone'
    for rel in ['tools/modules/resolve.sh','compiler/modules165/pins.sh','compiler/prebuilt/kru-modules165.elf']:
        dst=clone/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(R/rel,dst)
    ch=clone/'compiler/prebuilt/kru-modules165.elf';pins=clone/'compiler/modules165/pins.sh';good=ch.read_bytes();goodpins=pins.read_bytes()
    main.write_text('use pair as a;\n'+'// pad\n'*220+'fn main()->u64{ret a::one(1u64)}\n')
    expected=resolve(R,B/'tools/modules/resolve.sh',main,d/'old')
    for mode in ['missing','valid','corrupt','symlink','notexec','directory','badpin','pin-symlink','partialfatal']:
        if ch.is_symlink() or ch.is_file():ch.unlink()
        elif ch.exists():ch.rmdir()
        if pins.is_symlink():pins.unlink()
        pins.write_bytes(goodpins)
        if mode=='symlink':ch.symlink_to(H)
        elif mode=='directory':ch.mkdir()
        elif mode!='missing':
            ch.write_bytes(good+(b'!' if mode=='corrupt' else b''));ch.chmod(0o644 if mode=='notexec' else 0o755)
        if mode=='badpin':pins.write_text('modules165_digest='+64*'0'+'\n')
        if mode=='pin-symlink':pins.unlink();pins.symlink_to(R/'compiler/modules165/pins.sh')
        if mode=='partialfatal':
            ch.write_bytes(b'#!/bin/bash\nprintf partial\nexit 3\n');ch.chmod(0o755)
            pins.write_text('modules165_digest='+hashlib.sha256(ch.read_bytes()).hexdigest()+'\n')
        got=resolve(clone,clone/'tools/modules/resolve.sh',main,d/'new')
        if mode in ['valid','missing']:assert got==expected,(mode,got,expected)
        else:assert got[0:2]==(3,None),(mode,got)
        count('integrity')
    # Verify selected helper hashes once even across three tail attempts.
    ch.write_bytes(good);ch.chmod(0o755);pins.write_bytes(goodpins)
    main.write_text('use pair as a;\n'+'// pad\n'*220+'fn first(){a.one(1u64)}\nuse leaf as b;\nfn next(){b::only(2u64)}\n')
    wrap=d/'wrap';wrap.mkdir();counter=d/'hash-count';realhash=shutil.which('sha256sum')
    (wrap/'sha256sum').write_text('#!/bin/bash\nprintf "hash\\n" >> "$KRU_HASH_COUNT"\nexec '+realhash+' "$@"\n');(wrap/'sha256sum').chmod(0o755)
    env=dict(os.environ,PATH=str(wrap)+':'+os.environ['PATH'],KRU_HASH_COUNT=str(counter))
    got=resolve(clone,clone/'tools/modules/resolve.sh',main,d/'new',env)
    assert got[0]==0 and counter.read_text()=='hash\n',(got,counter.read_text());count('integrity')
    # Offline reproduction, ELF permissions, old helper immutable, and actual
    # syscall mmap permissions. Outputs live only in the temporary directory.
    S.run(['as','--64','-o',str(d/'tail.o'),str(R/'compiler/modules165/tail.S')],check=True)
    S.run(['ld','-s','--build-id=none','-z','noexecstack','-T',str(R/'compiler/modules165/layout.ld'),'-o',str(d/'tail.elf'),str(d/'tail.o')],check=True)
    built=bytearray((d/'tail.elf').read_bytes());end=int.from_bytes(built[96:104],'little');built=built[:end];built[40:48]=bytes(8);built[58:64]=bytes(6)
    assert bytes(built)==H.read_bytes();count('structure')
    elf=H.read_bytes();phoff=struct.unpack_from('<Q',elf,32)[0];nph=struct.unpack_from('<H',elf,56)[0]
    ph=[struct.unpack_from('<IIQQQQQQ',elf,phoff+56*i) for i in range(nph)]
    assert [(p[0],p[1]) for p in ph]==[(1,5),(0x6474e551,6)] and elf[18:20]==b'>\x00';count('structure')
    assert (R/'compiler/prebuilt/kru-modules163.elf').read_bytes()==(B/'compiler/prebuilt/kru-modules163.elf').read_bytes();count('structure')
    inp.write_bytes(b'a::x()\n'*40000)
    p=S.Popen([str(H),str(inp),'root','','0','a','target',''],stdout=S.PIPE,stderr=S.PIPE)
    assert p.stdout.read(100)
    maps=Path('/proc/'+str(p.pid)+'/maps').read_text().splitlines()
    anonymous=[line.split() for line in maps if len(line.split())==5]
    rw_bytes=sum(int(row[0].split('-')[1],16)-int(row[0].split('-')[0],16) for row in anonymous if row[1]=='rw-p')
    assert rw_bytes >= 2*16781312 and not any(row[1][1:3]=='wx' for row in anonymous),maps
    p.stdout.close();p.wait(timeout=30);assert p.returncode==3;count('structure')
    print(json.dumps({'status':'PASS','counts':COUNTS,'seed':0x165B,'helper_bytes':len(elf),'helper_sha256':hashlib.sha256(elf).hexdigest(),'baseline':'exact R164 resolver against current identical fixture input/module files','anonymous_rw_mapping_bytes':rw_bytes,'scope':'no performance claims'},indent=2))
