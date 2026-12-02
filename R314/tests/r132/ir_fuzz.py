#!/usr/bin/env python3
"""Development-only typed-IR fuzzing with explicit non-crash safety oracle.
Mutations can remain syntactically valid: acceptance is recorded, not called a bug.
"""
import argparse, concurrent.futures, hashlib, json, random, subprocess, tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'compiler/prebuilt/kru-source37.elf'
SSA=ROOT/'compiler/prebuilt/kru-ssa37.elf'
MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'
KRU=ROOT/'kru'
PROGRAM='''struct Pair{x:i32,y:u64}
fn make()->Pair {let p:=Pair{x:-2147483647i32,y:18446744073709551615u64};ret p}
fn pass(p:Pair)->Pair {ret p}
pub fn main()->i32{let x:=pass(make());assert_equal(x.x,-2147483647i32);assert_equal(x.y,18446744073709551615u64);ret 0}
'''

def proc(exe,blob):
    try:
        p=subprocess.run([str(exe)],input=blob,capture_output=True,timeout=4)
        return {'code':p.returncode,'out':len(p.stdout),'err':p.stderr[:120].decode('utf8','replace')}
    except subprocess.TimeoutExpired:
        return {'code':None,'out':0,'err':'TIMEOUT'}

def mutate(blob,seed):
    r=random.Random(seed);b=bytearray(blob)
    style=seed%8
    if style==0:
        # guaranteed invalid structural truncation
        b=b[:r.randrange(0,min(len(b),1000))]
    elif style==1:
        b[r.randrange(8)]=r.getrandbits(8)
    elif style==2:
        b[8:12]=r.getrandbits(32).to_bytes(4,'little')
    elif style==3:
        b[12:16]=r.getrandbits(32).to_bytes(4,'little')
    elif style==4:
        b.extend(r.randbytes(r.randrange(1,32)))
    elif style==5:
        for i in range(r.randint(1,12)):
            k=r.randrange(len(b));b[k]^=1<<r.randrange(8)
    elif style==6:
        k=r.randrange(16,len(b));b[k]=r.randrange(256)
    else:
        k=r.randrange(16,len(b));b[k:k]=r.randbytes(r.randrange(1,9))
    return bytes(b)

def run_case(args):
    stage,exe,blob,seed=args
    result=proc(exe,mutate(blob,seed))
    problem=result['code'] is None or result['code']<0 or (result['code']!=0 and result['out']!=0)
    return {'stage':stage,'seed':seed,'status':'fail' if problem else 'pass',
            'accepted':result['code']==0,'result':result} if problem else (stage,result['code']==0)

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--cases',type=int,default=1500)
    ap.add_argument('--workers',type=int,default=8)
    ap.add_argument('--output',type=Path,default=ROOT/'evidence/r132/ir_fuzz.json');a=ap.parse_args()
    with tempfile.TemporaryDirectory(prefix='kru-r132-ir-') as tmp:
        src=Path(tmp)/'test.kru';src.write_text(PROGRAM)
        # HIR and Machine are independent and independently mutateable interfaces.
        hir=subprocess.check_output([str(SOURCE),'--typed'],input=PROGRAM.encode())
        ssa=subprocess.check_output([str(SSA)],input=hir)
        machine=subprocess.check_output([str(SSA)],input=ssa)
        assert machine[:8]==b'KRMACH62'
        pairs=(('hir',SSA,hir),('ssa',SSA,ssa),('machine',MACHINE,machine))
        with concurrent.futures.ThreadPoolExecutor(max_workers=a.workers) as pool:
            tasks=(('hir' if i%3==0 else 'ssa' if i%3==1 else 'machine',
                   pairs[i%3][1],pairs[i%3][2],0xF00D132+i*191)
                   for i in range(a.cases))
            results=list(pool.map(run_case,tasks))
    problems=[r for r in results if isinstance(r,dict)]
    accepted={s:sum(1 for r in results if not isinstance(r,dict) and r==(s,True)) for s in ('hir','ssa','machine')}
    summary={'cases':a.cases,'workers':a.workers,'problems':problems,'failures':len(problems),
             'mutation_accepted_by_stage':accepted,
             'rules':'accepted mutated inputs are not automatically defects; crashes, timeout and partial output on failure are failures'}
    a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(summary,indent=2)+'\n')
    print(f'R132 IR FUZZ: {a.cases-len(problems)}/{a.cases} non-crash checks PASS; mutated accepted={accepted}; evidence={a.output}',flush=True)
    for p in problems[:10]:print('FAIL',p,flush=True)
    if problems:raise SystemExit(1)
if __name__=='__main__':main()
