"""Exercise the actual 8 MiB ELF cap, retries and single-winner publication."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json
import os
import shutil
import sys
import tempfile
from test_recurrence import CLI, OLD, Packet, ROOT, checked, matrix_value, module, run

CAP=8*1024*1024
NOTE=b'module output limit reached with recurrence lowering'
P,Q,M,B,T=17,-29,713,-123,3

def data(rec_count,fill_count,inline_count=0):
    main=Packet()
    n=main.emit(43,main.var())
    n=main.emit(19,main.var(),n,main.const(3))
    n=main.emit(2,main.var(),n,main.const(7))
    f=main.emit(5,main.var(),1,n,1)
    main.bytes(f)
    main.emit(6,main.const(19))
    funcs=[(main,0,1)]
    for i in range(rec_count):
        fn=Packet()
        arg=fn.var()
        cond=fn.emit(12,fn.var(),arg,fn.const(T));fn.jump('step',cond)
        a=fn.emit(4,fn.var(),arg,fn.const(M))
        fn.emit(6,fn.emit(2,fn.var(),a,fn.const(B)))
        fn.label('step');terms=[]
        for lag,scale in ((1,P),(2,Q)):
            x=fn.emit(3,fn.var(),arg,fn.const(lag))
            v=fn.emit(5,fn.var(),1+i,x,1)
            terms.append(fn.emit(4,fn.var(),v,fn.const(scale)))
        fn.emit(6,fn.emit(2,fn.var(),*terms))
        funcs.append((fn,1,1))
    filler=Packet()
    for i in range(16):filler.const(1000+i)
    tmp=filler.var()
    for _ in range(100):filler.emit(5,tmp,1+rec_count+fill_count,0,16)
    filler.emit(6,tmp)
    leaf=Packet()
    for _ in range(16):leaf.var()
    leaf.emit(6,15)
    funcs.extend([(filler,0,1)]*fill_count+[(leaf,16,1)])
    if inline_count:
        target=len(funcs)+inline_count
        loop=Packet();x=loop.emit(43,loop.var());j=loop.const(0);end=loop.const(4);one=loop.const(1)
        loop.label('head');ok=loop.emit(12,loop.var(),j,end);loop.jump('exit',ok)
        loop.emit(5,x,target,x,1);loop.emit(2,j,j,one);loop.jump('head')
        loop.label('exit');loop.emit(6,x)
        mix=Packet();value=mix.var()
        for i in range(5):
            mix.emit(20,value,value,mix.const(i*313+37))
            mix.emit(4,value,value,mix.const(31))
        mix.emit(6,value)
        funcs.extend([(loop,0,1)]*inline_count+[(mix,1,1)])
    return module(funcs)

def main(d):
    def sample(cc,r,f,loops=0):
        stem=cc.parent.name+'-'+str(r)+'-'+str(f)+'-'+str(loops)
        src=d/(stem+'.ir');src.write_bytes(data(r,f,loops))
        out=d/(stem+'.elf')
        checked([cc,'cfg-native',src,out])
        return out.stat().st_size
    current,old=CLI,OLD
    a=sample(old,1,0);b=sample(current,1,0)
    gain=sample(current,2,0)-b
    prior=sample(old,2,0)-a
    fill=sample(old,1,1)-a
    assert gain>prior and sample(current,1,1)-b==fill
    # Vary the number of distinct self-recursive definitions until the
    # old image fits but the larger specialization crosses the real cap.
    for r in range(2,2048):
        old_prefix=a+(r-1)*prior
        f=(CAP-old_prefix)//fill
        if 0<f and b+(r-1)*gain+f*fill>CAP and r+f+2<=4096:break
    else:raise AssertionError('no feasible boundary fixture')
    src=d/'edge.ir';src.write_bytes(data(r,f))
    reference=d/'r306.elf';out=d/'r307.elf'
    checked([old,'cfg-native',src,reference])
    trial=run([current,'cfg-native',src,out])
    assert trial.returncode==0 and not trial.stdout and trial.stderr.count(NOTE)==1,trial
    expected=reference.read_bytes()
    assert len(expected)==old_prefix+f*fill and expected==out.read_bytes()
    for data_in in (b'',b'\0',b'\x01',b'\xff'):
        n=7+((data_in[0] if data_in else -1)&3)
        q=run([out],data_in)
        assert (q.returncode,q.stdout,q.stderr)==(19,matrix_value(n,T,P,Q,M,B,0xffffffff).to_bytes(4,'little'),b'')
    dest=d/'shared.elf'
    with ThreadPoolExecutor(max_workers=3) as pool:
        attempts=list(pool.map(lambda _:run([current,'cfg-native',src,dest]),range(3)))
    assert sum(c.returncode==0 for c in attempts)==1 and dest.read_bytes()==expected
    # At one additional filler, both the optimized and general images exceed the cap.
    src.write_bytes(data(r,f+1))
    for cc in (old,current):
        rejected=d/('reject'+cc.parent.name)
        q=run([cc,'cfg-native',src,rejected])
        assert q.returncode>0 and q.stderr and not q.stdout and not os.path.lexists(rejected)
        if cc==current:assert q.stderr.count(NOTE)==1
    # A second profile crosses the same cap even after disabling just
    # recurrence lowering. The independent earlier inlining retry must run
    # next, preserving the image accepted by the frozen R306 driver.
    plain=next((ROOT/'.kru-releases').glob('r303-*'))/'kru'
    r2=4
    # Two or more callers enable the shared byte-read helper. Calibrate
    # within that layout so the measured per-caller sizes stay linear.
    plain_two=sample(plain,r2,0,2)
    generic_two=sample(old,r2,0,2)
    plain_step=sample(plain,r2,0,3)-plain_two
    inlined_step=sample(old,r2,0,3)-generic_two
    assert inlined_step>plain_step>0
    for loops in range(3,1000):
        subtotal=plain_two+(loops-2)*plain_step
        fills=(CAP-subtotal)//fill
        if fills>0 and generic_two+(loops-2)*inlined_step+fills*fill>CAP:break
    else:raise AssertionError('could not construct a two-retry module')
    src=d/'both.ir';src.write_bytes(data(r2,fills,loops))
    prior=d/'double-r306';latest=d/'double-r307'
    prev=run([old,'cfg-native',src,prior])
    curr=run([current,'cfg-native',src,latest])
    inline=b'using original call graph'
    assert curr.returncode==prev.returncode==0 and prev.stderr.count(inline)==1,(curr,prev)
    assert not curr.stdout and curr.stderr.count(NOTE)==1 and curr.stderr.count(inline)==1
    assert curr.stderr.index(NOTE)<curr.stderr.index(inline)
    assert latest.read_bytes()==prior.read_bytes()
    assert latest.stat().st_size==subtotal+fills*fill
    proc=run([latest],b'\x02')
    assert (proc.returncode,proc.stdout,proc.stderr)==(19,matrix_value(9,T,P,Q,M,B,0xffffffff).to_bytes(4,'little'),b'')
    print(json.dumps({'actual_elf_cap':CAP,'weighted_functions':r,'filler_functions':f,
                      'r306_and_retried_bytes':len(expected),'without_retry_bytes':b+(r-1)*gain+f*fill,
                      'two_distinct_retries':2,'two_retry_final_bytes':latest.stat().st_size,'inline_callers_in_second_case':loops,
                      'over_cap_rejections':2,'simultaneous_publishers':3,'publication_winners':1},indent=2))

if __name__=='__main__':
    d=Path(tempfile.mkdtemp(prefix='kru307-real-limit-'))
    try:main(d)
    except BaseException:
        print('Retained boundary case at',d,file=sys.stderr)
        raise
    else:shutil.rmtree(d)
