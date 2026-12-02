import ctypes as C, subprocess as S, tempfile, random, pathlib
R=pathlib.Path(__file__).resolve().parents[2];rng=random.Random(800146)
U=C.c_uint32; Q=C.c_uint64; P=C.POINTER(U); PQ=C.POINTER(Q); Z=C.c_size_t
checks=0
with tempfile.TemporaryDirectory(prefix='r146-independent-') as td:
 d=pathlib.Path(td); src=d/'kernels.S';src.write_text((R/'runtime/math52/ntt146.S').read_text().replace('.hidden kru_ntt146_', '#.hidden kru_ntt146_'))
 S.run(['as','--64','-o',d/'k.o',src],check=True);S.run(['ld','-shared','-o',d/'k.so',d/'k.o'],check=True);l=C.CDLL(str(d/'k.so'));assert l.kru_ntt146_available()==1
 fill=l.kru_ntt146_fill_bits;fill.argtypes=[PQ,Z,P,Z,U]
 crt=l.kru_ntt146_crt;crt.argtypes=[P,P,PQ,Z,U]
 for bits in range(16,24):
  for words in range(1,101):
   val=rng.getrandbits(words*64);a=(Q*words).from_buffer_copy(val.to_bytes(words*8,'little'));count=(words*64+bits-1)//bits;n=max(8,1<<(count-1).bit_length());out=(U*(n+2))(*([0xbad]* (n+2)))
   fill(a,words,C.cast(C.byref(out,4),P),n,bits)
   assert out[0]==out[-1]==0xbad
   assert list(out)[1:-1]==[(val>>(bits*i))&((1<<bits)-1) for i in range(n)];checks+=1
   n=max(8,((count+7)//8)*8);M=2130706433*2113929217
   coeff=[rng.choice([0,M-1,M//2,rng.randrange(M)]) for _ in range(n)]
   p1=(U*n)(*[v%2130706433 for v in coeff]);p2=(U*n)(*[v%2113929217 for v in coeff]);out=(Q*(words+2))(*([0xbeef]*(words+2)))
   crt(p2,p1,C.cast(C.byref(out,8),PQ),words,bits)
   expected=sum(v<<(i*bits) for i,v in enumerate(coeff))% (1<<(64*words))
   assert int.from_bytes(C.string_at(C.byref(out,8),words*8),'little')==expected,(bits,words)
   assert out[0]==out[-1]==0xbeef;checks+=1
 code=l.kru_ntt146_codelet;code.argtypes=[P,Z,U,P,C.c_int]
 for p,g in [(2130706433,3),(2113929217,5)]:
  roots=[pow(g,(p-1)//(1<<k),p) for k in range(1,4)];table=[]
  for rr in [roots,[pow(w,p-2,p) for w in roots]]:
   for order in [3,2]:
    w=[pow(rr[order-1],i%(1<<(order-1)),p) for i in range(8)];table+=w+[(v<<32)//p for v in w]
  table=(U*64)(*table)
  for case in range(100):
   values=[rng.randrange(p) for _ in range(8)];a=(U*8)(*values);code(a,8,p,table,0)
   expect=[sum(values[j]*pow(roots[-1],j*int(f'{i:03b}'[::-1],2),p) for j in range(8))%p for i in range(8)]
   assert list(a)==expect;code(a,8,p,table,1);assert list(a)==[8*v%p for v in values];checks+=2
 print('PASS independent direct digit extraction, full-domain CRT carry/packing, naive-DFT codelet:',checks,'cases')
