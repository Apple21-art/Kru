"""Twenty explicit, finite kernels; full-width final-state oracles.
The reference C uses unsigned wrapping operations, and idiomatic signed C
arithmetic right shift for the signed Kru case on the tested x86-64 target.
"""
from pathlib import Path
import importlib.util
R=Path(__file__).resolve().parents[2]
s=importlib.util.spec_from_file_location('legacy296',R/'benchmarks/r296/compare.py');legacy=importlib.util.module_from_spec(s);s.loader.exec_module(legacy)
C_HEAD,C_TAIL=legacy.C_HEAD,legacy.C_TAIL
cases={}
# Upgrade all legacy return-only probes to full state comparisons.
expected={'branch':7}
x=9
for i in range(500000):x=((x+3) if i<32 else (x^7)+1)&0xffffffff
expected['loop']=x
x=362436069
for _ in range(500000):x=(x^(x<<13))&0xffffffff;x^=x>>17;x=(x^(x<<5))&0xffffffff
expected['xorshift']=x
x=1
for _ in range(200000):
 for i in range(1,13,2):x=((x^i)+(i+1))&0xffffffff
expected['pressure']=x
for name,(ks,cs,data) in legacy.cases.items():
 value=expected[name];signed=name not in ('xorshift',);lit=value-(1<<32) if signed and value>=1<<31 else value
 ks=ks.replace('ret x;',f'if x=={lit}{{ret 19;}}ret 7;');cs=cs.replace('return x;',f'return x=={value}U?19:7;')
 cases[name]=(ks,cs,data)

def kernel(name,w,kbody,cbody,step,N=200000,signed=False):
 mask=(1<<w)-1;ty=('i' if signed else 'u')+str(w)
 ct=('int' if w==32 else 'long long') if signed else ('unsigned' if w==32 else 'unsigned long long')
 suffix=('' if w==32 else 'LL') if signed else ('U' if w==32 else 'ULL')
 a=0x12345678 if w==32 else 0x123456789abcdef;b=0xe1234567 if w==32 else 0xfedcba9876543210
 literal=lambda x:str(x-(1<<w) if signed and x>=1<<(w-1) else x)
 x=b
 for _ in range(N):x=step(x)&mask
 kru=f'fn main()->i32{{let a:i32=getc();var x:{ty}={literal(a)};if a>0{{x={literal(b)};}}for i in 0..{N}{{{kbody}}}if x=={literal(x)}{{ret 19;}}ret 7;}}'
 c=f'int a=getc1();{ct} x={literal(a)}{suffix};if(a>0)x={literal(b)}{suffix};for(int i=0;i<{N};i++){{{cbody}}}return x=={literal(x)}{suffix}?19:7;'
 cases[name]=(kru,c,b'\1')

kernel('affine_add32',32,'x=x+3;','x=x+3U;',lambda x:x+3)
kernel('affine_add64',64,'x=x+4294967295;','x=x+4294967295ULL;',lambda x:x+4294967295)
kernel('lcg32',32,'x=x*1664525+1013904223;','x=x*1664525U+1013904223U;',lambda x:x*1664525+1013904223)
kernel('lcg64',64,'x=x*6364136223846793005+1442695040888963407;','x=x*6364136223846793005ULL+1442695040888963407ULL;',lambda x:x*6364136223846793005+1442695040888963407)
kernel('bitmix32',32,'x=(x^(x>>7))*33;','x=(x^(x>>7))*33U;',lambda x:(x^(x>>7))*33)
kernel('bitmix64',64,'x=(x^(x>>29))*1099511628211;','x=(x^(x>>29))*1099511628211ULL;',lambda x:(x^(x>>29))*1099511628211)
kernel('idempotent_and32',32,'x=x&252645135;','x=x&252645135U;',lambda x:x&252645135)
kernel('idempotent_or64',64,'x=x|18374966859414961920;','x=x|18374966859414961920ULL;',lambda x:x|18374966859414961920)
kernel('xor_repeated32',32,'x=x^2654435769;','x=x^2654435769U;',lambda x:x^2654435769)
kernel('rotate32',32,'x=(x<<7)|(x>>25);','x=(x<<7)|(x>>25);',lambda x:(x<<7)|(x>>25))
kernel('rotate64',64,'x=(x<<17)|(x>>47);','x=(x<<17)|(x>>47);',lambda x:(x<<17)|(x>>47))
kernel('unpredictable_cfg',32,'if (x&1)==0{x=x*1664525+1013904223;}else{x=(x>>1)^2654435769;}','if((x&1)==0)x=x*1664525U+1013904223U;else x=(x>>1)^2654435769U;',lambda x:x*1664525+1013904223 if x&1==0 else (x>>1)^2654435769)
def xs(x,w,a,b,c,bias=0):
 mask=(1<<w)-1;x=(x^(x<<a))&mask;x^=x>>b;return (x^(x<<c)^bias)&mask
kernel('xorshift64',64,'x=x^(x<<13);x=x^(x>>7);x=x^(x<<17);','x^=x<<13;x^=x>>7;x^=x<<17;',lambda x:xs(x,64,13,7,17),N=500000)
kernel('xorshift_bias32',32,'x=x^(x<<13);x=x^(x>>17);x=x^(x<<5);x=x^3735928559;','x^=x<<13;x^=x>>17;x^=x<<5;x^=3735928559U;',lambda x:xs(x,32,13,17,5,3735928559),N=500000)
kernel('sarxor64',64,'x=x^(x>>7);','x^=x>>7;',lambda x:x^(((x-(1<<64) if x>=1<<63 else x)>>7)&((1<<64)-1)),N=500000,signed=True)
kernel('masked_mix32',32,'x=(x^(x<<5))&268435455;x=x^3735928559;','x=(x^(x<<5))&268435455U;x^=3735928559U;',lambda x:((x^(x<<5))&268435455)^3735928559,N=500000)
