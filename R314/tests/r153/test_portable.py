from pathlib import Path
import unittest,tempfile,subprocess as S,ctypes as C
R=Path(__file__).resolve().parents[2]
class Portable(unittest.TestCase):
 def test_dispatch_caps_have_native_kernels(self):
  source=(R/'runtime/linalg152/linalg152.S').read_text()
  self.assertIn('.kernel_sse2:',source,'SSE2 register-tile backend is missing')
  self.assertIn('.kernel_avx_' ,source,'AVX2 register-tile backend is missing')
  for cap in [0,1,2]:
   with tempfile.TemporaryDirectory() as td:
    d=Path(td);(d/'la.S').write_text(source+'\n.global la153_detect\n.set la153_detect,.detect512\n')
    S.run(['as','--64','--defsym',f'LA153_MAX_ISA={cap}','-o',d/'la.o',d/'la.S'],check=True,capture_output=True);S.run(['ld','-shared','-z','noexecstack','-o',d/'la.so',d/'la.o'],check=True,capture_output=True)
    f=C.CDLL(str(d/'la.so')).la153_detect;f.restype=C.c_int;self.assertLessEqual(f(),cap)

 def test_sandybridge_has_an_avx_without_fma_path(self):
  source=(R/'runtime/linalg152/linalg152.S').read_text()
  # Independent fake CPUID responses and XCR0; no optional data instruction
  # is executed by this detector-only test,even on a real SSE2-only host.
  for leaf1,leaf7,xcr,want in [(0,0,0,0),(0x18000000,0,6,1),(0x18001000,32,6,1),(0x18000000,65536,230,2),(0x18001000,65568,2,0),(0x18001000,65568,6,1)]:
   fake=f"\n.text\n.fakecpuid:\n cmp eax,0\n je .f0\n cmp eax,1\n je .f1\n xor eax,eax\n mov ebx,{leaf7}\n xor ecx,ecx\n xor edx,edx\n ret\n.f0:\n mov eax,7\n ret\n.f1:\n mov ecx,{leaf1}\n ret\n.global la153_detect\n.set la153_detect,.detect512\n"
   text=source.replace(' cpuid\n',' call .fakecpuid\n').replace(' xgetbv\n',f' mov eax,{xcr}\n xor edx,edx\n')+fake
   with tempfile.TemporaryDirectory() as td:
    d=Path(td);(d/'la.S').write_text(text);S.run(['as','--64','-o',d/'la.o',d/'la.S'],check=True,capture_output=True);S.run(['ld','-shared','-o',d/'la.so',d/'la.o'],check=True,capture_output=True)
    f=C.CDLL(str(d/'la.so')).la153_detect;f.restype=C.c_int;self.assertEqual(f(),want,(leaf1,leaf7,xcr))
 def test_each_selected_kernel_is_actually_entered(self):
  from tests.r152.test_matrix import View
  source=(R/'runtime/linalg152/linalg152.S').read_text();labels=['.kernel_sse2:','.kernel_avx_ordered:','.kernel_avx_fma:','LA152_KERNEL .kernel_ordered,0','LA152_KERNEL .kernel_fma,1']
  # Macro expansion labels are generated; instrument the macro body by its
  # fused argument,without changing the production source or installed bytes.
  text=source
  for idx,label in enumerate(labels[:3]):text=text.replace(label,label+f'\n inc qword ptr [rip+la153_counts+{idx*8}]',1)
  text=text.replace('\\name:\n push rbx','\\name:\n.if \\fused\n inc qword ptr [rip+la153_counts+32]\n.else\n inc qword ptr [rip+la153_counts+24]\n.endif\n push rbx',1)
  text+='\n.global la153_detect\n.set la153_detect,.detect512\n.global la153_cache\n.set la153_cache,.cpu512\n.data\n.balign 8\n.global la153_counts\n.protected la153_counts\nla153_counts: .zero 40\n'
  for cap in [0,1,2]:
   with tempfile.TemporaryDirectory() as td:
    d=Path(td);(d/'la.S').write_text(text);S.run(['as','--64','--defsym',f'LA153_MAX_ISA={cap}','-o',d/'la.o',d/'la.S'],check=True,capture_output=True);S.run(['ld','-shared','-o',d/'la.so',d/'la.o'],check=True,capture_output=True)
    lib=C.CDLL(str(d/'la.so'));detect=lib.la153_detect;detect.restype=C.c_int;isa=detect();cache=C.c_uint32.in_dll(lib,'la153_cache').value;counts=(C.c_uint64*5).in_dll(lib,'la153_counts');f=lib.kru_la_f64_matmul;f.argtypes=[C.POINTER(View)]*3+[C.c_void_p,C.c_size_t,C.c_uint]
    a=(C.c_double*24)(*([1]*24));b=(C.c_double*48)(*([1]*48));c=(C.c_double*128)();av=View(C.addressof(a),24,0,8,3,3,1);bv=View(C.addressof(b),48,0,3,16,16,1);cv=View(C.addressof(c),128,0,8,16,16,1)
    for flags in [0,1]:
     for j in range(5):counts[j]=0
     self.assertEqual(f(C.byref(cv),C.byref(av),C.byref(bv),None,0,flags),0);self.assertTrue(all(x==3 for x in c))
     idx=0 if isa==0 else ((2 if flags and cache&4 else 1) if isa==1 else (4 if flags and cache&4 else 3));expected=[0]*5;expected[idx]=[8,4,1][isa];self.assertEqual(list(counts),expected,(cap,isa,flags))
    # A caller with AVX state but no FMA3 must stay in ordered kernels.
    C.c_uint32.in_dll(lib,'la153_cache').value=cache&~4
    for j in range(5):counts[j]=0
    self.assertEqual(f(C.byref(cv),C.byref(av),C.byref(bv),None,0,1),0)
    idx=[0,1,3][isa];expected=[0]*5;expected[idx]=[8,4,1][isa];self.assertEqual(list(counts),expected,'FMA executed without its capability bit')

 def test_portable_path_packs_large_panel(self):
  from tests.r152.test_matrix import View
  source=(R/'runtime/linalg152/linalg152.S').read_text()
  self.assertIn('.pack_fast_row:',source,'contiguous packing is still scalar')
  text=source.replace('.pack_fast_row:','.pack_fast_row:\n inc qword ptr [rip+la153_packcount]',1)
  for name in ['sse2','avx_ordered','avx_fma']:text=text.replace('.kernel_'+name+':','.kernel_'+name+':\n inc qword ptr [rip+la153_count]',1)
  text+='\n.global la153_detect\n.set la153_detect,.detect512\n.data\n.balign 8\n.global la153_count\n.protected la153_count\nla153_count: .quad 0\n.global la153_packcount\n.protected la153_packcount\nla153_packcount: .quad 0\n'
  for cap in [0,1]:
   with tempfile.TemporaryDirectory() as td:
    d=Path(td);(d/'la.S').write_text(text);S.run(['as','--64','--defsym',f'LA153_MAX_ISA={cap}','-o',d/'la.o',d/'la.S'],check=True,capture_output=True);S.run(['ld','-shared','-o',d/'la.so',d/'la.o'],check=True,capture_output=True)
    lib=C.CDLL(str(d/'la.so'));detect=lib.la153_detect;detect.restype=C.c_int;isa=detect();f=lib.kru_la_f64_matmul;f.argtypes=[C.POINTER(View)]*3+[C.c_void_p,C.c_size_t,C.c_uint];count=C.c_uint64.in_dll(lib,'la153_count')
    a=(C.c_double*(64*257))(*([1]*(64*257)));b=(C.c_double*(257*128))(*([1]*(257*128)));c=(C.c_double*8192)();av=View(C.addressof(a),len(a),0,64,257,257,1);bv=View(C.addressof(b),len(b),0,257,128,128,1);cv=View(C.addressof(c),8192,0,64,128,128,1);w=C.create_string_buffer(16384)
    self.assertEqual(f(C.byref(cv),C.byref(av),C.byref(bv),w,16384,0),0);self.assertTrue(all(x==257 for x in c));self.assertEqual(count.value,2560 if isa==0 else 1280,'portable path did not split K into bounded packed panels');self.assertEqual(C.c_uint64.in_dll(lib,'la153_packcount').value,257*4)
 def test_last_single_column_does_not_pack_unused_slots(self):
  from tests.r152.test_matrix import View
  source=(R/'runtime/linalg152/linalg152.S').read_text();text=source.replace('.pack_row:','.pack_row:\n inc qword ptr [rip+la153_rows]',1)+'\n.data\n.balign 8\n.global la153_rows\n.protected la153_rows\nla153_rows: .quad 0\n'
  for cap in [0,1,2]:
   with tempfile.TemporaryDirectory() as td:
    d=Path(td);(d/'la.S').write_text(text);S.run(['as','--64','--defsym',f'LA153_MAX_ISA={cap}','-o',d/'la.o',d/'la.S'],check=True,capture_output=True);S.run(['ld','-shared','-o',d/'la.so',d/'la.o'],check=True,capture_output=True);lib=C.CDLL(str(d/'la.so'));f=lib.kru_la_f64_matmul;f.argtypes=[C.POINTER(View)]*3+[C.c_void_p,C.c_size_t,C.c_uint]
    a=(C.c_double*(64*257))(*([1]*(64*257)));b=(C.c_double*(257*261))(*([1]*(257*261)));c=(C.c_double*(64*129))();av=View(C.addressof(a),len(a),0,64,257,257,1);bv=View(C.addressof(b),len(b),256,257,129,261,-2);cv=View(C.addressof(c),len(c),0,64,129,129,1);w=C.create_string_buffer(16384)
    self.assertEqual(f(C.byref(cv),C.byref(av),C.byref(bv),w,16384,0),0);self.assertTrue(all(x==257 for x in c));self.assertEqual(C.c_uint64.in_dll(lib,'la153_rows').value,4*257,'unused padded final column was packed')
