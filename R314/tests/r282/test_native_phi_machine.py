#!/usr/bin/env python3
"""Independent R282 Machine edge-block semantic oracle (offline tests only).

The production implementation is standalone Linux x86-64 assembly.
This test executes the ACTUAL relocated-independent x86 fragment in a new
executable mmap with an isolated frame and checks simultaneous PHI semantics.
"""
from __future__ import annotations
import ctypes, mmap, random, struct, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BIN = Path(sys.argv[1]).resolve() if len(sys.argv)>1 else ROOT/'.kru-current/kru-phi-machine'
CLI = ROOT/'.kru-current/kru'
LOWER = ROOT/'.kru-current/kru-phi-edge-lower'
checks=0

def check(condition, note):
    global checks
    checks += 1
    if not condition:
        raise AssertionError(note)

def run(args, data=None, timeout=15):
    return subprocess.run([str(x) for x in args], input=data, capture_output=True, timeout=timeout)

def ksed(rows):
    return b'KSED280!'+struct.pack('<II',1,len(rows))+b''.join(struct.pack('<7I',*r) for r in rows)

def parse(packet):
    check(packet[:8]==b'KMCF282!','machine magic')
    check(len(packet)>=48,'machine header length')
    version,fn,pred,succ,split,kind,slots,moves,frame,code_len=struct.unpack_from('<10I',packet,8)
    check(version==1,'machine version')
    check(kind==(1 if split else 2),'split classification')
    check(slots>=2 and slots<=8194,'layout bound')
    check(frame==((slots*8+15)&~15),'aligned frame bytes')
    check(moves<=8192,'move bound')
    check(10+8*moves<=code_len<=10+14*moves,'code length bounds')
    check(len(packet)==48+8*slots+12*moves+code_len,'packet byte count')
    layout=[struct.unpack_from('<II',packet,48+8*i) for i in range(slots)]
    ordered=[struct.unpack_from('<III',packet,48+8*slots+12*i) for i in range(moves)]
    code=packet[-code_len:]
    check(code[:2]==b'\x41\x53','must save scratch GPR')
    check(code[-8:]==b'\x41\x5b\xe9\0\0\0\0\xc3','must restore GPR and carry jmp relocation')
    check(layout[-2:]==[(0xfffffffe,1),(0xfffffffd,2)],'scratch layouts')
    for d,s,b in ordered:
        check(1<=d<=slots and 1<=s<=slots,'out-of-bounds frame reference')
        check(layout[d-1][1]==b and layout[s-1][1]==b,'bank mismatch')
    cursor=2
    for j,(d,s,b) in enumerate(ordered):
        for slot,opcode in ((s,0x8b),(d,0x89)):
            width=1 if slot<=16 else 4
            want=(bytes((0x4c,opcode,0x5d if width==1 else 0x9d))+
                  (-8*slot).to_bytes(width,'little',signed=True))
            op=code[cursor:cursor+len(want)]
            check(op==want,('incorrect x86 encoding',j,op.hex()))
            cursor+=len(want)
    check(cursor==len(code)-8,'unexpected encoded instruction length')
    return (fn,pred,succ,split,kind,slots,moves,frame,layout,ordered,code)

def execute_code(code, frame_bytes, values):
    # Callable wrapper: push rbp; mov rbp,rdi; call fragment; pop rbp; ret.
    # Fragment has a zero-displacement jmp to a final RET for this test.
    wrapper=b'\x55\x48\x89\xfd\xe8\x02\x00\x00\x00\x5d\xc3'
    blob=wrapper+code
    size=(len(blob)+4095)&~4095
    region=mmap.mmap(-1,size,prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    memory=ctypes.create_string_buffer(frame_bytes+32)
    upper=ctypes.addressof(memory)+frame_bytes
    for j,v in enumerate(values,1):
        ctypes.c_uint64.from_address(upper-8*j).value=v
    region.write(blob)
    fptr=ctypes.addressof(ctypes.c_ubyte.from_buffer(region))
    try:
        ctypes.CFUNCTYPE(None,ctypes.c_void_p)(fptr)(upper)
        result=[ctypes.c_uint64.from_address(upper-8*j).value for j in range(1,len(values)+1)]
    finally:
        region.close()
    return result

def oracle(rows,index,label,check_native=True):
    raw=ksed(rows)
    native=run([BIN,str(index)],raw)
    check(native.returncode==0,('R282 rejected valid manifest',label,native.returncode,native.stderr))
    fn,pred,succ,split,kind,slots,moves,frame,layout,ordered,code=parse(native.stdout)
    target=rows[index]
    check((fn,pred,succ,split)==target[:4],('wrong selected edge',label))
    chosen=[r for r in rows if r[:4]==target[:4]]
    dsts=[r[4] for r in chosen]
    check(len(dsts)==len(set(dsts)),('invalid test, repeated dst',label))
    # Stable all-edge per-function slot allocation, even for identities that
    # the selected edge does not itself use.
    fn_ids={v:r[6] for r in rows if r[0]==fn for v in (r[4],r[5])}
    check({v:b for v,b in layout[:-2]}==fn_ids,('incomplete function identity graph',label))
    check(len(layout)==len(fn_ids)+2,'incorrect spill allocation')
    if len(rows)<200:
        lower=run([LOWER,str(index)],raw)
        check(lower.returncode==0,'R280 scheduler rejected input')
        n=struct.unpack_from('<I',lower.stdout,12)[0]
        original=[struct.unpack_from('<III',lower.stdout,16+12*j) for j in range(n)]
        ids={v:j+1 for j,(v,_) in enumerate(layout)}
        check(ordered==[(ids[d],ids[s],b) for d,s,b in original],('scheduler plan changed',label))
    if check_native:
        rng=random.Random(0x282 ^ index ^ len(rows))
        values=[rng.getrandbits(64) for _ in layout]
        initial={v:values[j] for j,(v,b) in enumerate(layout)}
        expected=values[:]
        for r in chosen:
            idx=next(i for i,(v,_) in enumerate(layout) if v==r[4])
            expected[idx]=initial[r[5]]
        observed=execute_code(code,frame,values)
        check(observed[:-2]==expected[:-2],('machine bytes changed simultaneous semantics',label,chosen,ordered))
    return native.stdout

def reject(data,index='0',msg='bad packet'):
    p=run([BIN,index],data)
    check(p.returncode==64 and not p.stdout,(msg,p.returncode,len(p.stdout)))

def main():
    r=random.Random(282)
    fixtures=[
        ([(0,12,15,113,8,1,1),(0,12,15,113,9,2,1),(0,13,15,0,8,3,1)],0,'critical-join'),
        ([(0,0,3,0,3,1,1),(0,1,3,0,3,2,1),(0,3,6,0,4,3,1)],2,'multiple-edges'),
        ([(0,1,2,0,4,5,1),(0,1,2,0,5,4,1)],0,'GPR-swap'),
        ([(0,1,2,0,4,5,2),(0,1,2,0,5,4,2)],1,'XMM-swap'),
        ([(0,1,2,0,4,5,1),(0,1,2,0,5,4,1),(0,1,2,0,8,9,2),(0,1,2,0,9,8,2)],2,'mixed-cycles'),
        ([(4,10,20,8,0xfffffffc,0xffff0000,1),(4,10,20,8,0xffff0000,0xfffffffc,1)],0,'full-u32-IDs'),
    ]
    for rows,index,label in fixtures:
        oracle(rows,index,label)
    for t in range(250):
        c=r.randrange(1,55)
        ids=r.sample(range(1,2**24),c)
        banks={v:r.choice([1,2]) for v in ids}
        rows=[]
        for i,d in enumerate(ids):
            same=[j for j in ids if banks[j]==banks[d]]
            s=r.choice(same) if r.random()<0.84 else d+50000000
            banks[s]=banks[d]
            # Alternating edges with critical and normal edge groups.
            group=i%r.randrange(1,5)
            rows.append((3,12+group,30+group,100+group if group%2 else 0,d,s,banks[d]))
        # Avoid a repeated destination in the same group (ids unique).
        oracle(rows,r.randrange(len(rows)),f'random-{t}',check_native=True)
    # Probe a real compiler's SSA32 graphs, including a critical edge and
    # loop PHIs, not just synthetic data fed to the standalone scheduler.
    examples=[
        ('critical','''struct P{x:i32,y:i32}
fn f(n:i32)->P{var a:i32=2;if(n>0){a=9;}ret P{x:a,y:a+1};}
fn main()->i32{let p:=f(1);ret p.x+p.y;}''',19),
        ('loop','''struct P{x:i32,y:i32}
fn f(n:i32)->P{var a:i32=0;for i in 0..n{a=a+i;}ret P{x:a,y:3};}
fn main()->i32{let p:=f(4);ret p.x+p.y;}''',9),
        ('float','''struct P{x:f64,y:i32}
fn f(n:i32)->P{var d:f64=float64(4);if n>0{d=float64(8);}ret P{x:d,y:7};}
fn main()->i32{let p:=f(2);ret p.y+(p.x==float64(8));}''',8),
    ]
    with tempfile.TemporaryDirectory(prefix='kru_r282_') as td:
        p=Path(td)
        for name,source,status in examples:
            src=p/(name+'.kru'); src.write_text(source)
            proc=run([CLI,'ssa-edge-native',src,p/(name+'.elf')])
            check(proc.returncode==0,(name,'actual compile rejected'))
            check(run([p/(name+'.elf')]).returncode==status,(name,'actual ELF wrong status'))
            data=proc.stdout
            check(data[:8]==b'KSED280!','actual KSED absent')
            n=struct.unpack_from('<I',data,12)[0]
            rows=[struct.unpack_from('<7I',data,16+28*i) for i in range(n)]
            check(n>0,(name,'no PHI edges'))
            index=next((i for i,v in enumerate(rows) if v[3]),0)
            oracle(rows,index,'actual-'+name)
    # Scheduler stress, 4096-move cycle including 32-bit SSA identities.
    rows=[(7,100,101,123,100000+i,100000+(i+1)%4096,1) for i in range(4096)]
    oracle(rows,777,'4096-cycle')
    raw=ksed([(0,10,12,0,10,11,1)])
    reject(b'',msg='empty')
    reject(raw[:15],msg='truncated')
    reject(raw[:-1],msg='truncated record')
    reject(raw+b'z',msg='trailing garbage')
    reject(b'KSED281!'+raw[8:],msg='invalid magic')
    reject(raw[:8]+struct.pack('<I',2)+raw[12:],msg='invalid version')
    reject(raw,'-1',msg='negative index')
    reject(raw,'1',msg='out-of-range index')
    reject(raw,'4096',msg='index capacity')
    reject(ksed([(0,10,12,0,10,11,1),(0,10,12,0,10,11,2)]),msg='mixed SSA bank')
    reject(ksed([(0,10,12,0,10,11,1),(0,10,12,0,10,11,1)]),msg='duplicate destination')
    reject(ksed([(0,10,12,0,0,11,1)]),msg='zero SSA id')
    reject(ksed([(0,10,12,0,0xfffffffe,11,1)]),msg='reserved SSA id')
    reject(ksed([(0,10,12,0,10,11,3)]),msg='bad bank')
    print(f'R282 native Machine-CFG PHI copy codegen: {checks:,} assertions passed')

if __name__=='__main__':
    main()
