#!/usr/bin/env python3
"""Development-only oracle for new native KRMACH31 CALL2/RET2 operations.
C/Python are not used to implement or execute Kru's normal compiler.
"""
import os,random,struct,subprocess,sys,tempfile,pathlib
MACHINE=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else 'compiler/prebuilt/kru-machine37.elf').resolve()
ROOT=pathlib.Path(__file__).parents[2]

def raw(functions,operations,typed=False):
    data=b'KRMACH31'+struct.pack('<II',len(functions),len(operations))
    for first,count,argc in functions:
        data+=struct.pack('<HHBBBB',first,count,argc,0,0,0)
    for rec in operations:data+=struct.pack('<BBBBI',*rec)
    if typed:
        data=data.replace(b'KRMACH31',b'KRMACH60',1)
        data+=b'KRMTYP60'+struct.pack('<II',len(functions),len(operations))+b'\0'*273*len(functions)
    return data

def compile_run(program, expected, temp, label):
    p=subprocess.run([str(MACHINE)],input=program,capture_output=True,timeout=5)
    assert p.returncode==0 and p.stdout.startswith(b'\x7fELF'),(label,'stage failed',p.returncode,p.stderr)
    out=temp/'out.elf'
    out.write_bytes(p.stdout);out.chmod(0o700)
    q=subprocess.run([str(out)],capture_output=True,timeout=5)
    assert q.returncode==expected,(label,'runtime',q.returncode,expected,q.stderr)
    return len(p.stdout)

def reject(program,label):
    p=subprocess.run([str(MACHINE)],input=program,capture_output=True,timeout=5)
    assert p.returncode!=0 and not p.stdout,(label,p.returncode,len(p.stdout))

with tempfile.TemporaryDirectory(prefix='kru-r122-') as name:
    tmp=pathlib.Path(name)
    count=0; rng=random.Random(1220009)
    cases=[(5,37),(-1,37),(-2147483648,2147483647),(2147483647,-2147483648),(0,0)]
    cases += [(rng.randint(-(1<<31),(1<<31)-1),rng.randint(-(1<<31),(1<<31)-1)) for _ in range(250)]
    for a,b in cases:
        # Main observes full 64-bit values using two independent EQ operations.
        ops=[(39,0,1,0,0),(1,2,0,0,a&0xffffffff),(1,3,0,0,b&0xffffffff),
             (9,4,0,2,0),(9,5,1,3,0),(26,6,4,5,0),(6,6,0,0,0),
             (1,0,0,0,a&0xffffffff),(1,1,0,0,b&0xffffffff),(38,0,1,0,0)]
        compile_run(raw([(0,7,0),(7,3,0)],ops),1,tmp,f'pair-{a}-{b}')
        count+=1
    # Reorder: high comes from first parameter, low from second.
    for i in range(75):
        a=rng.randint(-(1<<31),(1<<31)-1);b=rng.randint(-(1<<31),(1<<31)-1)
        ops=[(1,0,0,0,a&0xffffffff),(1,1,0,0,b&0xffffffff),(39,2,1,0,2),
             (9,4,2,1,0),(9,5,3,0,0),(26,6,4,5,0),(6,6,0,0,0),
             (38,1,0,0,0)]
        compile_run(raw([(0,7,0),(7,1,2)],ops),1,tmp,f'arg-{i}')
        count+=1
    # Full-width (>32-bit) ABI preservation: construct two independent u64
    # operands, forward via two integer argument registers, and compare all 64 bits.
    wide=[(1,0,0,0,1),(1,1,0,0,40),(29,2,0,1,0),
          (1,3,0,0,12345),(28,4,2,3,0),
          (1,5,0,0,1),(1,6,0,0,50),(29,7,5,6,0),
          (1,8,0,0,54321),(28,9,7,8,0),
          (11,11,4,0,0),(11,12,9,0,0),
          (39,13,1,11,2),(9,15,13,4,0),(9,16,14,9,0),
          (26,17,15,16,0),(6,17,0,0,0),(38,0,1,0,0)]
    compile_run(raw([(0,17,0),(17,1,2)],wide),1,tmp,'full-u64-both-registers')
    count+=1
    # Fail closed on inconsistent return ABI categories.
    reject(raw([(0,2,0),(2,2,0)],[(39,0,1,0,0),(6,0,0,0,0),
                                    (1,0,0,0,42),(6,0,0,0,0)]),'call2-to-scalar')
    reject(raw([(0,2,0),(2,3,0)],[(5,0,1,0,0),(6,0,0,0,0),
                                    (1,0,0,0,42),(1,1,0,0,5),(38,0,1,0,0)]),'scalar-call-to-ret2')
    reject(raw([(0,5,0)],[(1,0,0,0,1),(8,0,0,0,4),(6,0,0,0,0),
                          (1,1,0,0,2),(38,0,1,0,0)]),'mixed-reachable-returns')
    # Reject undefined second return register and malformed double results.
    reject(raw([(0,2,0)],[(1,0,0,0,5),(38,0,1,0,0)]),'undefined-high')
    reject(raw([(0,1,0)],[(38,0,0,0,0)]),'same-vreg-ret2')
    reject(raw([(0,1,0)],[(39,254,1,0,0)]),'bad-result-dst')
    reject(raw([(0,1,0)],[(39,0,1,0,0)]),'bad-callee')
    reject(raw([(0,3,0)],[(1,0,0,0,5),(1,1,0,0,2),(38,0,1,1,0)]),'bad-reserved-field')
    reject(raw([(0,2,0)],[(1,0,0,0,5),(38,0,1,0,0)],typed=True),'typed-unsupported')
    # Ensure old scalar Machine IR continues to compile normally.
    compile_run(raw([(0,2,0)],[(1,0,0,0,42),(6,0,0,0,0)]),42,tmp,'legacy-scalar')
    print(f'R122 native Machine IR PASS: {count} distinct executable CALL2/RET2 cases, 9 fail-closed negatives, legacy scalar compatibility')
