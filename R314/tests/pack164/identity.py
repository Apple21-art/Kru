#!/usr/bin/env python3
"""Independent V3 byte/layout/Merkle oracle, without importing the producer."""
from pathlib import Path
import argparse,hashlib,json,struct,subprocess as S
R=Path(__file__).resolve().parents[2]
H=lambda b:hashlib.sha256(b).digest()
def verify(directory):
    raw=(directory/'math164.kpack').read_bytes();cat=json.loads((directory/'catalog.json').read_text())
    magic,version,count,leaves,main,directory_off,directory_end,first,size,budget=struct.unpack_from('<8s4I5Q',raw)
    assert (magic,version,main,directory_off,directory_end,first,size)==(b'KRUPK164',3,1,64,64+64*count,64+64*count,len(raw))
    assert 1<count<=leaves<=256 and leaves&(leaves-1)==0
    depth=leaves.bit_length()-1;bottom=min(depth,2);upper=depth-bottom
    assert depth*32<=256
    entries=[];payloads=[];cursor=first;computed_budget=0;anchors={}
    for i in range(count):
        entry=raw[64+64*i:128+64*i]
        off,n,code,codeoff,nrel,argc,low,high,flags,u=struct.unpack_from('<Q8IQ',entry)
        assert entry[48:]==bytes(16) and flags in (0,2)
        assert off==cursor and off%16==0 and codeoff==16+8*nrel and 0<code and n<=65536
        assert n==codeoff+code+bottom*32+(upper*32 if flags==2 else 0)
        assert first<=u<=u+upper*32<=size
        if flags==2:
            assert u==off+codeoff+code+bottom*32 and u+upper*32==off+n
            assert i//4 not in anchors;anchors[i//4]=i
        else:assert u+upper*32<=off or u>=off+n
        body=raw[off:off+codeoff+code]
        assert body[:8]==b'KRBK0164' and struct.unpack_from('<II',body,8)==(i,0)
        rel=[struct.unpack_from('<II',body,16+8*j) for j in range(nrel)]
        assert all(p+4<=code and t<count for p,t in rel)
        assert all(a[0]+4<=b[0] for a,b in zip(rel,rel[1:]))
        e=dict(id=i,entry=entry,off=off,n=n,codeoff=codeoff,codebytes=code,rel=rel,argc=argc,low=low,high=high,flags=flags,u=u)
        c=cat['entries'][i]
        assert (off,n,code,codeoff,nrel,argc,low,high,flags,u)==(c['file_offset'],c['block_bytes'],c['code_bytes'],c['code_offset'],len(c['relocations']),c['argc'],c['low'],c['high'],c['flags'],c['upper_proof_offset'])
        entries.append(e);payloads.append(body);computed_budget+=(len(body)+15)&~15
        cursor=(off+n+15)&~15;assert raw[off+n:cursor]==bytes(cursor-off-n)
    assert cursor==size and computed_budget==budget==cat['arena_budget']
    assert set(anchors)==set(range((count+3)//4))
    for e in entries:assert e['u']==entries[anchors[e['id']//4]]['u']
    tree=[bytes(32)]*(2*leaves)
    for i in range(leaves):tree[leaves+i]=H(b'\0'+struct.pack('<I',i)+entries[i]['entry']+payloads[i]) if i<count else H(b'\2'+struct.pack('<I',i))
    for i in range(leaves-1,0,-1):tree[i]=H(b'\1'+tree[2*i]+tree[2*i+1])
    assert tree[1].hex()==cat['root'] and H(raw).hex()==cat['pack_sha256']
    for e,body in zip(entries,payloads):
        i=e['id'];idx=leaves+i;digest=tree[idx]
        proof=raw[e['off']+len(body):e['off']+len(body)+bottom*32]+raw[e['u']:e['u']+upper*32]
        assert len(proof)==32*depth
        for k in range(depth):
            sib=proof[32*k:32*k+32];assert sib==tree[idx^1]
            digest=H(b'\1'+(sib+digest if idx&1 else digest+sib));idx//=2
        assert digest==tree[1]
    return cat,entries,payloads

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--pack-dir',type=Path,default=R/'tests/pack164/frozen163');ap.add_argument('--current-layout-only',action='store_true');ap.add_argument('--baseline',type=Path,default=R/'runtime/pack163');ap.add_argument('--out',type=Path,default=R/'docs/evidence/r164/pack-format-identity.json');a=ap.parse_args()
    cat,entries,bodies=verify(a.pack_dir)
    if a.current_layout_only:
        result=dict(status='PASS',format_only=bool(cat.get('format_only')),all_layouts_and_Merkle_paths_independently_verified=len(entries),pack_bytes=cat['file_bytes'],arena_budget=cat['arena_budget'],proof_scratch_bytes=32*cat['proof_depth'],mapping_bytes=cat['mapping_bytes'],pack_sha256=cat['pack_sha256'],root=cat['root'])
        a.out.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result));return
    old=json.loads((a.baseline/'catalog.json').read_text());oldraw=(a.baseline/'math163.kpack').read_bytes()
    assert len(entries)==len(old['entries'])==154
    rows=[]
    for e,body,prev in zip(entries,bodies,old['entries']):
        assert cat['entries'][e['id']]['name']==prev['name']
        oldbody=oldraw[prev['file_offset']:prev['file_offset']+prev['code_offset']+prev['code_bytes']]
        assert body[8:]==oldbody[8:] and oldbody[:8]==b'KRBK0163'
        assert (e['argc'],e['low'],e['high'],e['rel'])==(prev['argc'],prev['low'],prev['high'],[tuple(x) for x in prev['relocations']])
        rows.append(dict(id=e['id'],name=prev['name'],normalized_stencil_sha256=H(body[8:]).hex()))
    assert (a.pack_dir/'provider.elf').read_bytes()==(a.baseline/'provider.elf').read_bytes()
    emit=[]
    for e in entries:
        if not(e['id'] and e['argc']<=1 and 1<=e['low']<=4 and e['high']==0):continue
        outputs=[]
        for d,n in [(a.pack_dir,164),(a.baseline,163)]:
            p=S.run([d/'loader.elf','--emit',d/f'math{n}.kpack',str(e['id'])],capture_output=True,timeout=5)
            assert p.returncode==0,(d,e['id'],p.stderr);outputs.append(p.stdout)
        assert outputs[0]==outputs[1],e['id']
        emit.append(dict(id=e['id'],bytes=len(outputs[0]),sha256=H(outputs[0]).hex()))
    assert len(emit)==130
    result=dict(status='PASS',format_only=True,independent_layout_and_all154_Merkle_paths_verified=True,all154_R163_normalized_stencils_identical=True,all130_eligible_emitted_ELFs_identical=True,provider_ELF_identical=True,pack_bytes=cat['file_bytes'],arena_budget=cat['arena_budget'],proof_scratch_bytes=32*cat['proof_depth'],mapping_bytes=cat['mapping_bytes'],pack_sha256=cat['pack_sha256'],root=cat['root'],stencils=rows,emitted=emit)
    a.out.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps({k:v for k,v in result.items() if k not in ('stencils','emitted')}))
if __name__=='__main__':main()
