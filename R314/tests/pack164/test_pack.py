#!/usr/bin/env python3
"""Real native selective-loader and authenticated data regression harness."""
from pathlib import Path
import argparse,json,math,os,random,struct,subprocess as S,tempfile,unittest
from selector import selector
R=Path(__file__).resolve().parents[2]
ap=argparse.ArgumentParser();ap.add_argument('--pack-dir',type=Path,default=R/'runtime/pack164');ap.add_argument('--loader',type=Path);ap.add_argument('--evidence',type=Path,default=R/'docs/evidence/r164/pack-regression.json');a=ap.parse_args();a.loader=a.loader or a.pack_dir/'loader.elf'
assert a.loader.is_file(),'Demand-pack runtime has not been built/published'
PACK=a.pack_dir/'math164.kpack';RAW=PACK.read_bytes();CAT=json.loads((PACK.parent/'catalog.json').read_text())
ENTRIES=CAT['entries'];ID={e['name']:e['id'] for e in ENTRIES}
ABS=ID['math::real160::bits::abs']
MAIN_CLOSURE=set();todo=[1]
while todo:
    ident=todo.pop()
    if ident in MAIN_CLOSURE:continue
    MAIN_CLOSURE.add(ident);todo.extend(t for _,t in ENTRIES[ident]['relocations'])
bits=lambda x:struct.unpack('<Q',struct.pack('<d',x))[0]

class Pack(unittest.TestCase):
    def setUp(self):self.tmp=tempfile.TemporaryDirectory(prefix='kru-pack-test-');self.d=Path(self.tmp.name)
    def tearDown(self):self.tmp.cleanup()
    def invoke(self,ident,args=(),pack=PACK,emit=False):
        cmd=[a.loader]+(['--emit'] if emit else [])+[pack,selector(a.pack_dir,ident),*map(str,args)]
        return S.run(cmd,capture_output=True,timeout=5)
    def bad(self,blob,ident=ABS):
        f=self.d/'bad.kpack';f.write_bytes(blob);p=self.invoke(ident,[bits(-3.5)] if ident==ABS else [],pack=f)
        self.assertEqual(p.returncode,1,p.stderr);self.assertEqual(p.stdout,b'')
    def test_catalog_binding_and_names(self):
        catalog = a.pack_dir/'CATALOG-ID'
        if not catalog.is_file():
            self.skipTest('historical control uses numeric ordinals')
        current = catalog.read_text().strip()
        for token in ('1', '0'*64+':1', 'check_0', 'math::real160::missing'):
            p = S.run([a.loader, PACK, token], capture_output=True, timeout=5)
            self.assertEqual((p.returncode, p.stdout), (1, b''))
            self.assertIn(b'CATALOG-ID:ID', p.stderr)
        for token in ('main', current+':1'):
            p = S.run([a.loader, PACK, token], capture_output=True, timeout=5)
            self.assertEqual((p.returncode, p.stdout), (0, bytes(8)))
        for row in (a.pack_dir/'FUNCTIONS.tsv').read_text().splitlines()[1:]:
            ident, name, arity = row.split('\t')
            args = ['0']*int(arity)
            p = S.run([a.loader, PACK, name, *args], capture_output=True, timeout=5)
            q = self.invoke(int(ident), args)
            self.assertEqual((p.returncode, p.stdout), (q.returncode, q.stdout), name)

    def test_all67_same_assertion_bearing_program(self):
        p=self.invoke(1);self.assertEqual(p.returncode,0,p.stderr);self.assertEqual(p.stdout,bytes(8))
    def test_emit_same_all67_program(self):
        p=self.invoke(1,emit=True);self.assertEqual(p.returncode,0,p.stderr)
        f=self.d/'all67';f.write_bytes(p.stdout);f.chmod(0o755)
        self.assertEqual(S.run([f],capture_output=True,timeout=5).returncode,0)
    def test_compact_emitted_all67_file(self):
        p=self.invoke(1,emit=True);self.assertEqual(p.returncode,0,p.stderr)
        closure=set();todo=[1]
        while todo:
            ident=todo.pop()
            if ident in closure:continue
            closure.add(ident);todo.extend(t for _,t in ENTRIES[ident]['relocations'])
        self.assertEqual(len(p.stdout),512+sum((ENTRIES[i]['code_bytes']+15)&~15 for i in closure),'proof/relocation metadata should not remain in emitted executable')
    def test_exact_integer_subsets(self):
        rng=random.Random(164)
        xs=[0,1,2,3,(1<<64)-1]+[rng.getrandbits(64) for _ in range(64)]
        for x in xs:
            p=self.invoke(ID['math::disc160::int::isqrt'],[x]);self.assertEqual(p.returncode,0,p.stderr)
            self.assertEqual(struct.unpack('<Q',p.stdout)[0],math.isqrt(x))
    def test_modular_subset_full_width_arguments(self):
        rng=random.Random(1641)
        for _ in range(32):
            x,y,n=[rng.getrandbits(64) for _ in range(3)]
            p=self.invoke(ID['math::disc160::mod::mul'],[x,y,n]);self.assertEqual(p.returncode,0,p.stderr)
            self.assertEqual(struct.unpack('<Q',p.stdout)[0],x*y%n if n else 0)
    def test_scalar_abs_does_not_need_other_functions(self):
        p=self.invoke(ABS,[bits(-3.5)]);self.assertEqual((p.returncode,p.stdout),(0,struct.pack('<d',3.5)))
    def test_unused_payload_and_directory_corruption_is_not_loaded(self):
        d=bytearray(RAW);other=ENTRIES[1];d[other['file_offset']+other['code_offset']]^=0x80
        d[64+64*1:128+64*1]=bytes(64)
        f=self.d/'unused.kpack';f.write_bytes(d);p=self.invoke(ABS,[bits(-3.5)],pack=f)
        self.assertEqual((p.returncode,p.stdout),(0,struct.pack('<d',3.5)))
    def test_selected_code_header_and_proof_tampering(self):
        e=ENTRIES[ABS]
        for pos in [e['file_offset'],e['file_offset']+8,e['file_offset']+e['code_offset'],e['file_offset']+e['block_bytes']-1]:
            d=bytearray(RAW);d[pos]^=1;self.bad(d)
    def test_shared_upper_proof_tampering(self):
        e=ENTRIES[ABS]
        for level in range(CAT['upper_proof_depth']):
            d=bytearray(RAW)
            d[e['upper_proof_offset']+level*32]^=1
            self.bad(d)
    def test_cached_group_root_never_skips_payload_verification(self):
        # Mutate each payload in main's closure, including later members
        # of a group whose upper proof is already cached, and require rejection.
        for ident in sorted(MAIN_CLOSURE):
            e=ENTRIES[ident];d=bytearray(RAW);d[e['file_offset']+e['code_offset']]^=1
            self.bad(d,ident=1)
    def test_all130_eligible_emits_equal_r163(self):
        if not CAT.get('format_only'):self.skipTest('Exact old-code identity is verified separately against preserved frozen format control')
        baseline=R/'runtime/pack163'
        checked=0
        for e in ENTRIES:
            if not (e['id'] and e['argc']<=1 and 1<=e['low']<=4 and e['high']==0):continue
            p=self.invoke(e['id'],emit=True)
            before=S.run([baseline/'loader.elf','--emit',baseline/'math163.kpack',str(e['id'])],capture_output=True,timeout=5)
            self.assertEqual((p.returncode,before.returncode),(0,0),e['name'])
            self.assertEqual(p.stdout,before.stdout,e['name']);checked+=1
        self.assertEqual(checked,130)
    def test_directory_fields_and_padding_tampering(self):
        for off in range(0,64,4):
            d=bytearray(RAW);d[64+64*ABS+off]^=1;self.bad(d)
    def test_fixed_header_tampering_and_wrong_size(self):
        for off in range(0,64,4):
            d=bytearray(RAW);d[off]^=1;self.bad(d)
        self.bad(RAW[:-1]);self.bad(RAW+b'\0')
    def test_external_arity_and_numeric_argument_checks(self):
        cases=[(0,[]),(256,[]),(1,[1]),(ABS,[]),(ABS,['-1']),(ABS,['18446744073709551616']),(ABS,['1x']),(ABS,[''])]
        for ident,args in cases:
            p=self.invoke(ident,args);self.assertEqual(p.returncode,1,p.stderr);self.assertEqual(p.stdout,b'')
    def test_symlink_and_fifo_rejection(self):
        link=self.d/'link';link.symlink_to(PACK);p=self.invoke(ABS,[1],pack=link)
        self.assertEqual(p.returncode,1);self.assertEqual(p.stdout,b'')
        fifo=self.d/'fifo';os.mkfifo(fifo);p=self.invoke(ABS,[1],pack=fifo)
        self.assertEqual(p.returncode,1);self.assertEqual(p.stdout,b'')

if __name__=='__main__':
    result=unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromTestCase(Pack))
    evidence=dict(status='PASS' if result.wasSuccessful() else 'FAIL',tests_run=result.testsRun,
                  failures=len(result.failures),errors=len(result.errors),format_only=bool(CAT.get('format_only')),catalog_function_count=len(ENTRIES),
                  all67_loaded_function_count=len(MAIN_CLOSURE),individual_selected_payload_corruptions_rejected=len(MAIN_CLOSURE),eligible_emitted_ELFs_identical_to_R163=130 if CAT.get('format_only') else None,
                  provider_ELF_identical_to_R163=(PACK.parent/'provider.elf').read_bytes()==(R/'runtime/pack163/provider.elf').read_bytes(),
                  loader=str(a.loader),pack_bytes=len(RAW))
    a.evidence.write_text(json.dumps(evidence,indent=2)+'\n')
    raise SystemExit(0 if result.wasSuccessful() else 1)
