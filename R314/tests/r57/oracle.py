#!/usr/bin/env python3
"""R57 development-only full-width source semantics and syntax oracle.
All builds use Kru's normal HIR->SSA->Machine IR->ELF route. Python only
supplies reference integers and random samples, never compilation output.
"""
from pathlib import Path
import random, subprocess, tempfile, argparse
ROOT=Path(__file__).resolve().parents[2]
R=random.Random(577577)
MASK=(1<<32)-1

def signed(v):
    v&=MASK
    return v-(1<<32) if v>=1<<31 else v

def calc(x,op,y):
    if op=='+=':return signed(x+y)
    if op=='-=':return signed(x-y)
    if op=='*=':return signed(x*y)
    if op=='&=':return signed(x&y)
    if op=='|=':return signed(x|y)
    if op=='^=':return signed(x^y)
    if op=='<<=':return signed(x<<y)
    if op=='>>=':return signed(x>>y)
    if op in ('/=','%='):
        if y==0 or (x==-(1<<31) and y==-1):return None
        q=(abs(x)//abs(y))*(-1 if (x<0)!=(y<0) else 1)
        return signed(q if op=='/=' else x-q*y)
    raise ValueError(op)

def build(s,folder,name,expected=None):
    sp=folder/(name+'.kru');elf=folder/(name+'.elf');hir=folder/(name+'.hir')
    if expected is not None:
        s=s.replace('pub fn main()', 'fn oracle_result()', 1)
        s+=f'\npub fn main()->i32{{let actual:=oracle_result();assert_equal(actual,{signed(expected)});ret 0}}\n'
    sp.write_text(s)
    p=subprocess.run([str(ROOT/'kru'),'build',str(sp),str(elf)],capture_output=True,timeout=12)
    if p.returncode:raise AssertionError(('build',name,p.stderr.decode(),s))
    p=subprocess.run([str(ROOT/'kru'),'source-hir',str(sp),str(hir)],capture_output=True,timeout=12)
    if p.returncode:raise AssertionError(('HIR',name,p.stderr.decode(),s))
    return elf,hir.read_bytes()

def suite(quick=False):
    n=0
    compound_count, flow_count, literal_count=(24,8,8) if quick else (105,35,24)
    with tempfile.TemporaryDirectory(prefix='kru-r57-') as d:
        folder=Path(d)
        for i in range(compound_count):
            x=R.choice([-2**31,2**31-1,-1,0,1,R.randint(-2**31,2**31-1)])
            ops=[]
            for j in range(R.randint(1,7)):
                for tries in range(40):
                    op=R.choice(['+=','-=','*=','/=','%=','&=','|=','^=','<<=','>>='])
                    y=(R.randrange(0,32) if op in ('<<=','>>=') else
                       R.choice([-99,-16,-2,-1,0,1,7,255,65535,R.randint(-2048,2048)]))
                    result=calc(x,op,y)
                    if result is not None:break
                else:raise AssertionError('generator failed to find legal operation')
                ops.append((op,y));x=result
            start=R.choice([-2**31,2**31-1,0,-1,R.randint(-2**31,2**31-1)])
            # Recompute from the same starting point, excluding trapping operand combinations.
            final=start;steps=[]
            for op,y in ops:
                v=calc(final,op,y)
                if v is None:continue
                steps.append((op,y));final=v
            if not steps:steps=[('+=',1)];final=calc(final,'+=',1)
            decimal=[f'var x := {start}']
            for op,y in steps:
                decimal.append(f'x {op} {y}')
            decimal.append('ret x')
            plain='pub fn main() -> i32 {\n  '+'\n  '.join(decimal)+'\n}\n'
            semi='pub fn main() -> i32 {\n  '+';\n  '.join(decimal)+';\n}\n'
            e1,h1=build(plain,folder,'plain',final)
            got=subprocess.run([str(e1)],capture_output=True,timeout=5).returncode
            assert got==0,(i,hex(got),hex(final&MASK),plain)
            e2,h2=build(semi,folder,'semis',final)
            assert h1==h2,('semicolon-different HIR',i,plain)
            assert e1.read_bytes()==e2.read_bytes(),('semicolon-different machine bytes',i)
            n+=1
            if n%35==0: print('R57 full-width compound/semicolon equivalence',n,'PASS',flush=True)
        for i in range(flow_count):
            seed=R.choice([-2**31,2**31-1,0,1,-1,R.randint(-2**31,2**31-1)])
            bound=R.randrange(0,40)
            # Infinite loop with a guarded break, nested continue and else-if chains.
            src=f'''pub fn main() -> i32 {{
  var x := {seed}
  var i := 0
  loop {{
    i += 1
    if i > {bound} {{ break }}
    else if i == 2 {{ continue }}
    else if i == 7 {{ x ^= 15 }}
    else {{ x += 3 }}
  }}
  ret x
}}
'''
            expected=seed
            for j in range(1,bound+1):
                if j==2:continue
                if j==7:expected=signed(expected^15)
                else:expected=signed(expected+3)
            el,_=build(src,folder,'flow',expected)
            got=subprocess.run([str(el)],capture_output=True,timeout=5).returncode
            assert got==0,('loop-else-if',i,hex(got),hex(expected&MASK),src)
            n+=1
        for i in range(literal_count):
            val=R.randrange(0,0x7fffffff)
            if val<=7:lit=str(val)
            else:
                base=R.choice([2,8,10,16])
                lit=({2:bin,8:oct,10:str,16:hex}[base])(val)
                if base!=10 and len(lit)>5:lit=lit[:-4]+'_'+lit[-4:]
            src=f'pub fn main()->i32{{\n var x := {lit} // from base literal\n ret x\n}}'
            el,_=build(src,folder,'number',val)
            got=subprocess.run([str(el)],capture_output=True,timeout=5).returncode
            assert got==0,(i,lit,val,got)
            n+=1
        for text in [
            'pub fn main()->i32{ret 0x}',
            'pub fn main()->i32{ret 0b2}',
            'pub fn main()->i32{ret 1__2}',
            'pub fn main()->i32{ret 0x1_}',
            'pub fn main()->i32{ret 0x_1}',
            'pub fn main()->i32{var x:=1; x <<= 32; ret x}', # compile success, runtime panic instead
            'pub fn main()->i32{let x:=1; x += 2; ret x}',
            'pub fn main()->i32{var x:=1; x+=2 ret x}',
            'pub fn main()->i32{ret 0x80000000}',
        ]:
            if '32;' in text:
                el,_=build(text,folder,'panic')
                pr=subprocess.run([str(el)],capture_output=True,timeout=5)
                assert pr.returncode==101,('expected runtime checked-shift panic',pr.returncode,text)
                continue
            sp=folder/'invalid.kru'; out=folder/'bad.hir';sp.write_text(text)
            out.unlink(missing_ok=True)
            p=subprocess.run([str(ROOT/'kru'),'source-hir',str(sp),str(out)],capture_output=True,timeout=12)
            assert p.returncode!=0,('accepted invalid syntax',text)
            assert not out.exists() or out.stat().st_size==0,('leaked partial HIR',text)
            assert b'source error at ' in p.stderr,('missing source error',text,p.stderr)
        print(f'R57 PASS: {n} full-width compiled runs, deterministic semicolon equivalence, malformed input rejection, runtime checked shift',flush=True)
if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('--quick',action='store_true')
    suite(quick=cli.parse_args().quick)
