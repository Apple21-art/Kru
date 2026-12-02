#!/usr/bin/env python3
"""Independent R163 reset review. Development-only poison images, no pin edits."""
from pathlib import Path
import hashlib, json, random, struct, subprocess, sys
R=Path(__file__).resolve().parents[4]
BASE=R.parent/'Kru-R162-Baseline'
OUT=Path(__file__).resolve().parent
BUILD=R/'build/r163-review-compiler'
BUILD.mkdir(parents=True,exist_ok=True)
sys.path.insert(0,str(R/'tests/r161'))
from ssa_capacity import hir161,rec,invoke
from ssa_semantics import loop_body

def build(label,poison=False,onepass=False):
    text=(R/'compiler/ssa/ssa37.S').read_text()
    if poison:
        fun=(R/'compiler/ssa/function161.S').read_text().replace('fn161_extract:\n','''fn161_extract:
 /* Review-only: poison every previously fully-cleared byte before each body. */
 lea rdi,[rip+fn161_core_begin]
 mov eax,0xa5
 mov ecx,OFFSET fn161_core_end-fn161_core_begin
 rep stosb
 mov dword ptr [rip+sd_enabled],1
 mov dword ptr [rip+rotate_mode],1
''',1)
        inc=BUILD/(label+'-function.S');inc.write_text(fun)
        text=text.replace('.include "compiler/ssa/function161.S"',f'.include "{inc}"')
    if onepass:
        text='.set KRU_FUSED_ONEPASS,1\n'+text
        text=text.replace('.section .bss\n','.section .bss.kru_ssa,"aw",@nobits\n.balign 4096\n',1)
    src=BUILD/(label+'.S');src.write_text(text)
    obj=BUILD/(label+'.o');exe=BUILD/(label+'.elf')
    subprocess.run(['as','--64','-I',str(R),'-o',str(obj),str(src)],check=True)
    subprocess.run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu','-o',str(exe),str(obj)],check=True)
    return exe

stage=R/'compiler/prebuilt/kru-ssa37.elf'; baseline=BASE/'compiler/prebuilt/kru-ssa37.elf'
clean=build('review-clean');poison=build('review-poison',True);onepass=build('review-onepass',False,True);pone=build('review-poison-onepass',True,True)
assert clean.read_bytes()==stage.read_bytes(),'maintained source does not reproduce frozen image'

def ok(exe,payload):
    p=invoke(exe,payload)
    assert p.returncode==0 and not p.stderr,(exe.name,p.returncode,p.stderr)
    return p.stdout

def bad(exe,payload):
    p=invoke(exe,payload)
    assert p.returncode==1 and not p.stdout,(exe.name,p.returncode,len(p.stdout))

cases=[]
for seed in range(16):
    rng=random.Random(seed)
    bodies=[];argcs=[]
    for i in range(64):
        if i%4==0:
            body=loop_body();argc=1
        elif i%4==1:
            n=rng.choice([2,3,17,63,127,255,511])
            body=[rec(7,imm=j+1) for j in range(n-2)]+[rec(1,0,imm=seed+i),rec(6,0)];argc=0
        elif i%4==2:
            body=[rec(8,a=0,imm=3),rec(1,1,imm=seed),rec(7,imm=4),rec(1,1,imm=i),rec(6,1)];argc=1
        else:
            body=[rec(1,0,imm=i),rec(6,0)];argc=0
        bodies.append(body);argcs.append(argc)
    cases.append((f'mixed-{seed}',hir161(bodies,argcs)))
# Entry node has an actual backedge plus the synthetic ABI 511 predecessor.
entry=[rec(15,0,0,1),rec(12,3,0,2),rec(8,a=3,imm=4),rec(7,imm=0),rec(6,0)]
main=[rec(1,0),rec(1,1,imm=1),rec(1,2,imm=11),rec(5,3,1,0,3),rec(6,3)]
cases.append(('synthetic511',hir161([main,entry,*[loop_body(),[rec(1,0),rec(6,0)]]*10],[0,3]+[1,0]*10)))
# Changing widths and late pair tags follows bodies with many canonical records.
maps=[bytes([2,3,2,3]+[0]*252),bytes([2,3]+[0]*254)]
cases.append(('pair',hir161([[rec(1,0,imm=17),rec(1,1,imm=23),rec(41,2,1,0,2),rec(42,3,2),rec(6,3)],[rec(40,0,1)]],[0,2],maps,[3,2],[0,3])))
# Rotate-mode opcode then scalar body then rotate; rotate_mode remains immaterial
# under the compulsory KRHIR062 pair carrier, independently checked here.
rot=[rec(1,0,imm=0x321),rec(1,1,imm=3),rec(48,2,0,1),rec(6,2)]
cases.append(('rotate-after-scalar',hir161([rot,[rec(1,0),rec(6,0)],rot],maps=[bytes([4]*3+[0]*253)]*3,returns=[4]*3)))
results=[]
for name,raw in cases:
    print('checking',name,flush=True)
    receipt=ok(stage,raw)
    assert receipt==ok(baseline,raw)==ok(poison,raw),name+' receipt drift'
    machine=ok(stage,receipt)
    assert machine==ok(baseline,receipt)==ok(poison,receipt)==ok(onepass,raw)==ok(pone,raw),name+' Machine drift'
    results.append({'name':name,'hir_bytes':len(raw),'receipt_sha256':hashlib.sha256(receipt).hexdigest(),'machine_sha256':hashlib.sha256(machine).hexdigest()})
# Late semantic faults after previously valid bodies must reject without stdout.
raw=cases[0][1]; f,n=struct.unpack_from('<II',raw,8)
mut=[]
b=bytearray(raw);b[-1]=4;mut.append(('unused-second-return',b))
b=bytearray(raw);b[16+(f-1)*8+4:16+(f-1)*8+8]=struct.pack('<I',17);mut.append(('late-argc17',b))
b=bytearray(raw);b[16+f*8+(n-1)*8:16+f*8+n*8]=rec(6,253);mut.append(('late-undefined-return',b))
rejected=[]
for name,b in mut:
    p=invoke(baseline,b)
    if p.returncode==1:
        for exe in (stage,poison,onepass,pone):bad(exe,b)
        rejected.append(name)
# Repeated independently seeded packet mutations compare acceptance, bytes and atomicity.
rng=random.Random(0x163c)
for i in range(96):
    b=bytearray(raw);off=rng.randrange(len(b));b[off]^=1<<rng.randrange(8)
    ref=invoke(baseline,b)
    for exe in (stage,poison):
        p=invoke(exe,b)
        assert (p.returncode,p.stdout)==(ref.returncode,ref.stdout),(i,off,exe)
        assert p.returncode in (0,1) and (not p.returncode or not p.stdout),(i,off,exe)
report={'frozen_ssa_sha256':hashlib.sha256(stage.read_bytes()).hexdigest(),'frozen_ssa_bytes':stage.stat().st_size,'source_reproduced':True,'poison':'all fn161_core_begin..end bytes 0xa5 before each body; sd_enabled and rotate_mode explicitly 1','all_valid_cases_receipt_and_machine_equal_R162':True,'onepass_and_poison_onepass_equal_replayed_machine':True,'cases':results,'late_atomic_rejections':rejected,'independent_seeded_HIR_mutations_R162_equal':96}
(OUT/'ssa-results.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps({k:v for k,v in report.items() if k!='cases'},sort_keys=True))
