"""Exact values, ordered effects, decline cases, foreign ABI, and emitted code checks."""
from collections import Counter
from pathlib import Path
import json
import os
import random
import resource
import shutil
import struct
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r305'))
from test_capacity import CLI, MODES, Packet, compile_file, module, run
from test_external_abi import checked, host_assembly, probe_compiler
OLD=next((ROOT/'.kru-releases').glob('r306-*'))/'kru'
COUNT=Counter()

def matrix_value(n,t,p,q,m,b,mask):
    if n<t:return (m*n+b)&mask
    # Power a companion matrix on a vector, least significant bit first.
    a,c,d,e=p,q,1,0
    x,y=(m*(t-1)+b)&mask,(m*(t-2)+b)&mask
    k=n-t+2
    while k:
        if k&1:x,y=(a*x+c*y)&mask,(d*x+e*y)&mask
        a,c,d,e=(a*a+c*d)&mask,(a*c+c*e)&mask,(d*a+e*d)&mask,(d*c+e*e)&mask
        k//=2
    return y

def fixture(tag,p,q,m,b,t,small,large,*,kind='pure',reverse=False,pad=0):
    width=64 if tag in (2,3) else 32
    mask=(1<<width)-1
    upper=1<<(width-1)
    def typed(n):
        n &= mask
        return n-(mask+1) if tag in (1,2) and n>=upper else n
    outer,fn,helper=Packet(),Packet(),Packet()
    outer.var(tag)
    sel=outer.emit(43,outer.var())
    outer.jump('small',sel)
    outer.const(large,tag,0);outer.jump('join')
    outer.label('small');outer.const(small,tag,0)
    outer.label('join')
    got=outer.emit(5,outer.var(tag),1,0,1)
    outer.bytes(got)
    trailer=outer.emit(43,outer.var())
    outer.emit(38,outer.var(),outer.emit(19,outer.var(),trailer,outer.const(255)))
    outer.emit(6,outer.const(19))
    formal=fn.var(tag)
    def effects(place):
        if kind==place+'_write' or kind==place+'_trap':
            fn.emit(38,fn.var(),fn.const({'entry':69,'base':66,'step':83}[place]))
        if kind==place+'_read':fn.emit(43,fn.var())
        if kind==place+'_trap':fn.emit(22,fn.var(),fn.const(1),fn.const(32))
    effects('entry')
    for _ in range(pad):fn.emit(11,fn.var(tag),formal)
    limit=fn.const(t,tag)
    pred=fn.emit({1:12,2:24,3:33,4:37}[tag],fn.var(),formal,limit)
    fn.jump('step',pred)
    effects('base')
    base=fn.emit(2,fn.var(tag),fn.emit(4,fn.var(tag),formal,fn.const(m,tag)),fn.const(b,tag))
    if kind=='guard_value':base=fn.emit(2,fn.var(tag),base,pred)
    if kind=='nonlinear_base':base=fn.emit(4,fn.var(tag),base,formal)
    fn.emit(6,base)
    fn.label('step')
    effects('step')
    if kind=='extra_block':fn.jump('cont');fn.label('cont')
    coeff={}
    for lag in ((2,1) if reverse else (1,2)):
        delta=1 if kind=='same_lag' else (3 if kind=='lag3' and lag==2 else lag)
        if reverse:
            x=fn.emit(2,fn.var(tag),fn.const(-delta,tag),formal)
        else:x=fn.emit(3,fn.var(tag),formal,fn.const(delta,tag))
        x=fn.emit(11,fn.var(tag),x)
        value=fn.emit(5,fn.var(tag),2 if kind=='other_callee' and lag==1 else 1,x,1)
        coeff[lag]=fn.emit(4,fn.var(tag),value,fn.const(p if lag==1 else q,tag))
    result=fn.emit(4 if kind=='nonlinear_combine' else 2,fn.var(tag),coeff[1],coeff[2])
    if kind=='extra_n':result=fn.emit(2,fn.var(tag),formal,result)
    if kind=='bias':result=fn.emit(2,fn.var(tag),result,fn.const(93,tag))
    fn.emit(6,result)
    helper.var(tag);helper.emit(6,0)
    units=[(outer,0,1),(fn,1,tag)]
    if kind=='other_callee':units.append((helper,1,tag))
    raw=module(units)
    def expected(data):
        it=iter(data)
        n=typed(small if next(it,-1)==0 else large)
        output=bytearray()
        class Trap(Exception):pass
        def effect(where):
            if kind==where+'_read':next(it,-1)
            if kind in (where+'_write',where+'_trap'):output.append({'entry':69,'base':66,'step':83}[where])
            if kind==where+'_trap':raise Trap
        def tree(n):
            effect('entry')
            if n<t:
                effect('base')
                v=(n*m+b)&mask
                if kind=='guard_value':v+=1
                if kind=='nonlinear_base':v*=n
                return v&mask
            effect('step');terms={}
            for i in ((2,1) if reverse else (1,2)):
                lag=1 if kind=='same_lag' else (3 if kind=='lag3' and i==2 else i)
                x=typed(n-lag)
                terms[i]=(x if kind=='other_callee' and i==1 else tree(x))*(p if i==1 else q)
            f=terms[1]*terms[2] if kind=='nonlinear_combine' else terms[1]+terms[2]
            return (f+(n if kind=='extra_n' else 93 if kind=='bias' else 0))&mask
        try:
            if kind=='pure':
                v=matrix_value(n,t,p,q,m,b,mask)
                if n-t<18:assert v==tree(n)
            else:v=tree(n)
        except Trap:return 101,bytes(output)
        return 19,bytes(output)+v.to_bytes(width//8,'little')+bytes([next(it,255)])
    return raw,expected,typed,lambda n:matrix_value(typed(n),t,p,q,m,b,mask)

def external(d,image,rows,tag,oracle):
    width=64 if tag in (2,3) else 32
    mask=(1<<width)-1
    lo,size=rows[1]
    asm=host_assembly(image,[rows[0],rows[1],(lo+size,0)],[tag])
    asm=asm[:asm.index('jmp check_alignment')]+asm[asm.index('.globl guarded_call'):]
    (d/'guard.S').write_text(asm)
    vals=[0,1,2,3,7,8,15,16,31,32,63,64,(1<<(width-1))-1,1<<(width-1),mask]
    rng=random.Random(917+tag)
    vals.extend(range(97))
    for bit in range(1,width):
        vals.extend(((1<<bit)-1,1<<bit,(1<<bit)+1))
    vals.extend(rng.getrandbits(width) for _ in range(32))
    vals=list(dict.fromkeys(vals))
    lines=['#include <stdint.h>',f'extern uint{width}_t guarded_call(uint{width}_t);','int main(void){']
    for i,n in enumerate(vals):
        lines.append(f'if(guarded_call(UINT{width}_C(0x{n:x}))!=UINT{width}_C(0x{oracle(n):x}))return {i%254+1};')
    (d/'host.c').write_text('\n'.join(lines+['return 0;}']))
    for cc in (os.getenv('KRU_BENCH_GCC','gcc'),os.getenv('KRU_BENCH_CLANG','clang')):
        checked([cc,'-O2',d/'host.c',d/'guard.S','-o',d/'host'])
        checked([d/'host'])
        COUNT['foreign_abi_calls']+=len(vals)

def exercise(d,probe,name,tag,case,eligible,*,large_slow=False,ffi=False,weights=None):
    p=d/name;p.mkdir()
    raw,expected,typed,oracle=case
    src=p/'in.ir';src.write_bytes(raw)
    vectors=[b'\0\x80ABCDE',b'\0',b'\x01\x00\xffAB',b'']
    for opt in ([],['--stack-only']):
        label='stack' if opt else 'gpr'
        prod=p/label
        for mode in (('cfg-native','emit-cfg-alloc') if opt else MODES):
            target=prod if mode=='cfg-native' else p/(label+mode)
            new=compile_file(CLI,mode,src,target,opt)
            frozen=p/('old'+label+mode)
            old=compile_file(OLD,mode,src,frozen,opt)
            if mode!='cfg-native' or opt or not eligible:
                assert new==old,(name,label,mode)
                COUNT['unchanged_images_or_reports']+=1
            else:
                assert new!=old,(name,'rule declined unexpectedly')
                profiled=p/'profiled'
                rows=list(struct.iter_unpack('<II',checked([probe,src,profiled,'--cfg-native'])))
                assert new==profiled.read_bytes()
                off,size=rows[1]
                body=p/'body';body.write_bytes(new[off:off+size])
                insns=checked(['objdump','--no-show-raw-insn','-D','-b','binary','-m','i386:x86-64','-M','intel',body]).decode()
                ops=[s.split(':',1)[1].split()[0] for s in insns.splitlines() if s[:1]==' ' and ':' in s]
                assert 'bsr' in ops and 'bt' in ops and ops.count('ret')==2 and not {'call','push','pop'}&set(ops)
                if weights is not None:
                    cheap={2,3,4,5,8,9}
                    a,b=weights
                    unit=(a,b)==(1,1)
                    assert ('cmovb' in ops or 'cmovae' in ops)==(unit or (a in cheap and b in cheap)),(name,insns)
                    for reg,w in [('r10',a),('r11',b)]:
                        assert (reg in insns)==(not unit and w not in cheap),(name,reg,insns)
                    COUNT['instruction_selection_profiles']+=1
                COUNT['recognized_production_bodies']+=1
                if ffi:external(p,prod,rows,tag,oracle)
            if mode!='cfg-native':continue
            for exe in (prod,frozen):
                for data in vectors:
                    if large_slow and data[:1]!=b'\0' and (exe==frozen or opt):continue
                    status,want=expected(data)
                    def limit_stack():resource.setrlimit(resource.RLIMIT_STACK,(131072,131072))
                    r=run([exe],data,preexec_fn=limit_stack)
                    assert (r.returncode,r.stdout,r.stderr)==(status,want,b''),(name,label,data,r,want)
                    COUNT['whole_output_executions']+=1
                    if status==101:COUNT['traps_checked']+=1
    COUNT['valid_modules']+=1

def main(d):
    probe=probe_compiler(d)
    for tag in (1,2,3,4):
        width=64 if tag in (2,3) else 32
        values=[(1,1,1,0,2),(5,3,13,7,5),(-3,11,0,1,7),(0,1,-1,65537,2),(1,0,-3,-1,15),
                (0,0,0,-1,2),(-1,-1,2,3,2),(127,-129,7,-3,2147483647),
                ((1<<(width-1))-1,1<<(width-1),1,-13,9)]
        for j,(a,b,m,c,t) in enumerate(values):
            small=t+6 if t<100 else t-1
            hi=(1<<width)-1 if tag in (3,4) else (1<<(width-1))-1
            case=fixture(tag,a,b,m,c,t,small,hi,reverse=bool(j%2))
            exercise(d,probe,f'wide-{tag}-{j}',tag,case,True,large_slow=True,ffi=j in (0,1,7,8))
        # Exercise the signed/unsigned boundary directly with the old machine-code reference.
        small=-(1<<(width-1)) if tag in (1,2) else 0
        exercise(d,probe,f'base-{tag}',tag,fixture(tag,13,7,17,-123,9,small,17),True)
    rng=random.Random(307093)
    for i in range(48):
        tag=(1,2,3,4)[i%4]
        p,q,m,b=[rng.randint(-131072,131071) for _ in range(4)]
        t=rng.randint(2,30)
        exercise(d,probe,f'random-{i}',tag,fixture(tag,p,q,m,b,t,t+rng.randrange(9),t+rng.randrange(12),reverse=bool(i%2)),True)
    # Strength reduction in the four hot multiplication sites. Cover all
    # shifts and LEAs in both operands, both-template selection and full-width
    # weights that share low bits with the whitelist.
    pairs=[(a,b) for a in (2,3,4,5,8,9) for b in (2,3,4,5,8,9)]
    pairs += [(1,1),(5,7),(-3,2),(0,4),(8,0),(6,9),(9,10),(3,(1<<32)+5),((1<<32)+3,5),(-1,-1)]
    for i,(a,b) in enumerate(pairs):
        tag=3 if i%2==0 or max(a,b)>0xffffffff else 4
        high=(1<<(64 if tag==3 else 32))-1
        exercise(d,probe,f'strength-{i}',tag,fixture(tag,a,b,3,7,2,12,high),True,large_slow=True,weights=(a,b))
    for i,kind in enumerate(('entry_read','base_read','step_read','entry_write','base_write','step_write',
             'entry_trap','base_trap','step_trap','guard_value','extra_block','nonlinear_base','nonlinear_combine',
             'same_lag','lag3','other_callee','extra_n','bias')):
        exercise(d,probe,kind,1,fixture(1,3,2,1,7,4,2,8,kind=kind,reverse=bool(i%2)),False)
    for tag in (3,4):
        exercise(d,probe,'high-threshold'+str(tag),tag,fixture(tag,5,3,2,7,1<<31,9,127),False)
    for t in (0,1):
        exercise(d,probe,'unsafe-threshold'+str(t),1,fixture(1,3,-2,1,1,t,-1,7),False)
    raw=fixture(1,5,7,1,3,2,1,8)[0]
    first,n=struct.unpack_from('<II',raw,32)
    length=2+sum(2 if struct.unpack_from('<I',raw,48+20*i)[0]==5 else 1 for i in range(first,first+n))
    for target in (63,64,65):
        exercise(d,probe,'limit'+str(target),1,fixture(1,5,7,1,3,2,1,8,pad=target-length),target<=64)
    for key,off,value in [('callee-arity',40,17),('outside-function',36,n+1),('return-register',48+20*(first+n-1)+4,0xffffffff)]:
        src=d/(key+'.ir');bad=bytearray(raw)
        struct.pack_into('<I',bad,off,value);src.write_bytes(bad)
        for mode in MODES:
            out=d/(key+mode)
            r=run([CLI,mode,src,out])
            assert r.returncode>0 and r.stderr and not r.stdout and not os.path.lexists(out)
            COUNT['diagnosed_rejections']+=1
    print(json.dumps(COUNT,indent=2))

if __name__=='__main__':
    folder=Path(tempfile.mkdtemp(prefix='kru307-recurrence-'))
    try:main(folder)
    except BaseException:
        print('Failed fixture retained at',folder,file=sys.stderr)
        raise
    else:shutil.rmtree(folder)
