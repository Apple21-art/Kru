#!/usr/bin/env python3
"""Independent R165 numerical review probes; development observers, no timings.

This does not invoke the owners' test entrypoints. Machine packets, native
SSE2 oracle, bit-class sweep, and directed compact reflectors are constructed
here. The small native module adapter is only an ABI/loading convenience.
"""
from pathlib import Path
import ctypes as C
import hashlib
import importlib.util
import json
import math
import mmap
import os
import random
import re
import struct
import subprocess
import sys
import tempfile
from fractions import Fraction

ROOT=Path(__file__).resolve().parents[4]
HERE=Path(__file__).resolve().parent
U=C.c_uint64
D=C.c_double
P=C.POINTER(D)
Z=C.c_size_t
MASK=(1<<64)-1
def run(args,**kw):
    return subprocess.run(list(map(str,args)),capture_output=True,check=True,**kw)
def sha(path):return hashlib.sha256(Path(path).read_bytes()).hexdigest()
def bits(x):return struct.unpack('<Q',struct.pack('<d',x))[0]
def value(x):return struct.unpack('<d',struct.pack('<Q',x))[0]
def wire(functions):
    count=sum(len(body) for body,argc in functions)
    data=bytearray(b'KRMACH62'+struct.pack('<II',len(functions),count))
    off=0
    for body,argc in functions:
        data.extend(struct.pack('<HHBBBB',off,len(body),argc,0,0,0));off+=len(body)
    for body,argc in functions:
        for op in body:data.extend(struct.pack('<BBBBI',*op))
    data.extend(b'KRMTYP62'+struct.pack('<II',len(functions),count))
    for body,argc in functions:
        w=bytearray(273);w[0]=3;w[1:1+argc]=bytes([3]*argc)
        w[17:]=bytes([3]*256)
        for op,d,x,y,k in body:
            if op==11:w[17+d]=0
        data.extend(w)
    data.extend(bytes(len(functions)))
    return bytes(data)

class Native:
    def __init__(self,blob,path):
        path.write_bytes(blob)
        self.mem=mmap.mmap(-1,len(blob),prot=7);self.mem.write(blob)
        start=0x209+struct.unpack_from('<i',blob,0x205)[0]
        text=run(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={start}',f'--stop-address={start+256}',path],text=True).stdout
        target=int(re.search(r'\bcall\s+0x([0-9a-f]+)',text).group(1),16)
        self.dis=run(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={target}',path],text=True).stdout
        self.fn=C.CFUNCTYPE(U,*([U]*12))(C.addressof(C.c_char.from_buffer(self.mem))+target)
    def close(self):self.fn=None;self.mem.close()

OBSERVER=r'''.intel_syntax noprefix
.text
.globl getcsr
getcsr: sub rsp,8; stmxcsr [rsp]; mov eax,[rsp]; add rsp,8; ret
.globl setcsr
setcsr: push rdi; ldmxcsr [rsp]; pop rax; ret
.macro ORACLE name,op
.globl \name
\name:
 movq xmm0,rdi
 movq xmm1,rsi
 \op xmm0,xmm1
 movq rax,xmm0
 ret
.endm
ORACLE add_bits,addsd
ORACLE sub_bits,subsd
ORACLE mul_bits,mulsd
ORACLE div_bits,divsd
.section .note.GNU-stack,"",@progbits
'''

def machine_review(d,csr,machine):
    report={'packets':0,'native_cases':0,'direct_load_registers':[],
            'direct_xmm_destination_register_pairs':[], 'rhs_memory_opcodes':[],
            'lhs_spill_loads':0,'dst_alias_forms':[],
            'oracle':'Independent one-operation SSE2 assembly plus exact integer checksum; complete MXCSR'}
    seen=set();seenpairs=set();memops=set();alias=set()
    rng=random.Random(1651109)
    edge=[0,1<<63,1,(1<<52)-1,1<<52,0x7fefffffffffffff,
          0x7ff0000000000000,0x7ff0000000000001,0x7ff80000cafe1234,
          0xfff0000000000001,0x3ff0000000000000,0xbff0000000000000]
    # Both physical banks, every source parameter, all four instructions,
    # separate/mutable/self operands. Twelve simultaneous live carriers force
    # all five colors plus spilled operands in each bank.
    for callbank in [False,True]:
      for opcode,name in [(44,'add'),(45,'sub'),(46,'mul'),(47,'div')]:
       oracle=getattr(csr,name+'_bits');oracle.argtypes=[U,U];oracle.restype=U
       for x in range(12):
        for selfsrc in [False,True]:
         y=x if selfsrc else (x+5)%12
         dst=[x,y,20][x%3] if not selfsrc else [x,20][x%2]
         body=[]
         if callbank:body.append((5,90,2,0,0))
         body.append((opcode,dst,x,y,0))
         body.append((11,40,dst,0,0))
         for j in range(12):body.append((27,40,40,j,0))
         body.append((6,40,0,0,0))
         main=[(1,0,0,0,0)]+[(11,100+j,0,0,0) for j in range(12)]+[(5,1,1,100,12),(6,1,0,0,0)]
         funcs=[(main,0),(body,12)]
         if callbank:funcs.append(([(1,0,0,0,0),(6,0,0,0,0)],0))
         blob=run([machine],input=wire(funcs)).stdout
         fn=Native(blob,d/'wire.elf')
         for xmm,reg in re.findall(r'\bmovq\s+%(r\w+),%(xmm[01])',fn.dis):
             # objdump uses AT&T order: first capture is a GPR.
             seen.add(xmm);seenpairs.add((xmm,reg))
         for op in re.findall(r'\b(addsd|subsd|mulsd|divsd)\s+-0x[0-9a-f]+\(%rbp\)',fn.dis):memops.add(op)
         report['lhs_spill_loads']+=len(re.findall(r'\bmovsd\s+-0x[0-9a-f]+\(%rbp\),%xmm0',fn.dis))
         alias.add('dst=a=b' if dst==x==y else 'dst=a' if dst==x else 'dst=b' if dst==y else 'separate')
         try:
          for k in range(20):
           args=[edge[(j+k)%len(edge)] for j in range(12)] if k<12 else [rng.getrandbits(64) for _ in range(12)]
           mode=0x1f80|((k%4)<<13)|(((k//4)%2)<<15)|(((k//8)%2)<<6)|((k*13)%64)
           csr.setcsr(mode);raw=oracle(args[x],args[y]);wantcsr=csr.getcsr()
           expectargs=args.copy()
           if dst<12:expectargs[dst]=raw
           want=raw
           for v in expectargs:want^=v
           csr.setcsr(mode);got=fn.fn(*args);gotcsr=csr.getcsr()
           assert (got,gotcsr)==(want,wantcsr),(callbank,opcode,x,y,dst,k,hex(mode),hex(got),hex(want),hex(gotcsr),hex(wantcsr))
           report['native_cases']+=1
         finally:fn.close()
         report['packets']+=1
    report['direct_load_registers']=sorted(seen)
    report['direct_xmm_destination_register_pairs']=sorted([list(x) for x in seenpairs])
    report['rhs_memory_opcodes']=sorted(memops);report['dst_alias_forms']=sorted(alias)
    expected={'rbx','r12','r13','r14','r15','rdi','r8','r9','r10','r11'}
    assert expected<=seen,(expected-seen)
    assert {(r,x) for r in expected for x in ['xmm0','xmm1']}<=seenpairs
    assert memops=={'addsd','subsd','mulsd','divsd'} and report['lhs_spill_loads']>0
    assert {'dst=a','dst=b','dst=a=b','separate'}<=alias
    return report

def machine_forwarding_review(d,csr,machine):
    """Exercise helpers' hidden RAX invariant through independently modeled IR."""
    report={'packets':0,'native_cases':0,'preexisting_sticky_flag_patterns':64,
            'controls':'Cartesian product of four rounding directions and FTZ/DAZ',
            'shapes':['previous result as lhs','previous result as rhs including a spill',
                      'constant lhs followed by forwarded rhs','shared spilled self operand']}
    oracle={}
    for opcode,name in [(44,'add'),(45,'sub'),(46,'mul'),(47,'div')]:
        fn=getattr(csr,name+'_bits');fn.argtypes=[U,U];fn.restype=U;oracle[opcode]=fn
    for callbank in [False,True]:
      for shape in range(4):
       prefix=[(1,70,0,0,0xffffffff),(1,71,0,0,1)]
       # The first four results stay live along with twelve parameters. High
       # numbered result vregs therefore spill, while their preceding value
       # may still be forwarded from RAX. Constant -1 is a negative qNaN bit
       # pattern and constant 1 is a subnormal carrier, not a float literal.
       seq=[(46,20,0,11,0),(44,21,1,10,0),(45,22,2,9,0),(47,23,3,8,0)]
       seq += [[(44,24,23,4,0),(45,24,24,5,0)],
               [(44,24,4,23,0),(45,24,5,24,0)],
               [(44,24,70,23,0),(47,24,71,24,0)],
               [(44,23,23,23,0),(46,24,23,23,0)]][shape]
       body=prefix+([(5,90,2,0,0)] if callbank else [])+seq+[(11,40,24,0,0)]
       for j in list(range(12))+[20,21,22,23,70,71]:body.append((27,40,40,j,0))
       body.append((6,40,0,0,0))
       main=[(1,0,0,0,0)]+[(11,100+j,0,0,0) for j in range(12)]+[(5,1,1,100,12),(6,1,0,0,0)]
       funcs=[(main,0),(body,12)]
       if callbank:funcs.append(([(1,0,0,0,0),(6,0,0,0,0)],0))
       fn=Native(run([machine],input=wire(funcs)).stdout,d/'forward.elf')
       try:
        for flags in range(64):
         for control in range(16):
          # Ordinary rounding/overflow, signed zeros/subnormals, and NaN
          # payloads are rotated independently of the full control product.
          rows=[[0x3ff0000000000001,0x4008000000000000,0xbfefffffffffffff,
                 0x7fefffffffffffff,1,0x8000000000000001,0,1<<63,
                 0x3fd0000000000000,0x3ff8000000000000,0x0010000000000000,0x3ff0000000000000],
                [0x7ff0000000000001,0x7ff80000000000ab,0xfff80000000000cd,
                 0xfff0000000000001,0,1,1<<63,0x7ff0000000000000,
                 0xfff0000000000000,0x3ff0000000000000,0x7fefffffffffffff,1]]
          args=rows[(flags+control)%2]
          mode=0x1f80|((control%4)<<13)|(((control//4)%2)<<15)|(((control//8)%2)<<6)|flags
          regs={j:v for j,v in enumerate(args)};regs[70]=MASK;regs[71]=1
          csr.setcsr(mode)
          for opcode,dst,x,y,k in seq:regs[dst]=oracle[opcode](regs[x],regs[y])
          wantcsr=csr.getcsr();want=regs[24]
          for j in list(range(12))+[20,21,22,23,70,71]:want^=regs[j]
          csr.setcsr(mode);got=fn.fn(*args);gotcsr=csr.getcsr()
          assert (got,gotcsr)==(want,wantcsr),('forwarding',callbank,shape,flags,control,hex(got),hex(want),hex(gotcsr),hex(wantcsr))
          report['native_cases']+=1
       finally:fn.close()
       report['packets']+=1
    return report

def machine_wide_spill_review(d,csr,machine):
    report={'packets':0,'native_cases':0,'largest_direct_fp_frame_displacement':0}
    for callbank in [False,True]:
     for opcode,name in [(44,'add'),(45,'sub'),(46,'mul'),(47,'div')]:
      oracle=getattr(csr,name+'_bits');oracle.argtypes=[U,U];oracle.restype=U
      body=([(5,120,2,0,0)] if callbank else [])
      for j in range(60):body.append((27,30+j,j%12,(j+1)%12,0))
      body += [(opcode,70,40,70,0),(opcode,40,40,70,0),(11,100,40,0,0)]
      for j in list(range(12))+list(range(30,90)):body.append((27,100,100,j,0))
      body.append((6,100,0,0,0))
      main=[(1,0,0,0,0)]+[(11,100+j,0,0,0) for j in range(12)]+[(5,1,1,100,12),(6,1,0,0,0)]
      funcs=[(main,0),(body,12)]
      if callbank:funcs.append(([(1,0,0,0,0),(6,0,0,0,0)],0))
      fn=Native(run([machine],input=wire(funcs)).stdout,d/'wide-spill.elf')
      for disp in re.findall(r'\b(?:movsd|addsd|subsd|mulsd|divsd)\s+-0x([0-9a-f]+)\(%rbp\)',fn.dis):
          report['largest_direct_fp_frame_displacement']=max(report['largest_direct_fp_frame_displacement'],int(disp,16))
      try:
       for k in range(16):
        rng=random.Random(1651120+k);args=[rng.getrandbits(64) for _ in range(12)]
        regs={j:v for j,v in enumerate(args)}
        for j in range(60):regs[30+j]=args[j%12]^args[(j+1)%12]
        mode=0x1f80|((k%4)<<13)|(((k//4)%2)<<15)|(((k//8)%2)<<6)|((k*11)%64)
        csr.setcsr(mode)
        regs[70]=oracle(regs[40],regs[70]);regs[40]=oracle(regs[40],regs[70]);wantcsr=csr.getcsr()
        want=regs[40]
        for j in list(range(12))+list(range(30,90)):want^=regs[j]
        csr.setcsr(mode);got=fn.fn(*args);gotcsr=csr.getcsr()
        assert (got,gotcsr)==(want,wantcsr),('wide spill',callbank,name,k)
        report['native_cases']+=1
      finally:fn.close()
      report['packets']+=1
    assert report['largest_direct_fp_frame_displacement']>128
    return report

def complex_review(csr,machine):
    sys.path.insert(0,str(ROOT/'tests/r165'))
    from complex_support import NativeComplex
    os.environ['KRU_COMPLEX165_MACHINE']=str(machine)
    report={'split_exact_products':0,'split_exact_reconstructions':0,'all_normal_exponent_preparations':0,
            'subnormal_leading_bit_preparations':0,'scalbn_directed_oracle_checks':0,
            'profile':'RN, gradual underflow; exact rational products and independently rounded power-of-two scaling'}
    csr.setcsr(0x1f80)
    # Around the integer splitter carry/tie on many separated high-part grids,
    # including high rounded to exactly 1 or 2. Sample all sign combinations.
    q=[0,1,2,3,7,15,31,63,127,255,1023,65535,(1<<24)-1,1<<24,(1<<25)-3,(1<<25)-2,(1<<25)-1]
    low=[0,1,(1<<26)-2,(1<<26)-1,1<<26,(1<<26)+1,(1<<26)+2,(1<<27)-2,(1<<27)-1]
    vals=[]
    for a in q:
      for b in low:
       raw=0x3ff0000000000000|(a<<27)|b
       for sign in [0,1<<63]:
        raw|=sign;high=(raw+(1<<26))&~((1<<27)-1)
        lv=value(raw)-value(high)
        assert Fraction(value(high))+Fraction(lv)==Fraction(value(raw))
        numerator,denominator=lv.as_integer_ratio()
        significant=abs(numerator).bit_length()-(abs(numerator)&-abs(numerator)).bit_length()+1 if numerator else 0
        assert significant<=27
        vals.append(raw);report['split_exact_reconstructions']+=1
    vals.extend([0,1<<63])
    with NativeComplex('prod') as fn:
      for i,x in enumerate(vals):
       for delta in [0,1,7,47,len(vals)//2,len(vals)-1]:
        y=vals[(i+delta)%len(vals)];p,e=fn.raw(x,0,y)
        assert p==bits(value(x)*value(y)),('rounded product/sign',hex(x),hex(y))
        assert Fraction(value(p))+Fraction(value(e))==Fraction(value(x))*Fraction(value(y)),('TwoProduct',hex(x),hex(y),hex(p),hex(e))
        report['split_exact_products']+=1
    mantissas=[0,1,(1<<26)-1,1<<26,(1<<52)-1]
    with NativeComplex('prepare') as fn:
      for exponent in range(1,2047):
       for mantissa in mantissas:
        for sign in [0,1<<63]:
         raw=sign|(exponent<<52)|mantissa
         want=(sign|0x3ff0000000000000|mantissa,(exponent-1023)&MASK)
         assert fn.raw(raw)==want,('prepare normal',hex(raw))
         report['all_normal_exponent_preparations']+=1
      for lead in range(52):
       for mantissa in {1<<lead,(1<<(lead+1))-1,(1<<lead)|1}:
        for sign in [0,1<<63]:
         raw=sign|mantissa;unit=sign|0x3ff0000000000000|((mantissa<<(52-lead))&((1<<52)-1))
         assert fn.raw(raw)==(unit,(lead-1074)&MASK),('prepare subnormal',hex(raw))
         report['subnormal_leading_bit_preparations']+=1
    with NativeComplex('scalbn') as fn:
      for exponent in range(1,2047):
       # Deliberately cross both normal fast-path edges and retain mantissa
       # bits at a rounding-sensitive boundary. Alternate signs.
       raw=((exponent&1)<<63)|(exponent<<52)|((1<<52)-1)
       for target in [0,1,2,1023,2045,2046,2047]:
        n=target-exponent
        try:want=bits(math.ldexp(value(raw),n))
        except OverflowError:want=(raw&(1<<63))|0x7ff0000000000000
        assert fn.raw(raw,0,n&MASK)==want,('scalbn boundary',hex(raw),n)
        report['scalbn_directed_oracle_checks']+=1
      for raw in [1,(1<<52)-1,1<<52,0x7fefffffffffffff,0x8000000000000001]:
       for n in [-(1<<63),-4097,-1075,-1074,-1023,-1022,1022,1023,4097,(1<<63)-1]:
        try:want=bits(math.ldexp(value(raw),max(-4096,min(4096,n))))
        except OverflowError:want=(raw&(1<<63))|0x7ff0000000000000
        assert fn.raw(raw,0,n&MASK)==want,('scalbn extreme',hex(raw),n)
        report['scalbn_directed_oracle_checks']+=1
    return report

def qr_library(path):
    lib=C.CDLL(str(path));f={k:getattr(lib,'kru_sci164_qr_'+k) for k in ['factor','solve','apply','thin_q']}
    f['factor'].argtypes=[P,Z,Z,P,Z,P,Z,P,Z]
    f['solve'].argtypes=[P,P,Z,Z,P,P,Z,P,Z]
    f['apply'].argtypes=[P,P,Z,Z,P,C.c_int,P,Z,P,Z]
    f['thin_q'].argtypes=[P,P,Z,Z,P,Z,P,Z]
    for fun in f.values():fun.restype=C.c_int
    return lib,f

def qr_review(d,csr):
    source=ROOT/'runtime/science164/kru_science164.S'
    run(['as','--64','-o',d/'qr-plain.o',source])
    run(['strip','--strip-unneeded',d/'qr-plain.o'])
    pinned=bytes.fromhex((ROOT/'runtime/science164/libkru_science164.o.hex').read_text())
    assert (d/'qr-plain.o').read_bytes()==pinned,'review source does not reproduce pinned QR object'
    run(['ld','-shared','-z','noexecstack','-o',d/'qr-plain.so',d/'qr-plain.o'])
    dis=run(['objdump','-d','-Mintel','--no-show-raw-insn',d/'qr-plain.o'],text=True).stdout
    mnemonics=[]
    for line in dis.splitlines():
        mat=re.match(r'\s*[0-9a-f]+:\s+([a-z0-9]+)\s*(.*)',line)
        if mat:
            assert not mat[1].startswith('v'),('optional vector instruction',mat[0])
            if 'xmm' in mat[2]:mnemonics.append(mat[1])
    assert set(mnemonics)<={'pxor','ucomisd','movsd','andpd','maxsd','divsd','mulsd','subsd','movapd',
                           'addsd','sqrtsd','xorpd','orpd','movq','movupd','unpcklpd','mulpd','subpd',
                           'addpd','movdqa','movdqu','pand','pcmpeqd','pmovmskb'}
    # Expose only the private integer scan in a separate observer object;
    # production source/object bytes are not changed.
    (d/'qr-exposed.S').write_text(source.read_text()+'''
.text
.globl review_finite
review_finite: jmp .Lfinite
.section .note.GNU-stack,"",@progbits
''')
    run(['as','--64','-o',d/'qr-exposed.o',d/'qr-exposed.S'])
    run(['ld','-shared','-z','noexecstack','-o',d/'qr.so',d/'qr-exposed.o'])
    exposed=C.CDLL(str(d/'qr.so'));finite=exposed.review_finite
    finite.argtypes=[C.c_void_p,Z];finite.restype=C.c_int
    lib,fun=qr_library(d/'qr-plain.so')
    baseline=d/'qr-baseline.o';baseline.write_bytes(bytes.fromhex((ROOT.parent/'Kru-R164-Baseline/runtime/science164/libkru_science164.o.hex').read_text()))
    run(['ld','-shared','-z','noexecstack','-o',d/'qr-baseline.so',baseline])
    oldlib,oldfun=qr_library(d/'qr-baseline.so')
    report={'integer_finite_exponent_checks':0,'finite_guard_checks':0,
            'compact_reflector_thin_q_bit_comparisons':0,'public_error_atomicity_checks':0,
            'compact_reflector_scalar_schedule_checks':0,
            'logical_count_poison_tail_checks':0,
            'candidate_object_sha256':hashlib.sha256(pinned).hexdigest(),
            'source_reproduces_pinned_object':True,'observed_xmm_mnemonics':sorted(set(mnemonics)),
            'baseline_object_sha256':sha(baseline)}
    words=(U*3)(0,0,0)
    # Every exponent field, both signs, quiet/signaling mantissa classes in
    # both packed lanes and scalar tail; deliberately include low 32 bits 0
    # and nonzero, since those comparison lanes must be ignored.
    for exponent in range(2048):
     for sign in [0,1<<63]:
      for mantissa in [0,1,1<<51,(1<<52)-1]:
       raw=sign|(exponent<<52)|mantissa
       for position in range(3):
        words[:]=[0,0,0];words[position]=raw
        mode=0x1f80|((exponent%4)<<13)|((mantissa%2)<<15)|((position%2)<<6)|(exponent%64)
        csr.setcsr(mode);got=finite(C.addressof(words),3);after=csr.getcsr()
        assert got==(1 if exponent==2047 else 0) and after==mode,('finite',hex(raw),position,got,hex(after),hex(mode))
        report['integer_finite_exponent_checks']+=1
    csr.setcsr(0x1f80)
    libc=C.CDLL(None);libc.mmap.restype=C.c_void_p;libc.mmap.argtypes=[C.c_void_p,Z,C.c_int,C.c_int,C.c_int,C.c_long]
    libc.mprotect.argtypes=[C.c_void_p,Z,C.c_int];libc.munmap.argtypes=[C.c_void_p,Z]
    addr=libc.mmap(None,12288,0,0x22,-1,0);assert addr!=C.c_void_p(-1).value
    assert libc.mprotect(addr+4096,4096,3)==0
    try:
     assert finite(addr,0)==0;report['finite_guard_checks']+=1
     for count in range(1,10):
      start=addr+8192-count*8;arr=(U*count).from_address(start)
      for position in range(count):
       arr[:]=[0]*count;arr[position]=0x7ff0000000000001
       assert finite(start,count)==1;report['finite_guard_checks']+=1
      arr[:]=[0x7fefffffffffffff]*count
      assert finite(start,count)==0;report['finite_guard_checks']+=1
    finally:assert libc.munmap(addr,12288)==0
    def ptr(a):return C.cast(a,P)
    # Synthetic compact factors with valid individual Householder vectors,
    # independent of factor's output distribution. Cover n%4 and m==n tails,
    # mixed zero tau, signed-zero tails, and skipped identity columns.
    for m in range(1,14):
     for n in range(1,m+1):
      for zeros in [False,True]:
       qr=(D*(m*n))();tau=(D*n)()
       for k in range(n):
        qr[k*n+k]=1.
        for i in range(k+1,m):qr[i*n+k]=(-0. if (i+k)%3==0 else ((i*11+k*7)%17-8)/32.)
        tau[k]=0. if zeros and k%2 else 2./(1.+sum(qr[i*n+k]**2 for i in range(k+1,m)))
       got=[]
       for api in [oldfun,fun]:
        out=(D*(m*n+2))(*([83.]*(m*n+2)));work=(D*(m*n+2))(*([84.]*(m*n+2)))
        rc=api['thin_q'](qr,tau,m,n,out,m*n,work,m*n)
        assert rc==0 and out[-1]==83. and out[-2]==83. and work[-1]==84. and work[-2]==84.
        got.append(bytes(out))
       assert got[0]==got[1],('compact thinQ',m,n,zeros)
       # Separate Python scalar Kahan schedule, without a vector library or
       # fused expression. Inspect all columns, including the skipped zeros.
       q=[[1. if i==j else 0. for j in range(n)] for i in range(m)]
       for k in reversed(range(n)):
        if tau[k]==0.:continue
        for j in range(n):
         total=q[k][j];comp=0.
         for i in range(k+1,m):
          product=qr[i*n+k]*q[i][j]
          adjusted=product-comp
          updated=total+adjusted
          comp=(updated-total)-adjusted
          total=updated
         total=total*tau[k]
         q[k][j]=q[k][j]-total
         for i in range(k+1,m):
          product=qr[i*n+k]*total
          q[i][j]=q[i][j]-product
       expected=struct.pack('<'+'d'*(m*n+2),*[q[i][j] for i in range(m) for j in range(n)],83.,83.)
       assert got[1]==expected,('independent scalar thinQ schedule',m,n,zeros)
       report['compact_reflector_thin_q_bit_comparisons']+=1
       report['compact_reflector_scalar_schedule_checks']+=1
    # Nonfinite payloads in declared capacity tails are outside logical scans.
    m,n=9,8;qr=(D*(m*n+2))();tau=(D*(n+2))();b=(D*(m+2))()
    for k in range(n):qr[k*n+k]=1.
    for a in [qr,tau,b]:
     C.cast(a,C.POINTER(U))[len(a)-1]=0x7ff0000000000001
     C.cast(a,C.POINTER(U))[len(a)-2]=0xfff0000000000000
    for name in ['solve','apply','thin_q']:
     out=(D*(m*n+3))(*([85.]*(m*n+3)));work=(D*(m*n+n+3))(*([86.]*(m*n+n+3)))
     args={'solve':[qr,tau,m,n,b,out,n+2,work,m+2],
           'apply':[qr,tau,m,n,b,1,out,m+2,work,m+2],
           'thin_q':[qr,tau,m,n,out,m*n+2,work,m*n+2]}[name]
     assert fun[name](*args)==0
     report['logical_count_poison_tail_checks']+=1
    # Full declared output/workspace spans, including excess capacity, must
    # reject overlaps even when the logical outputs would not overlap.
    backing=(D*512)(*([87.]*512));before=bytes(backing)
    inptr=C.cast(C.byref(backing,8*32),P)
    outptr=C.cast(C.byref(backing,8*0),P)
    tptr=C.cast(C.byref(backing,8*200),P)
    bptr=C.cast(C.byref(backing,8*220),P)
    wptr=C.cast(C.byref(backing,8*300),P)
    for name in ['factor','solve','apply','thin_q']:
     args={'factor':[inptr,5,4,outptr,33,tptr,4,wptr,24],
           'solve':[inptr,tptr,5,4,bptr,outptr,33,wptr,5],
           'apply':[inptr,tptr,5,4,bptr,0,outptr,33,wptr,5],
           'thin_q':[inptr,tptr,5,4,outptr,33,wptr,20]}[name]
     assert fun[name](*args)==-2 and bytes(backing)==before,(name,'full output span')
     report['public_error_atomicity_checks']+=1
     # Move output to safe location and make workspace's unused tail reach
     # the read-only input at index32 from below it.
     output_index={'factor':3,'solve':5,'apply':6,'thin_q':4}[name]
     args[output_index]=C.cast(C.byref(backing,8*250),P)
     cap_index={'factor':4,'solve':6,'apply':7,'thin_q':5}[name]
     args[cap_index]=20 if name in ['factor','thin_q'] else 5
     args[-2]=outptr;args[-1]=33
     assert fun[name](*args)==-2 and bytes(backing)==before,(name,'full workspace span')
     report['public_error_atomicity_checks']+=1
    # Range failure after earlier workspace writes must preserve both outputs.
    matrix=(D*(m*n))()
    for i in range(m):
     for j in range(n):matrix[i*n+j]=(1. if i==j else .03125*(1+(i+j)%3)) if j!=n-1 else math.ldexp(1.9999999999999998,1023)
    out=(D*(m*n))(*([91.]*(m*n)));tout=(D*n)(*([92.]*n));work=(D*(m*n+n))()
    assert fun['factor'](matrix,m,n,out,m*n,tout,n,work,m*n+n)==-6
    assert bytes(out)==bytes((D*(m*n))(*([91.]*(m*n)))) and bytes(tout)==bytes((D*n)(*([92.]*n)))
    report['public_error_atomicity_checks']+=1
    return report

def main():
    sources=['compiler/machine/machine37.S','stdlib/math/cx164.kru','stdlib/math/real160/scaling.kru',
             'runtime/science164/kru_science164.S','include/kru_science164.h']
    report={'source_sha256':{p:sha(ROOT/p) for p in sources},'timings':'none','findings':[]}
    with tempfile.TemporaryDirectory(prefix='r165-review-numeric-') as temp:
      d=Path(temp);machine=d/'machine.elf'
      run(['as','--64','-o',d/'machine.o',ROOT/sources[0]])
      run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu','-o',machine,d/'machine.o'])
      report['review_backend_sha256']=sha(machine)
      (d/'observer.S').write_text(OBSERVER);run(['cc','-shared','-fPIC','-o',d/'observer.so',d/'observer.S'])
      csr=C.CDLL(str(d/'observer.so'));csr.getcsr.restype=C.c_uint32;csr.setcsr.argtypes=[C.c_uint32]
      original=csr.getcsr()
      try:
       report['machine']=machine_review(d,csr,machine)
       report['machine_forwarding']=machine_forwarding_review(d,csr,machine)
       report['machine_wide_spill']=machine_wide_spill_review(d,csr,machine)
       print('machine probes passed',flush=True)
       report['complex']=complex_review(csr,machine);print('complex probes passed',flush=True)
       report['qr']=qr_review(d,csr);print('QR probes passed',flush=True)
      finally:csr.setcsr(original)
    assert report['source_sha256']=={p:sha(ROOT/p) for p in sources},'sources changed during observer run'
    (HERE/'results.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report,indent=2))
if __name__=='__main__':main()
