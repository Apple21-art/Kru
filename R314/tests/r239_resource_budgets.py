#!/usr/bin/env python3
"""Kru R239 resource-budget integration tests; Python is testing-only.
No host-language dependency is included in the native compiler/backend.
"""
from pathlib import Path
import hashlib, subprocess, tempfile

ROOT = Path(__file__).resolve().parents[1]
MIB = 1024 * 1024


def run(args, timeout=60):
    return subprocess.run(list(map(str, args)), cwd=ROOT, capture_output=True, timeout=timeout)


def ok(result, name):
    assert result.returncode == 0, (name, result.returncode, result.stderr.decode(errors='replace')[-2000:])


def compile_profile(t, name, functions, input_mib, output_mib, string_bytes, locals_capacity=4096):
    obj, exe = t/(name+'.o'), t/name
    ok(run(['as','--64', '--defsym',f'KRU_MAX_FUNCTIONS={functions}',
       '--defsym',f'KRU_MAX_INPUT_MIB={input_mib}',
       '--defsym',f'KRU_MAX_OUTPUT_MIB={output_mib}',
       '--defsym',f'KRU_MAX_STRING_BYTES={string_bytes}',
       '--defsym',f'KRU_MAX_LOCALS={locals_capacity}',
       '-I',ROOT,'-o',obj,ROOT/'compiler/machine/wide179.S']), f'assemble {name}')
    ok(run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none',
       '-z','noexecstack','-o',exe,obj]), f'link {name}')
    return exe


def compile_run(wide, src, out, code):
    ok(run([wide,src,out]), f'compile {src.name}')
    got=run([out]); assert got.returncode == code, (src.name,'exit',got.returncode,code,got.stderr)
    return got


def large_comment(path, length):
    suffix=b'*/\nfn main()->i32 {ret 27;}\n'
    assert length>len(suffix)+2
    path.write_bytes(b'/*'+b'X'*(length-2-len(suffix))+suffix)
    assert path.stat().st_size==length


def many_functions(path, n):
    body=[f'fn f{i}(x:i32)->i32 {{ret x+1;}}' for i in range(n)]
    body += ['fn main()->i32 {var x:i32=3;']
    body += [f'x=f{i}(x);' for i in range(n)]
    body += ['ret x%200;}']
    path.write_text('\n'.join(body))
    return (n+3)%200


def main():
    with tempfile.TemporaryDirectory(prefix='kru-r239-test-') as tmp:
        t=Path(tmp)
        base=compile_profile(t,'base',512,4,8,32768)
        wide=compile_profile(t,'wide',1024,8,16,65535)
        max_profile=compile_profile(t,'max',65535,256,512,65535,8192)
        assert base.stat().st_size == wide.stat().st_size == max_profile.stat().st_size, 'ELF grew with BSS profile'
        print('PASS: 512/1024/65535-function and 4/8/256 MiB input and 8/16/512 MiB output profiles, identical ELF size')
        src=t/'small.kru';src.write_text('fn main()->i32 {ret 19;}\n')
        for i,b in enumerate((base,wide,max_profile)):
            compile_run(b,src,t/f'small{i}.elf',19)
        print('PASS: all profiles produce functioning executable')

        # Exact-size file is accepted, +1 byte is rejected cleanly.
        exact=t/'exact.kru';large_comment(exact,4*MIB)
        compile_run(base,exact,t/'exact.elf',27)
        bigger=t/'bigger.kru';large_comment(bigger,4*MIB+1)
        fail=t/'oversize.elf'
        r=run([base,bigger,fail])
        assert r.returncode != 0 and b'configured input budget' in r.stderr and not fail.exists(), (r.returncode,r.stderr)
        large=t/'five-mib.kru';large_comment(large,5*MIB+42)
        compile_run(wide,large,t/'large.elf',27)
        # Public CLI must transitively use the pinned wide backend on a long source.
        if (ROOT/'compiler/machine/resource_budget_r239.txt').read_text().find('input_mib=8') != -1:
            public=t/'public.elf'
            ok(run([ROOT/'kru','build',large,public]),'public long source fallback')
            assert run([public]).returncode==27
        print('PASS: input EOF exactly at cap, +1-byte rejection, >4 MiB profile and native public fallback where provisioned')

        for n in (32768,32769,40000,65535):
            case=t/f'puts{n}.kru';case.write_text('fn main()->i32 {puts("'+('Z'*n)+'");ret 21;}\n')
            if n==32769:
                denied=t/'denied.elf'
                r=run([base,case,denied]);assert r.returncode!=0 and b'configured string pool budget' in r.stderr and not denied.exists(),r.stderr
            if n==32768:
                r=compile_run(base,case,t/f'puts{n}.elf',21)
                assert r.stdout==b'Z'*n
            if n>=32769:
                r=compile_run(wide,case,t/f'puts{n}.elf',21)
                assert r.stdout==b'Z'*n
        print('PASS: 32768-byte default string, 32769-byte rejection, 40000/65535-byte large strings and byte-exact output')

        capacity=t/'many.kru';want=many_functions(capacity,500)
        compile_run(base,capacity,t/'many.elf',want)
        compile_run(wide,capacity,t/'many-wide.elf',want)
        fn=t/'many1000.kru';want=many_functions(fn,1000)
        compile_run(wide,fn,t/'many1000.elf',want)
        print('PASS: 501 and 1001 function definitions including high-index calls')

        locals_src=t/'locals5000.kru'
        locals_src.write_text('fn main()->i32 {\n'+''.join(f'let a{i}:i32={i%25};\n' for i in range(5000))+'ret 13;\n}\n')
        denied=t/'locals-denied.elf'
        r=run([base,locals_src,denied,'--baseline'])
        assert r.returncode!=0 and not denied.exists(), (r.returncode,r.stderr)
        compile_run(max_profile,locals_src,t/'locals5000.elf',13)
        debug=t/'locals-debug.elf'
        ok(run([max_profile,locals_src,debug,'--debug']), 'debug 5000 locals')
        assert run([debug]).returncode==13
        print('PASS: developer-selected 8192 local slots, 5000 declarations with native debug and successful execution')

        # Rebuild parser must reject invalid budgets before touching release files.
        hashes={p:hashlib.sha256(p.read_bytes()).hexdigest() for p in (ROOT/'kru',ROOT/'kru-wide180')}
        script=ROOT/'tools/development/rebuild_r239_budgets.sh'
        for args in (['--functions','65536'],['--functions','0'],['--input-mib','3'],['--input-mib','257'],
                     ['--output-mib','7'],['--output-mib','513'],['--string-bytes','255'],
                     ['--string-bytes','65536'],['--locals','4095'],['--locals','8193'],['--functions','wrong'],['--string-bytes','999999999999']):
            r=run(['sh',script,*args]);assert r.returncode!=0,(args,r.stdout,r.stderr)
        assert hashes=={p:hashlib.sha256(p.read_bytes()).hexdigest() for p in hashes},'invalid profile mutated compiler binaries'
        print('PASS: 12 invalid profiles rejected without mutation')

if __name__=='__main__':main()
