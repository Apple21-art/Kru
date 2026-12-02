#!/usr/bin/env python3
"""Released CLI composition, export/replay, capacity and atomic failure checks."""
from pathlib import Path
import json, os, struct, subprocess as S, tempfile, unittest
from test_capacity import R, basic, math_source

class CLI(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='kru-r161-cli-')
        self.d = Path(self.tmp.name)
        self.src = self.d / 'math.kru'
        self.src.write_text(math_source())
    def tearDown(self): self.tmp.cleanup()
    def call(self, *args, env=None, good=True):
        p = S.run([R/'kru', *map(str,args)], capture_output=True, timeout=120,
                  env=dict(os.environ, **(env or {})))
        if good: self.assertEqual(p.returncode, 0, p.stderr.decode())
        else: self.assertNotEqual(p.returncode, 0)
        return p
    def execute(self, path):
        p = S.run([path], capture_output=True, timeout=30)
        self.assertEqual(p.returncode, 0, p.stderr)
    def test_all_67_public_apis_across_cli_paths(self):
        rows=[]; direct=[]
        for cmd, env in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),
                         ('build',{}),('build',{'KRU_STAGE_FLOW':'files'})]:
            out=self.d/f'program{len(rows)}'
            self.call(cmd,self.src,out,env=env);self.execute(out)
            if cmd=='fast-build':direct.append(out.read_bytes())
            rows.append(dict(command=cmd,environment=env,bytes=out.stat().st_size,exit=0))
        self.assertEqual(direct[0],direct[1])
        target=R/'evidence/r161';target.mkdir(parents=True,exist_ok=True)
        (target/'cli-paths.json').write_text(json.dumps(rows,indent=2)+'\n')
    def test_exports_and_replay(self):
        hir=self.d/'a.hir';ssa=self.d/'a.ssa';fn=self.d/'a.fn';mach=self.d/'a.mach'
        self.call('typed-hir',self.src,hir);self.call('typed-ssa',self.src,ssa)
        self.call('typed-fnir',self.src,fn);self.call('typed-machine',self.src,mach)
        self.assertEqual(hir.read_bytes()[:8],b'KRHIR161')
        self.assertEqual(ssa.read_bytes()[:8],b'KRFN0161')
        self.assertEqual(fn.read_bytes(),ssa.read_bytes())
        self.assertEqual(mach.read_bytes()[:8],b'KRMAC161')
        self.call('ssa-machine',ssa,self.d/'replay.mach')
        self.assertEqual((self.d/'replay.mach').read_bytes(),mach.read_bytes())
        for cmd,src in [('machine-build',mach),('fnir-build',fn)]:
            exe=self.d/cmd;self.call(cmd,src,exe);self.execute(exe)
    def test_large_object_and_shell_link(self):
        obj=self.d/'math.o';exe=self.d/'native';self.call('object',self.src,obj)
        self.assertGreater(obj.stat().st_size,16384)
        self.call('link',exe,obj);self.execute(exe)
        # Explicitly exercise the shell compatibility guard as well.
        exe=self.d/'shell'
        p=S.run(['bash',R/'tools/cli/kru-legacy.sh','link',exe,obj],capture_output=True,timeout=120)
        self.assertEqual(p.returncode,0,p.stderr.decode());self.execute(exe)
    def test_callee_255_and_function_limit(self):
        self.src.write_text(basic(255,1));exe=self.d/'last'
        self.call('fast-build',self.src,exe);self.execute(exe)
        self.src.write_text(basic(256,1));exe.write_bytes(b'previous output')
        p=self.call('fast-build',self.src,exe,good=False)
        self.assertIn(b'maximum 256 functions',p.stderr)
        self.assertEqual(exe.read_bytes(),b'previous output')
    def test_local_limit_and_receipt_failure_preserve_output(self):
        # Many branch records with few vregs isolate the local instruction cap.
        self.src.write_text('pub fn main()->i32{\n'+('loop { break }\n'*170)+'ret 0\n}\n')
        out=self.d/'a';out.write_bytes(b'keep')
        p=self.call('fast-build',self.src,out,good=False)
        self.assertIn(b'511 IR instructions per function',p.stderr)
        self.assertEqual(out.read_bytes(),b'keep')
        self.src.write_text(math_source());receipt=self.d/'receipt'
        self.call('typed-ssa',self.src,receipt)
        data=bytearray(receipt.read_bytes());f=struct.unpack_from('<I',data,12)[0]
        data[32+32*f-1]^=1;receipt.write_bytes(data)
        self.call('fnir-build',receipt,out,good=False);self.assertEqual(out.read_bytes(),b'keep')
    def test_exact_source_wire_boundary(self):
        # Control-flow records exercise the wire bound without exhausting
        # the separate local lowered-vreg namespace.
        loops=[123]*131;loops[-1]=96
        def source():
            lines=[f'pub fn main()->i32{{assert_equal(f1(0u64),{len(loops)}u64);ret 0}}']
            for i,k in enumerate(loops,1):
                lines += [f'fn f{i}(x:u64)->u64{{var y:=x','y=y+1u64',
                          *['loop { break }']*k,
                          f'ret f{i+1}(y)' if i<len(loops) else 'ret y','}']
            return '\n'.join(lines)+'\n'
        self.src.write_text(source());hir=self.d/'max.hir'
        self.call('typed-hir',self.src,hir)
        self.assertEqual(struct.unpack_from('<II',hir.read_bytes(),8),(132,65535))
        exe=self.d/'max';self.call('fast-build',self.src,exe);self.execute(exe)
        old=exe.read_bytes();loops[-1]+=1;self.src.write_text(source())
        p=self.call('fast-build',self.src,exe,good=False)
        self.assertIn(b'65535',p.stderr);self.assertEqual(exe.read_bytes(),old)
    def test_resolver_module_boundary(self):
        lib=self.d/'libs';lib.mkdir()
        for i in range(256):(lib/f'm{i}.kru').write_text(f'fn value()->i32{{ret {i}}}\n')
        def source(n):return ''.join(f'use m{i};\n' for i in range(n))+'pub fn main()->i32{assert_equal(m254::value(),254);ret 0}\n'
        self.src.write_text(source(255));exe=self.d/'modules'
        self.call('fast-build',self.src,exe);self.execute(exe)
        old=exe.read_bytes();self.src.write_text(source(256))
        p=self.call('fast-build',self.src,exe,good=False)
        self.assertIn(b'256 resolved source modules',p.stderr)
        self.assertEqual(exe.read_bytes(),old)
    def test_math_with_host_toolchain_blocked(self):
        blocked=self.d/'blocked';blocked.mkdir()
        for name in ['as','ld','cc','gcc','clang','python','python3','make','strip']:
            p=blocked/name;p.write_text('#!/bin/sh\nexit 97\n');p.chmod(0o755)
        exe=self.d/'nohost'
        self.call('build',self.src,exe,env={'PATH':str(blocked)+':'+os.environ['PATH']})
        self.execute(exe)

if __name__=='__main__':unittest.main(verbosity=2)
