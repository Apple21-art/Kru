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
    run(['bash','-c','root=$1; source "$root/tools/modules/resolve.sh"; kru_resolve_source "$2" "$3"','_',R,source_path,resolved])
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
    count=len(blocks);leaves=1<<(count-1).bit_length();depth=leaves.bit_length()-1
    bottom=min(depth,2);upper=depth-bottom;groups=(count+3)//4
    shared=64+64*count;cursor=shared+groups*upper*32;entries=[];payloads=[];arena=0
    for i,b in enumerate(blocks):
        payload=b'KRBK0163'+struct.pack('<II',i,0)+b''.join(struct.pack('<II',*r) for r in b['relocs'])+b['code']
        blen=len(payload)+32*bottom;assert blen<=65536
        entry=struct.pack('<Q8I24x',cursor,blen,len(b['code']),16+8*len(b['relocs']),len(b['relocs']),b['argc'],b['low'],b['high'],0)
        entries.append(entry);payloads.append(payload);cursor=align(cursor+blen);arena+=align(len(payload))
    header=struct.pack('<8s4I5Q',b'KRUPK163',2,count,leaves,1,64,shared,shared+groups*upper*32,cursor,arena)
    tree=[bytes(32)]*(2*leaves)
    for i in range(leaves):tree[leaves+i]=H(b'\0'+struct.pack('<I',i)+entries[i]+payloads[i]) if i<count else H(b'\2'+struct.pack('<I',i))
    for i in range(leaves-1,0,-1):tree[i]=H(b'\1'+tree[2*i]+tree[2*i+1])
    root=tree[1];blob=bytearray(cursor);blob[:64]=header;blob[64:64+64*count]=b''.join(entries)
    for group in range(groups):
        idx=(leaves+group*4)>>bottom;proof=b''
        while idx>1:proof+=tree[idx^1];idx//=2
        blob[shared+group*upper*32:shared+(group+1)*upper*32]=proof
    catalog=[]
    for i,(b,entry,payload) in enumerate(zip(blocks,entries,payloads)):
        proof=b'';idx=leaves+i
        for level in range(bottom):proof+=tree[idx^1];idx//=2
        off,blen=struct.unpack_from('<QI',entry);blob[off:off+blen]=payload+proof
        catalog.append(dict(id=i,name=b['name'],file_offset=off,block_bytes=blen,code_bytes=len(b['code']),code_offset=16+8*len(b['relocs']),relocations=b['relocs'],argc=b['argc'],low=b['low'],high=b['high']))
    out=R/'runtime/pack163';out.mkdir(parents=True,exist_ok=True)
    (out/'math163.kpack').write_bytes(blob);(out/'provider.kru').write_text(source)
    (out/'provider.elf').write_bytes(canonical);(out/'provider.elf').chmod(0o755)
    inc=R/'compiler/pack163/catalog.inc';inc.parent.mkdir(parents=True,exist_ok=True)
    inc.write_text('.section .rodata\n.Lpack_header:\n.byte '+','.join(str(v) for v in header)+'\n.Lpack_root:\n.byte '+','.join(str(v) for v in root)+'\n')
    manifest=dict(version=2,source_sha256=H(source.encode()).hex(),resolved_sha256=H(text.encode()).hex(),machine_sha256=H(mir).hex(),production_ELF_sha256=H(canonical).hex(),instrumented_ELF_identical=True,pack_sha256=H(blob).hex(),root=root.hex(),file_bytes=len(blob),arena_budget=arena,function_count=count,leaves=leaves,proof_depth=depth,bottom_proof_depth=bottom,upper_proof_depth=upper,shared_proof_groups=groups,shared_proof_offset=shared,proof_scratch_bytes=32*bottom,mapping_bytes=(arena+32*bottom+4095)&~4095,entries=catalog)
    (out/'catalog.json').write_text(json.dumps(manifest,indent=2)+'\n')
    exports=set(re.findall(r'\b(math::(?:real160|disc160)::\w+::\w+)\s*\(',source))
    (out/'FUNCTIONS.tsv').write_text('id\tfunction\targuments\n'+''.join(f"{e['id']}\t{e['name']}\t{e['argc']}\n" for e in catalog if e['name'] in exports))
    return manifest

def main():
    start=time.perf_counter();d=R/'build/pack163';d.mkdir(parents=True,exist_ok=True)
    s=importlib.util.spec_from_file_location('capacity161',R/'tests/r161/test_capacity.py');m=importlib.util.module_from_spec(s);s.loader.exec_module(m)
    manifest=create_pack(d,m.math_source())
    dest=R/'docs/evidence/r163/pack-producer';dest.mkdir(parents=True,exist_ok=True)
    (dest/'producer.json').write_text(json.dumps(dict(seconds=time.perf_counter()-start,manifest=manifest),indent=2)+'\n')
    print(json.dumps({k:manifest[k] for k in ['file_bytes','arena_budget','function_count','root','instrumented_ELF_identical']}))
if __name__=='__main__':main()
