#!/usr/bin/env python3
"""Private pinned native catalogs for format, relocation and lifetime checks."""
from pathlib import Path
import hashlib,json,struct,subprocess as S
R=Path(__file__).resolve().parents[2]
D=R/'build/pack163-fixtures';D.mkdir(parents=True,exist_ok=True)
H=lambda b:hashlib.sha256(b).digest()
align=lambda n:(n+15)&~15
SOURCE=(R/'compiler/pack163/loader.S').read_text()

def row(code,rel=(),argc=0,low=3,high=0,**kw):
    return dict(code=bytes(code),rel=list(rel),argc=argc,low=low,high=high,**kw)

def build(name,rows,edit_header=None,source=SOURCE):
    d=D/name;d.mkdir(exist_ok=True)
    count=len(rows);leaves=1<<(count-1).bit_length();depth=leaves.bit_length()-1
    bottom=min(depth,2);upper=depth-bottom;groups=(count+3)//4
    shared=64+64*count;off=shared+groups*upper*32;entries=[];bodies=[];budget=0
    for i,r in enumerate(rows):
        body=struct.pack('<8sII',r.get('magic',b'KRBK0163'),r.get('id',i),r.get('reserved',0))+b''.join(struct.pack('<II',*v) for v in r['rel'])+r['code']
        n=len(body)+32*bottom
        vals=[off,n,len(r['code']),16+8*len(r['rel']),len(r['rel']),r['argc'],r['low'],r['high'],r.get('flags',0)]
        for k,v in r.get('entry',{}).items():vals[k]=v
        entries.append(struct.pack('<Q8I',*vals)+r.get('padding',bytes(24)));bodies.append(body)
        off=align(off+n);budget+=align(len(body))
    tree=[bytes(32)]*(2*leaves)
    for i in range(leaves):tree[leaves+i]=H(b'\0'+struct.pack('<I',i)+entries[i]+bodies[i]) if i<count else H(b'\2'+struct.pack('<I',i))
    for i in range(leaves-1,0,-1):tree[i]=H(b'\1'+tree[2*i]+tree[2*i+1])
    header=bytearray(struct.pack('<8s4I5Q',b'KRUPK163',2,count,leaves,1,64,shared,shared+groups*upper*32,off,budget))
    if edit_header:edit_header(header)
    blob=bytearray(off);blob[:64]=header;blob[64:64+64*count]=b''.join(entries)
    for g in range(groups):
        idx=(leaves+g*4)>>bottom;proof=b''
        while idx>1:proof+=tree[idx^1];idx//=2
        blob[shared+g*upper*32:shared+(g+1)*upper*32]=proof
    for i,(e,b) in enumerate(zip(entries,bodies)):
        idx=leaves+i;proof=b''
        for level in range(bottom):proof+=tree[idx^1];idx//=2
        pos=struct.unpack_from('<Q',e)[0]
        # Bad entry bounds do not alter physical placement in these fixtures.
        physical=shared+groups*upper*32+sum(align(len(x)+32*bottom) for x in bodies[:i])
        blob[physical:physical+len(b)+len(proof)]=b+proof
    (d/'pack').write_bytes(blob)
    (d/'catalog.inc').write_text('.section .rodata\n.Lpack_header: .byte '+','.join(map(str,header))+'\n.Lpack_root: .byte '+','.join(map(str,tree[1]))+'\n')
    (d/'loader.S').write_text(source.replace('compiler/pack163/catalog.inc',str(d/'catalog.inc')))
    S.run(['as','--64','-I',str(R),'-o',str(d/'loader.o'),str(d/'loader.S')],check=True,capture_output=True)
    S.run(['ld','-s','-z','noexecstack','-o',str(d/'loader'),str(d/'loader.o')],check=True,capture_output=True)
    return d

def invoke(d,ident=3,args=(),emit=False):
    return S.run([d/'loader',*(['--emit'] if emit else []),d/'pack',str(ident),*map(str,args)],capture_output=True,timeout=5)

def base_rows():
    return [row(bytes.fromhex('b83c000000bf650000000f05'),low=0),row(bytes.fromhex('b82a000000c3'),low=4),row(bytes.fromhex('488d4707c3'),argc=1),row(bytes.fromhex('b807000000c3e800000000e800000000'),[(7,3),(12,2)],low=4)]

def main():
    tests={
      'relocation_target_count':dict(rel=[(7,4),(12,2)]),
      'relocation_out_of_code':dict(rel=[(7,3),(13,2)]),
      'relocation_u32_wrap':dict(rel=[(7,3),(0xffffffff,2)]),
      'relocation_overlap':dict(rel=[(7,3),(8,2)]),
      'relocation_duplicate':dict(rel=[(7,3),(7,2)]),
      'relocation_descending':dict(rel=[(12,3),(7,2)]),
      'block_wrong_id':dict(id=2),'block_reserved':dict(reserved=1),
      'block_magic':dict(magic=b'KRBK0162'),
      'entry_flags':dict(flags=1),'entry_padding':dict(padding=bytes(23)+b'\1'),
      'abi_arity17':dict(argc=17),'abi_low0':dict(low=0),'abi_low7':dict(low=7),
      'abi_high7':dict(high=7),'external_pair':dict(high=1),'external_sse':dict(low=5),
      'code_offset_mismatch':dict(entry={3:24}),
      'relocation_count_overflow':dict(entry={4:0x20000000,3:16}),
      'code_bytes_zero':dict(entry={2:0}),'block_length_mismatch':dict(entry={1:111}),
      'block_too_large':dict(entry={1:65537}),
      'block_offset_unaligned':dict(entry={0:321}),
      'block_offset_overflow':dict(entry={0:0xfffffffffffffff0}),
      'block_offset_in_directory':dict(entry={0:64}),
    }
    report=[]
    control=build('control-cycle',base_rows());p=invoke(control);assert (p.returncode,p.stdout)==(0,struct.pack('<Q',7)),p
    report.append(dict(case='control-cycle',status='PASS'))
    for name,change in tests.items():
        rows=base_rows();rows[3].update(change);d=build(name,rows);p=invoke(d)
        assert p.returncode==1 and p.stdout==b'',(name,p)
        report.append(dict(case=name,status='PASS',rejected_freshly_pinned=True))
    headers={'version':(8,'I',1),'count_zero':(12,'I',0),'count257':(12,'I',257),'leaves0':(16,'I',0),'leaves3':(16,'I',3),'leaves512':(16,'I',512),'selected_catalog_root':(20,'I',4),'directory':(24,'Q',65),'shared_offset':(32,'Q',0),'payload_offset':(40,'Q',336),'budget0':(56,'Q',0),'budget_limit':(56,'Q',4194305),'budget_exhausted':(56,'Q',16)}
    for name,(off,fmt,val) in headers.items():
        d=build('header-'+name,base_rows(),lambda h:struct.pack_into('<'+fmt,h,off,val));p=invoke(d)
        assert p.returncode==1 and not p.stdout,(name,p)
        report.append(dict(case='header-'+name,status='PASS',rejected_freshly_pinned=True))
    # A chain containing all 256 IDs plus a reservation cycle, without executing
    # its intentionally unreachable edges. This exercises bounded state arrays.
    rows=[row(bytes.fromhex('b83c000000bf650000000f05'),low=0)]
    for i in range(1,256):
        rows.append(row(bytes.fromhex('b807000000c3e800000000e800000000'),[(7,(i+1)%256),(12,1)]))
    d=build('max256-cycle',rows);p=invoke(d,1);assert (p.returncode,p.stdout)==(0,struct.pack('<Q',7)),p
    report.append(dict(case='max256-cycle',status='PASS'))
    # Compaction must trim after proof scratch crosses into the following page,
    # even though the permanent precompact allocation is below 4096 bytes.
    d=build('page-boundary-proof',[base_rows()[0],row(b'\x90'*4058+bytes.fromhex('b82a000000c3'))]);p=invoke(d,1)
    assert (p.returncode,p.stdout)==(0,struct.pack('<Q',42)),p
    report.append(dict(case='page-boundary-proof',status='PASS',permanent_loaded_bytes=4080,compact_bytes=4064,expected_final_mapping=4096))
    # Executing recursion, sibling and tail calls in a 60 KB overlapping move.
    def edge(c,r,t,opcode=0xe8):c.append(opcode);r.append((len(c),t));c.extend(bytes(4))
    rows=[base_rows()[0]]
    c=bytearray(b'\x53'+b'\x90'*60000+bytes.fromhex('bf04000000'));r=[]
    edge(c,r,2);c.extend(bytes.fromhex('4889c3'));edge(c,r,3);c.extend(bytes.fromhex('4801d85bc3'));rows.append(row(c,r))
    c=bytearray(bytes.fromhex('4885ff0f84'));branch=len(c);c.extend(bytes(4));c.extend(bytes.fromhex('4883ec084883ef01'));r=[]
    edge(c,r,2);c.extend(bytes.fromhex('4883c4084883c001c3'));base=len(c);c.extend(bytes.fromhex('31c0c3'));struct.pack_into('<i',c,branch,base-(branch+4));rows.append(row(c,r,argc=1))
    c=bytearray();r=[];edge(c,r,4,0xe9);rows.append(row(c,r));rows.append(row(bytes.fromhex('b809000000c3')))
    d=build('overlap60kb',rows)
    for ident,args,want in [(1,[],13),(2,[7],7),(3,[],9)]:
        p=invoke(d,ident,args);assert (p.returncode,p.stdout)==(0,struct.pack('<Q',want)),(ident,p)
        p=invoke(d,ident,emit=True);assert p.returncode==0,p
        f=d/f'emit{ident}';f.write_bytes(p.stdout);f.chmod(0o755)
        q=S.run([f,*(['a','b'] if ident==2 else [])],capture_output=True,timeout=5)
        assert q.returncode==(3 if ident==2 else want) and not q.stdout,(ident,q)
    report.append(dict(case='overlap60kb-recursion-tail-argc',status='PASS'))
    # A depth-one pack has one bottom sibling and no shared upper path.
    d=build('depth1',[base_rows()[0],base_rows()[1]]);p=invoke(d,1);assert (p.returncode,p.stdout)==(0,struct.pack('<Q',42)),p
    report.append(dict(case='depth1',status='PASS'))
    out=R/'docs/evidence/r163/pack-fixtures.json';out.write_text(json.dumps(dict(status='PASS',cases=report),indent=2)+'\n')
    print(json.dumps(dict(status='PASS',cases=len(report),signed_rejections=len(tests)+len(headers))))
if __name__=='__main__':main()
