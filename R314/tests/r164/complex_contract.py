#!/usr/bin/env python3
"""Bit-pattern/domain regression tests executed through actual native Kru ABI."""
import json, math, random
from complex_support import *
QNAN=0x7ff8000000000000;SIGN=1<<63;ONE=bits(1.)
rows={};checks=0

def check(got,expected,context):
    global checks
    assert got==expected,(context,got,expected)
    checks+=1

for op in ['new','from_real','nan','neg','conj','is_finite','is_zero']:
    with NativeComplex(op) as fn:
        before=checks
        patterns=[0,SIGN,1,SIGN|1,ONE,ONE|SIGN,0x7fefffffffffffff,0x7ff0000000000000,0xfff0000000000000,0x7ff0000000000001,QNAN,0xfff80000cafebabe]
        for ar in patterns:
            for ai in patterns:
                if op=='new':ref=(ar,ai)
                elif op=='from_real':ref=(ar,0)
                elif op=='nan':ref=(QNAN,QNAN)
                elif op=='neg':ref=(ar^SIGN,ai^SIGN)
                elif op=='conj':ref=(ar,ai^SIGN)
                elif op=='is_finite':ref=int((ar&~SIGN)<0x7ff0000000000000 and (ai&~SIGN)<0x7ff0000000000000)
                elif op=='is_zero':ref=int(((ar|ai)&~SIGN)==0)
                check(fn.raw(ar,ai),ref,(op,ar,ai))
        rows[op]=checks-before

for op in ['add','sub','scale','mul','div','square','reciprocal','norm','abs','abs2']:
    before=checks
    with NativeComplex(op) as fn:
        expected=(QNAN,QNAN) if op in PAIR_OPS else QNAN
        for bad in [0x7ff0000000000000,0xfff0000000000000,0x7ff0000000000001,QNAN,0xfff80000cafebabe]:
            for index in ([0,1,2,3] if op in {'add','sub','mul','div'} else [0,1,2] if op=='scale' else [0,1]):
                args=[ONE,ONE,ONE,ONE];args[index]=bad
                check(fn.raw(*args),expected,(op,index,bad))
        if op in {'div','reciprocal'}:
            for r in [0,SIGN]:
                for i in [0,SIGN]:
                    args=[ONE,ONE,r,i] if op=='div' else [r,i,0,0]
                    check(fn.raw(*args),(QNAN,QNAN),(op,'zero divisor'))
        # Mul/div collapse exact zero components to +0; primitives retain IEEE
        # signed zeros and rounded negative underflows retain -0.
        if op=='mul':
            check(fn.raw(SIGN,SIGN,ONE,0),(0,0),'mul exact zero canonical')
            check(fn.raw(bits(-5e-324),0,bits(.5),0),(SIGN,0),'mul negative underflow')
        if op=='div':
            check(fn.raw(SIGN,SIGN,ONE,0),(0,0),'div exact zero canonical')
            check(fn.raw(bits(-5e-324),0,bits(2.),0),(SIGN,0),'div negative underflow')
        if op=='scale':check(fn.raw(SIGN,0,ONE),(SIGN,0),'scale signedzero')
        if op=='add':check(fn.raw(SIGN,SIGN,SIGN,SIGN),(SIGN,SIGN),'add signedzero')
        if op=='sub':check(fn.raw(SIGN,SIGN,0,0),(SIGN,SIGN),'sub signedzero')
        if op in {'norm','abs','abs2'}:check(fn.raw(SIGN,SIGN),0,(op,'nonnegative zero'))
        # Range applies per output component; finite cancellation survives
        # when its companion overflows, and genuine overflows remain infinity.
        if op=='mul':
            check(fn.raw(bits(1e300),bits(1e300),bits(1e300),bits(1e300)),(0,bits(math.inf)),'mul one overflowing component')
        if op=='div':
            check(fn.raw(bits(1e300),bits(1e300),bits(1e-300),bits(1e-300)),(bits(math.inf),0),'div one overflowing component')
    rows[op]=checks-before
# Direct implementation-helper equivalence, independent of downstream math.
# frexp is exact on binary64 and gives the same nonzero integer exponent.
before=checks
with NativeComplex('unit') as fn:
    patterns=[0,SIGN,0x7fefffffffffffff,0xffefffffffffffff]
    for n in range(52):
        for a in {1<<n,(1<<(n+1))-1,(1<<n)+1}:
            patterns.extend([a,a|SIGN])
    rng=random.Random(16452)
    patterns.extend(rng.randrange(0,0x7ff0000000000000)|(rng.randrange(2)<<63) for _ in range(1000))
    for raw in patterns:
        m,e=math.frexp(value(raw));exponent=e-1 if m else 0
        expected=bits(m*2) if m else raw
        check(fn.raw(raw,0,exponent+1074),expected,('exact unit normalization',hex(raw),exponent))
rows['internal_unit_equivalence']=checks-before
# Optional benchmark targets are actual module entries, independent of the
# source adapter. Validate extraction without running a timing batch.
before=checks
for op in ['mul','div','norm']:
    with NativeComplex(op) as fn:
        args=(U*4)(*map(bits,[1.234567890123,2.345678901234,3.456789012345,-4.567890123456]));out=(U*2)()
        expected=fn.raw(*args);fn.call(fn.kernel_address,args,out)
        check(tuple(out) if op in PAIR_OPS else out[0],expected,(op,'benchmark kernel entry'))
rows['benchmark_kernel_entry_equivalence']=checks-before
out=ROOT/'docs/evidence/r164/complex/contract.json'
result={'checks':checks,'operations':rows,'execution':'release CLI native Kru via two-GPR pair ABI','failures':0}
out.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
