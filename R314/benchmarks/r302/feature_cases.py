"""Twenty-two full-state coefficient probes, including zero and IMUL refusal.
Same recurrence and input across native/C routes; external tools only.
"""
import cases as base
C_HEAD,C_TAIL=base.C_HEAD,base.C_TAIL
base.cases.clear()
for w in (32,64):
 mask=(1<<w)-1
 coefficients=[('zero',0),('one',1),('negone',mask),('power',2),('lea',3),('plus',33),('minus',31),('negpower',(-256)&mask),('declined',6)]
 if w==64:coefficients += [('power_wide',1<<40),('plus_wide',(1<<63)+1),('minus_wide',(1<<63)-1),('declined_wide',0xdeadbeef12345678)]
 for name,c in coefficients:
  suffix='U' if w==32 else 'ULL'
  base.kernel(f'{name}{w}',w,f'x=(x^(x>>7))*{c};',f'x=(x^(x>>7))*{c}{suffix};',lambda x,c=c:(x^(x>>7))*c,N=200000)
cases=base.cases
