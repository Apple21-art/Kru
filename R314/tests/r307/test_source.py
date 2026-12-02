"""End-to-end source, transport and modular behavior for varied recursive definitions."""
from pathlib import Path
import json
import random
import shutil
import sys
import tempfile
from test_recurrence import CLI, ROOT, OLD, compile_file, matrix_value, run

def regression(d,kind,tag,order):
    bits=64 if tag.endswith('64') else 32
    mask=(1<<bits)-1
    cutoff=7
    m=3
    b=5
    p,q=13,17
    signed=tag.startswith('i')
    def typed(x):
        x&=mask
        return x-(mask+1) if signed and x>mask//2 else x
    # Complete a modular high-bit check without signed arithmetic shifts or
    # implementation-defined narrowing in the output code.
    show=f'''fn show(x:{tag})->i32{{
      var bit:{tag}=1;
      for i in 0..{bits}{{if (x&bit)==0{{putc(48);}}else{{putc(49);}}bit=bit+bit;}}
      ret 19;}}'''
    if order:
        inner=f'let y:{tag}=recur(n-2);let x:{tag}=recur(n-1);ret n+({q}*y+{p}*x)-n;'
    else:
        inner=f'let x:{tag}=recur(n-1);let y:{tag}=recur(n-2);ret x*{p}+y*{q};'
    if kind=='alias':inner=inner.replace('n-1','n+1-2').replace('n-2','(n-1)-1')
    if kind=='same':inner=inner.replace('recur(n-2)','recur(n-1)')
    if kind=='nonlinear':inner='ret recur(n-1)*recur(n-2);'
    if kind=='effect':inner='putc(83);'+inner
    if kind=='computed_threshold':guard='n<(3+4)'
    elif kind=='wrong_test':guard='n==7'
    else:guard='n<7'
    base=f'ret {m}*n+{b};'
    if kind=='base_trap':base='putc(84);let w:i32=32;let z:i32=1<<w;'+base
    large=13 if kind in ('same','nonlinear','effect','base_trap') else (mask//2 if signed else mask)
    # For the deliberately unsafe guard, only send exactly its base argument.
    small=10
    if kind=='wrong_test':small=large=7
    text=f'''fn recur(n:{tag})->{tag}{{if {guard}{{{base}}}{inner}}}
        {show}
        fn main()->i32{{var x:{tag}={small};if getc()>0{{x={large};}}ret show(recur(x));}}'''
    name=kind+'-'+tag+'-'+str(order)
    folder=d/name;folder.mkdir()
    src=folder/'input.kru';src.write_text(text)
    ir=folder/'input.ir';compile_file(CLI,'emit-ir32',src,ir)
    exe=folder/'release'
    blob=compile_file(CLI,'cfg-native',src,exe)
    assert compile_file(CLI,'cfg-native',ir,folder/'packet')==blob
    old=folder/'old'
    previous=compile_file(OLD,'cfg-native',src,old)
    eligible=kind in ('pure','alias','computed_threshold')
    assert (previous!=blob)==eligible,(name,len(previous),len(blob))
    runs=0
    for data in (b'',b'\0',b'\x01',b'\xff'):
        n=typed(large if data and data[0]>0 else small)
        output=bytearray()
        if kind=='base_trap':status=101;output.extend(b'T')
        else:
            status=19
            if kind in ('pure','alias','computed_threshold','wrong_test'):
                # Equality control terminates only on exactly seven.
                v=(m*n+b)&mask if kind=='wrong_test' else matrix_value(n,cutoff,p,q,m,b,mask)
            else:
                def f(n):
                    if n<cutoff:return (m*n+b)&mask
                    if kind=='effect':output.append(83)
                    # Branch effect order follows textual order.
                    if order:y=f(n-2 if kind!='same' else n-1);x=f(n-1)
                    else:x=f(n-1);y=f(n-2 if kind!='same' else n-1)
                    return (x*y if kind=='nonlinear' else p*x+q*y)&mask
                v=f(n)
            output.extend(48+((v>>i)&1) for i in range(bits))
        for image in (exe,old):
            if image==old and n>64:continue
            child=run([image],data)
            assert (child.returncode,child.stdout,child.stderr)==(status,bytes(output),b''),(name,n,child,output)
            runs+=1
    return runs

def module_sequence(d):
    # Alternate eligible definitions with an effectful near miss. Permuting
    # source order forces different metadata and direct-call relocations.
    definitions=[]
    main=['var n:i32=12;if getc()>0{n=15;}var status:i32=0;']
    samples={12:bytearray(),15:bytearray()}
    show='fn show(x:i32)->i32{putc(x&255);putc((x>>8)&255);putc((x>>16)&255);putc((x>>24)&255);ret 19;}'
    for i in range(42):
        t=2+i%5;p=1+(i*17)%131;q=1+i%9;m=i%4;b=i*97
        base=f'ret {m}*n+{b};'
        if i%3==1:base='putc(65);'+base
        body=f'ret {p}*f{i}(n-1)+{q}*f{i}(n-2);'
        definitions.append(f'fn f{i}(n:i32)->i32{{if n<{t}{{{base}}}{body}}}')
        main.append(f'status=show(f{i}(n));')
        for n,data in samples.items():
            if i%3==1:
                leaves=[1]*t
                for _ in range(t,n+1):leaves.append(leaves[-1]+leaves[-2])
                data.extend(b'A'*leaves[n])
            data.extend(matrix_value(n,t,p,q,m,b,0xffffffff).to_bytes(4,'little'))
    main='fn main()->i32{'+''.join(main)+'ret status;}'
    for i in range(3):
        random.Random(307+i).shuffle(definitions)
        src=d/f'module-{i}.kru'
        src.write_text('\n'.join([show,*definitions,main]))
        for mode,tool,flags in [('reg',CLI,[]),('stack',CLI,['--stack-only']),('old',OLD,[])]:
            image=d/f'module-{i}-{mode}'
            compile_file(tool,'cfg-native',src,image,flags)
            for data,n in [(b'',12),(b'\0',12),(b'\1',15)]:
                r=run([image],data)
                assert (r.returncode,r.stdout,r.stderr)==(19,bytes(samples[n]),b''),(i,mode,n,r)
    return 27

def main(d):
    programs=runs=0
    for tag in ('i32','u32','i64','u64'):
        for order in (False,True):
            for kind in ('pure','alias','computed_threshold','same','nonlinear','effect','base_trap','wrong_test'):
                runs+=regression(d,kind,tag,order);programs+=1
    cross_runs=module_sequence(d)
    print(json.dumps({'mixed_module_layouts':3,'mixed_module_executions':cross_runs,'source_programs':programs,'typed_transport_elf_matches':programs,'full_result_executions':runs},indent=2))

if __name__=='__main__':
    folder=Path(tempfile.mkdtemp(prefix='kru307-source-'))
    try:main(folder)
    except BaseException:
        print('Failed source retained at',folder,file=sys.stderr)
        raise
    else:shutil.rmtree(folder)
