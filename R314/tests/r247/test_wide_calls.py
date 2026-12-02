#!/usr/bin/env python3
"""R247 native wide multi-function/call oracles (Python used for tests only)."""
import pathlib,struct,tempfile,subprocess,random,sys
ROOT=pathlib.Path(__file__).resolve().parents[2]
U32=(1<<32)-1

def rec(op,d=0,a=0,b=0,imm=0):
    return struct.pack('<BBHIIII',op,0,0,d,a,b,imm&U32)

def packet(funcs):
    # funcs: [(records, return tag, [parameter tags], [all register tags])]
    chunks=[];dirs=[];trail=[];total=0
    for records,ret,params,tags in funcs:
        dirs.append(struct.pack('<IIII',total,len(records),len(params),0))
        total+=len(records)
        chunks.extend(records)
        assert len(params)<=16 and len(tags)>=len(params)
        assert list(tags[:len(params)])==list(params)
        trail.append(bytes([ret])+bytes(params).ljust(16,b'\0')+struct.pack('<I',len(tags))+bytes(tags)+b'\0')
    return b'KRMIR242'+struct.pack('<II',len(funcs),total)+b''.join(dirs)+b''.join(chunks)+b'KRMTYP42'+struct.pack('<II',len(funcs),total)+b''.join(trail)

def compile_run(d,name,p,expected=None,reject=False,forced=True):
    input=d/(name+'.krir32');out=d/(name+'.elf');input.write_bytes(p);out.unlink(missing_ok=True)
    cp=subprocess.run([str(ROOT/'kru'),'wide-native' if forced else 'wide-build',str(input),str(out)],capture_output=True,timeout=30)
    if reject:
        assert cp.returncode!=0 and not out.exists(),(name,cp.returncode,cp.stderr.decode()[-200:])
        return 1
    assert cp.returncode==0,(name,cp.returncode,cp.stderr.decode()[-200:])
    rp=subprocess.run([out],timeout=15)
    assert rp.returncode==(expected&255),(name,rp.returncode,expected)
    return out.stat().st_size

def two_calls(x,y,a,b):
    # Overwrite callee formals on repeated invocation; caller live slots survive.
    main=[rec(1,0,imm=x),rec(1,1,imm=y),rec(5,2,1,0,2),rec(1,3,imm=a),
          rec(1,4,imm=b),rec(5,5,1,3,2),rec(2,6,2,5),rec(6,6)]
    helper=[rec(2,2,0,1),rec(6,2)]
    return packet([(main,1,[],[1]*7),(helper,1,[1,1],[1]*3)]),x+y+a+b

def deep_call(n,tag=1):
    # n functions, acyclic, each call returns from the next helper.
    funcs=[]
    funcs.append(([rec(1,0,imm=37),rec(1,1,imm=19),rec(5,2,1,0,2),rec(6,2)],tag,[],[tag]*3))
    for i in range(1,n):
        if i+1<n:
            body=[rec(5,2,i+1,0,2),rec(6,2)]
        else:
            body=[rec(2,2,0,1),rec(6,2)]
        funcs.append((body,tag,[tag,tag],[tag]*3))
    return packet(funcs)

def main():
    checks=0;rng=random.Random(247002)
    with tempfile.TemporaryDirectory(prefix='kru-r247-') as td:
        d=pathlib.Path(td)
        for i in range(200):
            x,y,a,b=[rng.randrange(0,1000000) for _ in range(4)]
            p,want=two_calls(x,y,a,b)
            compile_run(d,'twice-'+str(i),p,want)
            checks+=1
        print('PASS',checks,'two-call register isolation/reference arithmetic cases',flush=True)
        for n in (2,3,10,64,200,500):
            sz=compile_run(d,'dag-'+str(n),deep_call(n),56)
            print('PASS DAG',n,'functions native ELF',sz,flush=True)
            checks+=1
        # >65,535 records and u32 IDs, with a real call into the helper.
        body=[rec(1,i,imm=i) for i in range(70000)]
        body.extend([rec(11,70000,69999),rec(5,70001,1,70000,1),rec(6,70001)])
        helper=[rec(1,1,imm=13),rec(2,2,0,1),rec(6,2)]
        p=packet([(body,1,[],[1]*70002),(helper,1,[1],[1]*3)])
        sz=compile_run(d,'wide-call-70k',p,69999+13,forced=False)
        print('PASS >70K-record wide CALL and >65K virtual argument; ELF',sz,flush=True)
        checks+=1
        # Strict call direction and type validity. Every rejection leaves no ELF.
        p,_=two_calls(2,3,4,5)
        good=[([rec(1,0,imm=1),rec(6,0)],1,[],[1])]
        # Wrong actual arity, typed mismatch, illegal backwards/self calls,
        # undefined callee argument and invalid cross-function branch.
        base=[([rec(1,0,imm=12),rec(1,1,imm=3),rec(5,2,1,0,1),rec(6,2)],1,[],[1]*3),
              ([rec(2,2,0,1),rec(6,2)],1,[1,1],[1]*3)]
        cases=[]
        cases.append(('wrong-argc',packet(base)))
        cases.append(('wrong-type',packet([(base[0][0],1,[],[1]*3),([rec(11,2,0),rec(6,2)],2,[2],[2]*3)])))
        cases.append(('self-call',packet([([rec(5,1,0,0,0),rec(6,1)],1,[],[1,1])])))
        cases.append(('backward-call',packet([([rec(1,0,imm=3),rec(6,0)],1,[],[1]),
                   ([rec(5,0,0,0,0),rec(6,0)],1,[],[1])])))
        cases.append(('undef-arg',packet([([rec(1,0,imm=1),rec(5,2,1,1,1),rec(6,2)],1,[],[1]*3),
                  ([rec(6,0)],1,[1],[1])])))
        cases.append(('cross-function-branch',packet([([rec(1,0,imm=1),rec(7,imm=3),rec(6,0)],1,[],[1]),
                  ([rec(1,0,imm=1),rec(6,0)],1,[],[1])])))
        cases.append(('no-ret',packet([([rec(1,0,imm=1)],1,[],[1])])))
        cases.append(('main-args',packet([([rec(6,0)],1,[1],[1])])))
        cases.append(('invalid-main-type',packet([([rec(6,0)],1,[],[0])])))
        # R248 permits recursive/backward calls; their terminating forms are
        # now checked separately in tests/r248.
        cases=[(n,x) for n,x in cases if n not in ('self-call','backward-call')]
        for name,p in cases:
            compile_run(d,name,p,reject=True)
            checks+=1
        print('PASS',len(cases),'fail-closed malformed call/control-flow tests',flush=True)
        # Existing Kru source lexer/parser -> canonical IR32 -> wide native ELF.
        src=d/'source.kru';src.write_text('fn helper(a:i32,b:i32)->i32 { ret a+b; }\nfn main()->i32 { ret helper(12,29); }\n')
        ir=d/'source.krir32'
        cp=subprocess.run([ROOT/'kru','emit-ir32',src,ir],capture_output=True,timeout=20)
        assert cp.returncode==0,cp.stderr
        compile_run(d,'source-typed-call',ir.read_bytes(),41)
        # New in-process source frontend -> IR32 -> wide codegen integration.
        out=d/'inprocess.elf'
        cp=subprocess.run([ROOT/'kru','wide-native',src,out],capture_output=True,timeout=20)
        assert cp.returncode==0,(cp.returncode,cp.stderr)
        assert subprocess.run([out],timeout=5).returncode==41
        assert out.read_bytes()==(d/'source-typed-call.elf').read_bytes()
        print('PASS in-process ordinary source compilation equals typed packet replay',flush=True)
        # Mixed i32/i64 formal parameters with i64 return.
        a=([rec(1,0,imm=45),rec(25,1,imm=0x12345678),rec(5,2,1,0,2),rec(6,2)],2,[],[1,2,2])
        b=([rec(11,2,1),rec(6,2)],2,[1,2],[1,2,2])
        compile_run(d,'mixed-32-64-call',packet([a,b]),0)
        print('PASS mixed i32/i64 formal tags and 64-bit return',flush=True)
        # Source with a still-unsupported raw Linux syscall opcode fails without partial ELF.
        badsrc=d/'unsupported.kru';badsrc.write_text('fn main()->i32 {let p:i64=linux_syscall(39);ret 0;}\n')
        badout=d/'unsupported.elf'
        badcp=subprocess.run([ROOT/'kru','wide-native',badsrc,badout],capture_output=True,timeout=20)
        assert badcp.returncode!=0 and not badout.exists()
        print('PASS unsupported source instruction fails without executable',flush=True)
        # 501-function ordinary source, including function index 500.
        lines=['fn main()->i32 { ret f0(37); }']
        for i in range(500):
            tail=f'f{i+1}(a)' if i<499 else 'a'
            lines.append(f'fn f{i}(a:i32)->i32 {{ ret {tail}; }}')
        chain=d/'chain501.kru';chain.write_text('\n'.join(lines)+'\n')
        chainout=d/'chain501.elf'
        c=subprocess.run([ROOT/'kru','wide-native',chain,chainout],capture_output=True,timeout=30)
        assert c.returncode==0,c.stderr[-500:]
        assert subprocess.run([chainout],timeout=5).returncode==37
        print('PASS 501-function ordinary Kru source chain / executable',flush=True)
        # Bound the native validator's failure behavior under mutated input.
        original=p
        localrng=random.Random(247901)
        for i in range(128):
            b=bytearray(original)
            pos=localrng.randrange(len(b))
            b[pos]^=1<<localrng.randrange(8)
            q=d/'mutated.krir32';out=d/'mutated.elf'
            q.write_bytes(b);out.unlink(missing_ok=True)
            r=subprocess.run([ROOT/'kru','wide-native',q,out],capture_output=True,timeout=10)
            assert r.returncode>=0,(i,'native compiler crash',r.returncode)
            if r.returncode!=0:assert not out.exists(),(i,'published invalid ELF')
        print('PASS 128 deterministic IR32 mutation noncrash/nonpublication checks',flush=True)
        print('R247 WIDE CALL TESTS PASS; groups:',checks+6+128,flush=True)
if __name__=='__main__':main()
