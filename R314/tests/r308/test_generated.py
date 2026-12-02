"""Seeded differential tests for branching integer loops and redefined locals."""
from pathlib import Path
import json
import random
import shutil
import tempfile
from test_tables import CLI, PREVIOUS, Packet, WIDTH, compile_file, driver, module, run


def program(rng, tag):
    f=Packet()
    arg=f.var(tag)
    width=WIDTH[tag]
    wide=width==64
    mask=(1<<width)-1
    and_, xor_, or_ = (26,27,28) if wide else (19,20,21)
    shl, sar, shr = (29,30,34) if wide else (22,23,41)
    bound_mask=rng.choice([7,15,31,63,127])
    bound=f.emit(and_,f.var(tag),arg,f.const(bound_mask,tag))
    i=f.const(0,tag)
    seed=[rng.randint(-200,200) for _ in range(3)]
    slots=[f.const(x,tag) for x in seed]
    one=f.const(1,tag)
    cond=f.var()
    shift=rng.choice([0,1,3,7,width-1])
    shift_slot=f.const(shift,tag)
    threshold=rng.randrange(2,7)
    pivot=f.const(threshold,tag)
    f.label("head")
    lt={1:12,2:24,3:33,4:37}[tag]
    f.emit(lt,cond,i,bound)
    f.jump("end",cond)
    f.emit(lt,cond,i,pivot)
    f.jump("late",cond)
    branches=[]
    for arm in range(2):
        if arm:
            f.label("late")
        history=[]
        for _ in range(rng.randint(3,8)):
            op=rng.choice(["+","-","*","^","&","|","<<",">>","sar","copy"])
            dst,src,other=(rng.randrange(3) for _ in range(3))
            codes={"+":2,"-":3,"*":4,"^":xor_,"&":and_,"|":or_,"<<":shl,">>":shr,"sar":sar,"copy":11}
            right=shift_slot if op in ("<<",">>","sar") else slots[other]
            f.emit(codes[op],slots[dst],slots[src],0 if op=="copy" else right)
            history.append((op,dst,src,other))
        if not arm:
            f.jump("merge")
        branches.append(history)
    f.label("merge")
    f.emit(2,i,i,one)
    f.jump("head")
    f.label("end")
    f.emit(14 if wide else 9,cond,slots[0],slots[1])
    f.jump("unequal",cond)
    f.emit(2,slots[2],slots[2],one)
    f.label("unequal")
    f.emit(6,slots[2])

    def oracle(n):
        values=[x&mask for x in seed]
        for i in range(n&bound_mask):
            for op,dst,src,other in branches[int(i>=threshold)]:
                a,b=values[src],values[other]
                signed=a if a<(1<<(width-1)) else a-mask-1
                values[dst]={"+":a+b,"-":a-b,"*":a*b,"^":a^b,"&":a&b,"|":a|b,
                             "<<":a<<shift,">>":a>>shift,"sar":signed>>shift,"copy":a}[op]&mask
        return (values[2]+(values[0]==values[1]))&mask
    return f,oracle


def main(folder):
    rng=random.Random(30899401)
    cases=executions=0
    for tag in WIDTH:
        for j in range(16):
            f,oracle=program(rng,tag)
            wd=folder/f"{tag}-{j}"
            wd.mkdir()
            src=wd/"case.ir"
            src.write_bytes(module([(driver(tag),0,1),(f,1,tag)]))
            release=compile_file(CLI,"cfg-native",src,wd/"new")
            baseline=compile_file(PREVIOUS,"cfg-native",src,wd/"old")
            assert release!=baseline,wd
            compile_file(CLI,"cfg-native",src,wd/"stack",["--stack-only"])
            for n in (*range(33),33,47,63,64,127,128,255):
                expected=oracle(n).to_bytes(WIDTH[tag]//8,"little")
                for exe in ("new","old","stack"):
                    got=run([wd/exe],bytes([n]))
                    assert (got.returncode,got.stdout,got.stderr)==(19,expected,b""),(wd,n,exe,got,expected)
                    executions+=1
            cases+=1
    print(json.dumps({"seed":30899401,"generated_programs":cases,"exact_output_executions":executions},indent=2))


if __name__=="__main__":
    wd=Path(tempfile.mkdtemp(prefix="kru308-generated-"))
    try:
        main(wd)
    except BaseException:
        print("Failing inputs retained at",wd)
        raise
    else:
        shutil.rmtree(wd)
