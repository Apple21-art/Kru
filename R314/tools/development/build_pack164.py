#!/usr/bin/env python3
"""Offline pack originator. Runtime loader never executes this Python/binutils.

Export relocation positions from an instrumented copy of the actual Kru emitter;
require its emitted executable to equal the released backend byte-for-byte.
"""
from pathlib import Path
import argparse,hashlib,importlib.util,json,re,struct,subprocess as S,time

R=Path(__file__).resolve().parents[2]
H=lambda b:hashlib.sha256(b).digest()
align=lambda x:(x+15)&~15

def run(args,data=None):
    p=S.run([str(x) for x in args],input=data,capture_output=True,timeout=120)
    assert p.returncode==0,(args,p.returncode,p.stderr.decode(errors='replace')[-3000:])
    return p

def instrument(d):
    src=(R/'compiler/machine/machine37.S').read_text()
    assert src.count('output_ready:\n')==1
    src=src.replace('output_ready:\n','output_ready:\n call dev163_dump\n')
    src+='''
.section .bss
.balign 8
dev163_header: .skip 24
.text
dev163_dump:
 movabs rax,0x0031534f5055524b
 mov qword ptr [rip+dev163_header],rax
 mov eax,dword ptr [rip+nfunc]
 mov dword ptr [rip+dev163_header+8],eax
 mov eax,dword ptr [rip+patch_count]
 mov dword ptr [rip+dev163_header+12],eax
 mov eax,dword ptr [rip+panic_pos]
 mov dword ptr [rip+dev163_header+16],eax
 mov rax,r15
 sub rax,r13
 mov dword ptr [rip+dev163_header+20],eax
 lea rsi,[rip+dev163_header]
 mov edx,24
 call dev163_write
 mov rsi,qword ptr [rip+funcpos_ptr]
 mov edx,dword ptr [rip+nfunc]
 shl edx,2
 call dev163_write
 mov rsi,qword ptr [rip+patch_pos_ptr]
 mov edx,dword ptr [rip+patch_count]
 shl edx,2
 call dev163_write
 mov rsi,qword ptr [rip+patch_target_ptr]
 mov edx,dword ptr [rip+patch_count]
 shl edx,2
 call dev163_write
 mov rsi,qword ptr [rip+patch_kind_ptr]
 mov edx,dword ptr [rip+patch_count]
 call dev163_write
 ret
dev163_write:
 test rdx,rdx
 jz dev163_written
 mov eax,1
 mov edi,2
 syscall
 test rax,rax
 jle fail
 add rsi,rax
 sub rdx,rax
 jmp dev163_write
dev163_written:
 ret
'''
    (d/'emitter.S').write_text(src)
    run(['as','--64','-I',R,'-o',d/'emitter.o',d/'emitter.S'])
    run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu','-o',d/'emitter',d/'emitter.o'])

def create_pack(d,source):
    source_path=d/'provider.kru';source_path.write_text(source)
    resolved=d/'provider.resolved.kru'
    resolved.write_bytes(run([R/'compiler/prebuilt/kru-resolver165.elf',R,source_path]).stdout)
    text=resolved.read_text()
    names=re.findall(r'^\s*(?:pub\s+)?fn\s+([A-Za-z_][A-Za-z0-9_:]*)\s*\(',text,re.M)
    main=names.index('main');names[0],names[main]=names[main],names[0]
    data=resolved.read_bytes()
    for stage,args in [('source37',['--typed']),('ssa37',[]),('ssa37',[])]:
        data=run([R/'compiler/prebuilt'/('kru-'+stage+'.elf'),*args],data).stdout
    mir=data;(d/'provider.machine').write_bytes(mir)
    canonical=run([R/'compiler/prebuilt/kru-machine37.elf'],mir).stdout
    instrument(d);p=run([d/'emitter'],mir)
    assert p.stdout==canonical,'instrumentation altered production emitted bytes'
    meta=p.stderr;assert meta[:8]==b'KRUPOS1\0'
    nf,np,panic,size=struct.unpack_from('<4I',meta,8)
    assert len(meta)==24+4*nf+9*np and nf==len(names) and size==len(canonical)
    assert nf+1<=256
    positions=list(struct.unpack_from('<'+'I'*nf,meta,24));assert positions==sorted(positions)
    poff=24+4*nf;patchpos=struct.unpack_from('<'+'I'*np,meta,poff)
    targets=struct.unpack_from('<'+'I'*np,meta,poff+4*np);kinds=meta[poff+8*np:]
    f,n=struct.unpack_from('<II',mir,8);assert f==nf
    side=16+8*f+8*n;assert mir[side:side+8] in (b'KRMTYP60',b'KRMTYP62')
    high=mir[side+16+273*f:] if mir[side:side+8]==b'KRMTYP62' else bytes(f)
    blocks=[dict(name='__panic',argc=0,low=0,high=0,code=canonical[panic:positions[0]],relocs=[])]
    for i,lo in enumerate(positions):
        hi=positions[i+1] if i+1<nf else size
        code=bytearray(canonical[lo:hi]);relocs=[]
        for pos,target,kind in zip(patchpos,targets,kinds):
            if not lo<=pos<hi:continue
            assert pos+4<=hi
            if kind==0:
                dest=pos+4+struct.unpack_from('<i',canonical,pos)[0]
                assert lo<=dest<=hi,('nonlocal branch',i,pos,dest,lo,hi)
            else:
                assert kind in (1,2)
                assert kind==2 or target<nf
                relocs.append((pos-lo,0 if kind==2 else target+1))
                code[pos-lo:pos-lo+4]=bytes(4)
        relocs.sort()
        assert all(a[0]+4<=b[0] for a,b in zip(relocs,relocs[1:]))
        argc=struct.unpack_from('<I',mir,16+8*i+4)[0]
        params=mir[side+16+273*i+1:side+16+273*i+1+argc]
        assert all(t in (1,2,3,4) for t in params),('prototype INTEGER parameters',names[i],params)
        blocks.append(dict(name=names[i],argc=argc,low=mir[side+16+273*i],high=high[i],code=bytes(code),relocs=relocs))
    return write_pack(blocks,canonical,source,dict(format_only=False,source_sha256=H(source.encode()).hex(),resolved_sha256=H(text.encode()).hex(),machine_sha256=H(mir).hex(),instrumented_ELF_identical=True,compiler_inputs={str(p.relative_to(R)):H(p.read_bytes()).hex() for p in [R/'compiler/frontend/source37.S',R/'compiler/ssa/ssa37.S',R/'compiler/machine/machine37.S',R/'compiler/prebuilt/kru-source37.elf',R/'compiler/prebuilt/kru-ssa37.elf',R/'compiler/prebuilt/kru-machine37.elf']}))

def frozen_blocks(baseline):
    """Read only verified frozen R163 stencils, independently recheck every leaf."""
    raw=(baseline/'runtime/pack163/math163.kpack').read_bytes()
    cat=json.loads((baseline/'runtime/pack163/catalog.json').read_text())
    assert H(raw).hex()==cat['pack_sha256']
    canonical=(baseline/'runtime/pack163/provider.elf').read_bytes()
    assert H(canonical).hex()==cat['production_ELF_sha256']
    blocks=[];leaves=cat['leaves'];depth=cat['proof_depth'];bottom=cat['bottom_proof_depth']
    for e in cat['entries']:
        i=e['id'];entry=raw[64+64*i:128+64*i];off,n,codebytes,codeoff,nrel,argc,low,high,flags=struct.unpack_from('<Q8I',entry)
        assert (off,n,codebytes,codeoff,nrel,argc,low,high,flags)==(e['file_offset'],e['block_bytes'],e['code_bytes'],e['code_offset'],len(e['relocations']),e['argc'],e['low'],e['high'],0)
        body=raw[off:off+codeoff+codebytes];assert body[:8]==b'KRBK0163' and struct.unpack_from('<II',body,8)==(i,0)
        digest=H(b'\0'+struct.pack('<I',i)+entry+body);idx=leaves+i
        proof=raw[off+len(body):off+n]+raw[cat['shared_proof_offset']+(i//4)*cat['upper_proof_depth']*32:cat['shared_proof_offset']+(i//4+1)*cat['upper_proof_depth']*32]
        assert len(proof)==depth*32
        for pos in range(0,len(proof),32):
            sib=proof[pos:pos+32];digest=H(b'\1'+(sib+digest if idx&1 else digest+sib));idx//=2
        assert digest.hex()==cat['root']
        relocs=[struct.unpack_from('<II',body,16+8*j) for j in range(nrel)]
        assert [list(x) for x in relocs]==e['relocations']
        blocks.append(dict(name=e['name'],argc=argc,low=low,high=high,code=body[codeoff:],relocs=relocs))
    return blocks,canonical,(baseline/'runtime/pack163/provider.kru').read_text(),dict(format_only=True,frozen_R163_pack_sha256=H(raw).hex(),frozen_R163_root=cat['root'],frozen_R163_all_leaves_independently_verified=True)

def write_pack(blocks,canonical,source,meta):
    count=len(blocks);leaves=1<<(count-1).bit_length();depth=leaves.bit_length()-1
    bottom=min(depth,2);upper=depth-bottom;groups=(count+3)//4
    first=64+64*count;cursor=first;entries=[];payloads=[];arena=0
    bound = not meta['format_only']
    anchors=[]
    for g in range(groups):
        members=list(range(g*4,min(count,g*4+4)))
        public=[i for i in members if i and blocks[i]['argc']<=1 and 1<=blocks[i]['low']<=4 and blocks[i]['high']==0]
        abs_entries = [i for i in public if blocks[i]['name'] == 'math::real160::bits::abs']
        anchors.append(min((abs_entries if bound else []) or public or members,
                           key=lambda i:(16+8*len(blocks[i]['relocs'])+len(blocks[i]['code']),i)))
    layout=[]
    for i,b in enumerate(blocks):
        payload=b'KRBK0164'+struct.pack('<II',i,0)+b''.join(struct.pack('<II',*r) for r in b['relocs'])+b['code']
        is_anchor=i==anchors[i//4];blen=len(payload)+32*bottom+(32*upper if is_anchor else 0)
        assert blen<=65536
        layout.append((cursor,blen,is_anchor));payloads.append(payload);cursor=align(cursor+blen);arena+=align(len(payload))
    upper_offsets=[layout[i][0]+layout[i][1]-32*upper for i in anchors]
    for i,(b,(off,blen,anchor)) in enumerate(zip(blocks,layout)):
        entries.append(struct.pack('<Q8IQ16x',off,blen,len(b['code']),16+8*len(b['relocs']),len(b['relocs']),b['argc'],b['low'],b['high'],2 if anchor else 0,upper_offsets[i//4]))
    header=struct.pack('<8s4I5Q',b'KRUPK164',3,count,leaves,1,64,first,first,cursor,arena)
    tree=[bytes(32)]*(2*leaves)
    for i in range(leaves):tree[leaves+i]=H(b'\0'+struct.pack('<I',i)+entries[i]+payloads[i]) if i<count else H(b'\2'+struct.pack('<I',i))
    for i in range(leaves-1,0,-1):tree[i]=H(b'\1'+tree[2*i]+tree[2*i+1])
    root=tree[1];blob=bytearray(cursor);blob[:64]=header;blob[64:first]=b''.join(entries)
    catalog=[]
    for i,(b,entry,payload,(off,blen,anchor)) in enumerate(zip(blocks,entries,payloads,layout)):
        proof=b'';idx=leaves+i
        for level in range(bottom):proof+=tree[idx^1];idx//=2
        if anchor:
            while idx>1:proof+=tree[idx^1];idx//=2
        assert len(payload+proof)==blen
        blob[off:off+blen]=payload+proof
        catalog.append(dict(id=i,name=b['name'],file_offset=off,block_bytes=blen,code_bytes=len(b['code']),code_offset=16+8*len(b['relocs']),relocations=b['relocs'],argc=b['argc'],low=b['low'],high=b['high'],flags=2 if anchor else 0,upper_proof_offset=upper_offsets[i//4],anchor=anchor))
    out=R/'runtime/pack164';out.mkdir(parents=True,exist_ok=True)
    (out/'math164.kpack').write_bytes(blob);(out/'provider.kru').write_text(source)
    (out/'provider.elf').write_bytes(canonical);(out/'provider.elf').chmod(0o755)
    inc=R/'compiler/pack164/catalog.inc';inc.parent.mkdir(parents=True,exist_ok=True)
    ledger = '.section .rodata\n.Lpack_header:\n.byte '+','.join(str(v) for v in header)+'\n.Lpack_root:\n.byte '+','.join(str(v) for v in root)+'\n'
    exports=set(re.findall(r'\b(math::(?:real160|disc160)::\w+::\w+)\s*\(',source))
    public = sorted((e['name'], e['id']) for e in catalog if e['name'] in exports or e['id'] == 1)
    if bound:
        (out/'CATALOG-ID').write_text(root.hex()+'\n')
        ledger += ('.set kru_pack_bound_selectors,1\n'
                   f'.set kru_pack_public_count,{len(public)}\n'
                   f'.Lpack_catalog_id: .ascii "{root.hex()}"\n.balign 8\n.Lpack_public:\n')
        ledger += ''.join(f'.long .Lpack_name{i}-.Lpack_public,{ident}\n'
                          for i,(_,ident) in enumerate(public))
        ledger += ''.join(f'.Lpack_name{i}: .asciz "{name}"\n'
                          for i,(name,_) in enumerate(public))
    else:
        (out/'CATALOG-ID').unlink(missing_ok=True)
    inc.write_text(ledger)
    manifest=dict(version=3,**meta,production_ELF_sha256=H(canonical).hex(),pack_sha256=H(blob).hex(),root=root.hex(),file_bytes=len(blob),arena_budget=arena,function_count=count,leaves=leaves,proof_depth=depth,bottom_proof_depth=bottom,upper_proof_depth=upper,shared_proof_groups=groups,first_payload_offset=first,anchor_ids=anchors,upper_proof_offsets=upper_offsets,proof_scratch_bytes=32*depth,mapping_bytes=(arena+32*depth+4095)&~4095,entries=catalog)
    assert manifest['proof_scratch_bytes']<=256
    if bound:
        manifest['selectors'] = 'public-name-or-root:id'
    (out/'catalog.json').write_text(json.dumps(manifest,indent=2)+'\n')
    (out/'FUNCTIONS.tsv').write_text('id\tfunction\targuments\n'+''.join(f"{e['id']}\t{e['name']}\t{e['argc']}\n" for e in catalog if e['name'] in exports))
    return manifest

def main():
    start=time.perf_counter();d=R/'build/pack164';d.mkdir(parents=True,exist_ok=True)
    parser=argparse.ArgumentParser();mode=parser.add_mutually_exclusive_group();mode.add_argument('--frozen-r163',type=Path);mode.add_argument('--compile',action='store_true',help='Compile the current R164 mathematics with the current pinned native compiler (default)');args=parser.parse_args()
    if args.frozen_r163:
        manifest=write_pack(*frozen_blocks(args.frozen_r163))
    else:
        manifest=build_current(d)
    dest=R/'docs/evidence'/(R/'VERSION').read_text().strip().lower()/'pack-producer';dest.mkdir(parents=True,exist_ok=True)
    (dest/'producer.json').write_text(json.dumps(dict(seconds=time.perf_counter()-start,manifest=manifest),indent=2)+'\n')
    print(json.dumps({k:manifest.get(k) for k in ['file_bytes','arena_budget','function_count','root','instrumented_ELF_identical','format_only']}))

def build_current(d):
    s=importlib.util.spec_from_file_location('capacity161',R/'tests/r161/test_capacity.py');m=importlib.util.module_from_spec(s);s.loader.exec_module(m)
    source = m.math_source()
    prefix = 'math::real160::'
    extra = [
        ('trig::atan(0u64)', 0), ('trig::atan2(0u64,4607182418800017408u64)', 0),
        ('trig::asin(0u64)', 0), ('trig::acos(4607182418800017408u64)', 0),
        ('roots::cbrt(4620693217682128896u64)', 4611686018427387904),
        ('hyperbolic::asinh(0u64)', 0), ('hyperbolic::acosh(4607182418800017408u64)', 0),
        ('hyperbolic::atanh(0u64)', 0),
    ]
    if 'fn math::real160::power::pow_full(' in (R/'stdlib/math/real160/power.kru').read_text():
        extra.append(('power::pow_full(13835058055282163712u64,4611686018427387904u64)', 4616189618054758400))
    checks = ''.join(f'assert_equal({prefix}{expression},{expected}u64);' for expression,expected in extra)
    head,main = source.rsplit('pub fn main()',1)
    main = main.replace('{','{assert_equal(r169_checks(),0);',1)
    return create_pack(d,head+'fn r169_checks()->i32{'+checks+'ret 0}\npub fn main()'+main)
if __name__=='__main__':main()
