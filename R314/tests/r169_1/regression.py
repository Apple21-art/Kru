#!/usr/bin/env python3
"""Deterministic native compiler regression gate for R169.1 targeted fixes."""
from __future__ import annotations
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
KRU = ROOT/'kru'
ENV = dict(os.environ, PATH='/nonexistent')
ENV.pop('KRU_DEV_STDLIB', None)
passed = []


def run(*args: str | Path, timeout=15) -> subprocess.CompletedProcess:
    return subprocess.run([str(KRU), *(str(x) for x in args)], env=ENV,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=timeout)


def expect(label: str, condition: bool, message: str='') -> None:
    if not condition:
        raise AssertionError(f'{label}: {message}')
    passed.append(label)


def main() -> None:
    with tempfile.TemporaryDirectory(prefix='kru-r1691-') as td:
        directory = Path(td)
        source = directory/'test.kru'
        out = directory/'program'

        def check(label: str, body: str | bytes, *, code: int=0, text: bytes=b'', mode='check'):
            source.write_bytes(body if isinstance(body, bytes) else body.encode('utf-8'))
            result=run(mode, source, *([out] if mode!='check' else []))
            expect(label, result.returncode==code and text in result.stderr,
                   f'code={result.returncode}, stderr={result.stderr!r}')
            return result

        check('plain-valid','fn main()->i32 { ret 0 }\n')
        check('utf8-bom', b'\xef\xbb\xbffn main()->i32 { ret 0 }\n')
        check('nested-block-comments',
              '/* { */ fn main()->i32 { /* one /* two */ three */ ret 0; }\n')
        check('trailing-block-comment',
              'fn main()->i32 { let x := 0 /* one /* two */ three */; ret x /* last */; }\n')
        check('unterminated-block-comment',
              'fn main()->i32 { /* oops ret 0 }',code=1,text=b'source error')
        check('typed-let-equals','fn main()->i32 { let x: i32 = 9; ret x }',mode='fast-build')
        expect('typed-let-equals-value',out.exists() and subprocess.run([out],env=ENV).returncode==9)
        check('typed-let-legacy','fn main()->i32 { let x: i32 := 9; ret x }')
        check('typed-var-equals','fn main()->i32 { var x: i32 = 9; x = 0; ret x }')
        check('duplicate-function',
              'fn helper()->i32 { ret 0 }\nfn helper()->i32 { ret 0 }\nfn main()->i32 { ret 0 }',
              code=1,text=b'at 2:4 (duplicate function')
        check('missing-main','fn helper()->i32 { ret 0 }',
              code=1,text=b'at 1:4 (missing main')
        check('unknown-return-type','fn main()->bool { ret 0 }',
              code=1,text=b'unknown or unsupported type')
        check('unknown-local-type','fn main()->i32 { let x: u8 = 5; ret 0 }',
              code=1,text=b'unknown or unsupported type')
        check('missing-return','fn main()->i32 { let x := 5 }',
              code=1,text=b'not all control-flow paths return')
        check('immutable-assignment','fn main()->i32 { let x := 1; x = 2; ret x }',
              code=1,text=b'cannot assign to immutable let')
        check('mutable-assignment','fn main()->i32 { var x := 1; x = 2; ret x }')
        for length in [33,60,127]:
            name='x'*(length)
            check(f'identifier-{length}',f'fn main()->i32 {{ let {name} := 0; ret {name} }}')
        check('identifier-limit',
              'fn main()->i32 { let '+ 'x'*128 +' := 0; ret 0 }',
              code=1,text=b'identifier exceeds 127 characters')
        # Compiler error 1 and successful execution returning 1 have the same
        # process exit status, but only the program case prints a run-status line.
        source.write_text('fn main()->i32 { ret 1 }')
        res=run('fast-run', source)
        expect('program-status-one',res.returncode==1 and
               b'executed program exited with status 1' in res.stderr)
        source.write_text('fn main()->i32 { invalid }')
        res=run('fast-run', source)
        expect('compile-status-one',res.returncode==1 and
               b'executed program exited' not in res.stderr and b'source error' in res.stderr)
        source.write_text('use std::does::not::exist;\nfn main()->i32 { ret 0 }\n')
        res=run('check', source)
        expect('missing-import',res.returncode!=0 and b'module not found' in res.stderr)
        source.write_bytes(b'\xef\xbb\xbfuse std::does::not::exist;\nfn main()->i32 { ret 0 }\n')
        res=run('check', source)
        expect('bom-plus-import',res.returncode!=0 and b'module not found' in res.stderr)
        source.write_text('use std::math::real160::bits as bits;\n'
                          'fn main()->i32 { if bits::abs(13838435755002691584u64) == '
                          '4615063718147915776u64 { ret 0 } ret 1 }')
        res=run('fast-build',source,out)
        expect('valid-import-compiles',res.returncode==0,repr(res.stderr))
        expect('valid-import-runs',subprocess.run([out],env=ENV).returncode==0)
        source.write_text('fn main()->i32 { ret 0 }\n')
        res=run('fast-build',source,out)
        expect('fast-build-compiles',res.returncode==0,repr(res.stderr))
        fast_bytes=out.read_bytes()
        res=run('build',source,out)
        expect('linked-build-compiles',res.returncode==0,repr(res.stderr))
        expect('build-output-identical',fast_bytes==out.read_bytes())
        res=run('check',directory/'notfound.kru')
        expect('missing-file-message',res.returncode==3 and b'cannot open input' in res.stderr)
        res=run('build',source,directory/'missing-parent'/'app')
        expect('missing-output-directory',res.returncode==3 and b'cannot create output' in res.stderr)
        res=run('build',source,directory)
        expect('invalid-output-directory',res.returncode==3 and b'output is invalid' in res.stderr)
        source.write_bytes(b'fn main()->i32 { ret 0 }\n')
        with source.open('ab') as fd:
            fd.truncate(16*1024*1024+1)
        res=run('check',source)
        expect('oversized-source-message',res.returncode==3 and b'16 MiB' in res.stderr)
        print(f'PASS: {len(passed)} targeted R169.1 tests; production CLI with PATH=/nonexistent')


if __name__=='__main__':
    try:
        main()
    except Exception as exc:
        print('FAIL:',exc,file=sys.stderr)
        raise
