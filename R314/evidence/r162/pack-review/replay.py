#!/usr/bin/env python3
"""Read-only independent R162 review. Generated binaries/fixtures live in /tmp.
Run from repository root; result JSON is printed, no production inputs changed.
"""
import hashlib, json, pathlib, random, struct, subprocess, tempfile

R = pathlib.Path(__file__).resolve().parents[3]
H = lambda b: hashlib.sha256(b).digest()
A = lambda n: (n + 15) & ~15
LOADER = R / 'build/pack162-loader/loader.elf'
PACK = R / 'runtime/pack162/math162.kpack'
CAT = json.loads((PACK.parent / 'catalog.json').read_text())
RAW = PACK.read_bytes()

def run(args, data=None):
    return subprocess.run([str(x) for x in args], input=data, capture_output=True, timeout=10, cwd=R)

def check_pack():
    _, ver, count, leaves, rootid, directory, reserved, blocks, size, budget = struct.unpack('<8s4I5Q', RAW[:64])
    assert (ver, rootid, directory, reserved, size) == (1, 1, 64, 0, len(RAW))
    depth = leaves.bit_length() - 1
    tree = [b''] * (2 * leaves)
    arena = 0
    for i, ent in enumerate(CAT['entries']):
        e = RAW[64 + 64*i:128 + 64*i]
        off, n, nc, co, nr, argc, low, high, flags = struct.unpack('<Q8I24x', e)
        assert co == 16 + 8*nr and n == co + nc + 32*depth
        b = RAW[off:off+n]
        assert struct.unpack('<8sII', b[:16]) == (b'KRBK0162', i, 0)
        assert e[40:] == bytes(24) and flags == 0
        assert list(struct.iter_unpack('<II', b[16:co])) == [tuple(x) for x in ent['relocations']]
        assert (n, nc, co, argc, low, high) == tuple(ent[k] for k in ['block_bytes', 'code_bytes', 'code_offset', 'argc', 'low', 'high'])
        tree[leaves+i] = H(b'\0' + struct.pack('<I', i) + e + b[:co+nc])
        arena += A(n)
    assert arena == budget
    for i in range(count, leaves): tree[leaves+i] = H(b'\2'+struct.pack('<I', i))
    for i in range(leaves-1, 0, -1): tree[i] = H(b'\1'+tree[2*i]+tree[2*i+1])
    assert tree[1].hex() == CAT['root']
    for ent in CAT['entries']:
        i = leaves + ent['id']; proof = b''
        while i > 1: proof += tree[i ^ 1]; i //= 2
        off = ent['file_offset'] + ent['code_offset'] + ent['code_bytes']
        assert RAW[off:off+32*depth] == proof
    # Independently replay compiler-exported metadata and reverse all pack patches.
    mir = (R/'build/pack162/provider.machine').read_bytes()
    p = run([R/'build/pack162/emitter'], mir)
    assert p.returncode == 0
    elf = (PACK.parent/'provider.elf').read_bytes()
    assert p.stdout == elf and H(elf).hex() == CAT['production_ELF_sha256']
    nf, np, panic, emitted_size = struct.unpack_from('<4I', p.stderr, 8)
    assert nf+1 == count and emitted_size == len(elf)
    positions = list(struct.unpack_from('<'+'I'*nf, p.stderr, 24))
    starts = [panic] + positions
    ends = positions + [len(elf)]
    for ent, start, end in zip(CAT['entries'], starts, ends):
        off = ent['file_offset'] + ent['code_offset']
        code = bytearray(RAW[off:off+ent['code_bytes']])
        assert len(code) == end-start
        for pos, target in ent['relocations']:
            struct.pack_into('<i', code, pos, starts[target]-(start+pos+4))
        assert code == elf[start:end]
    return {'authenticated_blocks':count, 'canonical_stencils_reconstructed':count, 'root':tree[1].hex()}

def fixture(d, name, rows):
    d = d/name; d.mkdir()
    n = len(rows); leaves = 1 << (n-1).bit_length(); depth=leaves.bit_length()-1
    off = 64+64*n; entries=[]; bodies=[]; arena=0
    for i, (code, rel, argc, low) in enumerate(rows):
        body = b'KRBK0162'+struct.pack('<II',i,0)+b''.join(struct.pack('<II',*r) for r in rel)+code
        bl = len(body)+32*depth
        entries.append(struct.pack('<Q8I24x',off,bl,len(code),16+8*len(rel),len(rel),argc,low,0,0))
        bodies.append(body); off=A(off+bl); arena+=A(bl)
    header=struct.pack('<8s4I5Q',b'KRUPK162',1,n,leaves,1,64,0,64+64*n,off,arena)
    tree=[b'']*(2*leaves)
    for i in range(leaves): tree[leaves+i]=H(b'\0'+struct.pack('<I',i)+entries[i]+bodies[i]) if i<n else H(b'\2'+struct.pack('<I',i))
    for i in range(leaves-1,0,-1): tree[i]=H(b'\1'+tree[2*i]+tree[2*i+1])
    blob=bytearray(off);blob[:64]=header;blob[64:64+64*n]=b''.join(entries)
    for i,(e,b) in enumerate(zip(entries,bodies)):
        ix=leaves+i; proof=b''
        while ix>1:proof+=tree[ix^1];ix//=2
        pos=struct.unpack_from('<Q',e)[0];blob[pos:pos+len(b)+len(proof)]=b+proof
    (d/'pack').write_bytes(blob)
    (d/'catalog.inc').write_text('.section .rodata\n.Lpack_header: .byte '+','.join(map(str,header))+'\n.Lpack_root: .byte '+','.join(map(str,tree[1]))+'\n')
    source=(R/'compiler/pack162/loader.S').read_text().replace('compiler/pack162/catalog.inc',str(d/'catalog.inc'))
    (d/'loader.S').write_text(source)
    for cmd in [['as','--64','-o',d/'loader.o',d/'loader.S'],['ld','-o',d/'loader',d/'loader.o']]:
        p=run(cmd);assert p.returncode==0,p.stderr
    return d

def check_all_emissions():
    """Independent graph walk/layout model, byte-for-byte code/padding check."""
    checked=0
    entries=CAT['entries']
    for root in entries[1:]:
        if root['argc']>1 or root['low'] not in (1,2,3,4) or root['high']:
            continue
        order=[]; offsets={}; used=0
        def visit(i):
            nonlocal used
            if i in offsets:return
            offsets[i]=used;used+=A(entries[i]['code_bytes']);order.append(i)
            for _,target in entries[i]['relocations']:visit(target)
        visit(root['id'])
        expected=bytearray(used)
        for i in order:
            e=entries[i];off=e['file_offset']+e['code_offset']
            code=bytearray(RAW[off:off+e['code_bytes']])
            for pos,target in e['relocations']:
                struct.pack_into('<i',code,pos,offsets[target]-(offsets[i]+pos+4))
            expected[offsets[i]:offsets[i]+len(code)]=code
        p=run([LOADER,'--emit',PACK,root['id']]);assert p.returncode==0,p
        assert len(p.stdout)==512+used and p.stdout[512:]==expected,root['id']
        assert struct.unpack_from('<i',p.stdout,181)[0]+185==512+offsets[root['id']]
        assert struct.unpack_from('<QQ',p.stdout,96)==(len(p.stdout),len(p.stdout))
        checked+=1
    return checked

def exercise_fixture(d, args, want, emit_want=42):
    p=run([d/'loader',d/'pack','1',*args]);assert (p.returncode,p.stdout)==(0,struct.pack('<Q',want)),p
    p=run([d/'loader','--emit',d/'pack','1']);assert p.returncode==0,p
    (d/'output').write_bytes(p.stdout);(d/'output').chmod(0o755)
    e=run([d/'output']);assert e.returncode==emit_want,e
    return len(p.stdout)

def adversarial(d):
    ent=next(e for e in CAT['entries'] if e['name']=='math::real160::bits::abs')
    ident=ent['id']; rng=random.Random(1622026)
    positions=list(range(64))+list(range(64+64*ident,128+64*ident))
    positions += [ent['file_offset']+x for x in rng.sample(range(ent['block_bytes']),min(128,ent['block_bytes']))]
    for pos in positions:
        b=bytearray(RAW);b[pos]^=1<<(pos%8);(d/'bad').write_bytes(b)
        p=run([LOADER,d/'bad',ident,'1']);assert p.returncode==1 and p.stdout==b'',(pos,p)
    # Actual mutual recursive calls, including a backwards compact relocation.
    # test rdi,rdi; je base; dec rdi; sub rsp,8; call target; add rsp,8; ret; base: mov eax,42; ret
    recursive=bytes.fromhex('4885ff741148ffcf4883ec08e8000000004883c408c3b82a000000c3')
    rows=[(b'\xc3',[],0,0),(recursive,[(13,2)],1,4),(recursive,[(13,1)],1,4)]
    f=fixture(d,'mutual_recursion',rows); rec_size=exercise_fixture(f,['1000'],42)
    # Maximum function count, deepest supported load chain, and highest legal ID.
    rows=[(b'\xc3',[],0,0)]
    for i in range(1,256):
        if i==255: rows.append((bytes.fromhex('b82a000000c3'),[],0,4))
        else: rows.append((bytes.fromhex('554889e5e8000000005dc3'),[(5,i+1)],0,4))
    f=fixture(d,'maximum_count_chain',rows); chain_size=exercise_fixture(f,[],42)
    p=run([f/'loader',f/'pack','255']);assert (p.returncode,p.stdout)==(0,struct.pack('<Q',42))
    # Copy overlap: 60KB single stencil must move down only16B without corrupting bytes.
    code=bytes.fromhex('b82a000000c3')+b'\x90'*60000
    f=fixture(d,'large_overlap',[(b'\xc3',[],0,0),(code,[],0,4)])
    overlap_size=exercise_fixture(f,[],42)
    output=(f/'output').read_bytes();assert output[512:512+len(code)]==code
    return {'bit_mutations_rejected_empty_stdout':len(positions),'mutual_recursion_1000_calls':True,'maximum_count_255_call_chain':True,'large_overlap_exact_code':True,'emitted_fixture_bytes':[rec_size,chain_size,overlap_size]}

if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='pack162-independent-review-') as tmp:
        result={'loader_sha256':H(LOADER.read_bytes()).hex(),'loader_source_sha256':H((R/'compiler/pack162/loader.S').read_bytes()).hex(),'pack':check_pack(),'emitted_roots_exact_independent_layout':check_all_emissions(),'adversarial':adversarial(pathlib.Path(tmp))}
    print(json.dumps(result,indent=2))
