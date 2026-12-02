#!/usr/bin/env python3
"""R240 source snapshot block arena and opt-in resource report integration.

Python is test-only. Actual compiler is GNU assembly and Linux syscalls.
"""
from pathlib import Path
import re
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[1]
MIB=1 << 20

def run(*args,timeout=60):
    return subprocess.run(list(map(str,args)),cwd=ROOT,capture_output=True,timeout=timeout)

def build(out, *, retry=False, input_mib=8):
    obj=out.with_suffix('.o')
    cmd=['as','--64','--defsym','KRU_MAX_FUNCTIONS=512',
         '--defsym',f'KRU_MAX_INPUT_MIB={input_mib}',
         '--defsym','KRU_MAX_OUTPUT_MIB=8',
         '--defsym','KRU_MAX_STRING_BYTES=32768',
         '--defsym','KRU_MAX_LOCALS=4096']
    if retry:cmd += ['--defsym','KRU_R240_TEST_RETRY=1']
    cmd+=['-I',str(ROOT),'-o',str(obj),str(ROOT/'compiler/machine/wide179.S')]
    r=run(*cmd); assert r.returncode==0,r.stderr[-3000:]
    r=run('ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',out,obj)
    assert r.returncode==0,r.stderr
    return out

def source_at_size(path,size,body):
    bb=body.encode()
    assert size>len(bb)+6
    path.write_bytes(b'/*'+b'Q'*(size-len(bb)-5)+b'*/\n'+bb)
    assert path.stat().st_size==size,(size,path.stat().st_size)

def run_case(binary, source, output, *,flags=(),exitcode=75,blocks=None):
    r=run(binary,source,output,*flags)
    assert r.returncode==0,(r.returncode,r.stderr.decode(errors='replace')[-1500:])
    r2=run(output)
    assert r2.returncode==exitcode, (r2.returncode, exitcode)
    if blocks is not None:
        m=re.search(rb'source-blocks=(\d+)',r.stderr)
        assert m and int(m.group(1))==blocks,(m,r.stderr)
    return r

def main():
  with tempfile.TemporaryDirectory(prefix='kru240-') as temp:
    t=Path(temp)
    normal=build(t/'normal')
    retry=build(t/'retry',retry=True)
    body=('fn f(x:i32)->i32 {var y:i32=x; y=y+1; y=y*5; ret y;}\n'
          'fn g(x:i32)->i32 {ret x+3;}\n'
          'fn main()->i32 {ret f(g(11));}\n')
    # f(g(11)) == 75. The compiler reads a complete, exact-length file.
    for size, count in ((len(body),1),(MIB-7,1),(MIB,1),
                        (MIB+1,2),(2*MIB,2),(2*MIB+37,3),
                        (4*MIB+1,5)):
      src=t/f'source-{size}.kru'
      if size==len(body):src.write_text(body)
      else:source_at_size(src,size,body)
      for label,comp in (('normal',normal),('forced-fallback',retry)):
        result=run_case(comp,src,t/f'{label}-{size}.elf',
                        flags=['--resource-report'],blocks=count)
        assert b'function #1 f: 8 records' in result.stderr,result.stderr
        assert b'function #0 main: 4 records' in result.stderr,result.stderr
        assert result.stderr.count(b'kru resources:')==1,result.stderr
    print('PASS: 7 input lengths across 1/2/4 MiB boundaries, exact per-block accounting')
    print('PASS: 14 normal/forced-fallback compilations and correct executable behavior')
    # The maximum size is still a deliberate input budget, with no file publication.
    small=build(t/'small', input_mib=4)
    src=t/'source-4194305.kru'
    out=t/'denied.elf';r=run(small,src,out,'--resource-report')
    assert r.returncode!=0 and b'configured input budget' in r.stderr and not out.exists(),r.stderr
    print('PASS: budget exceeded cleanly without creating an output file')
    # Opt-in report is absent otherwise; raw packet report never dereferences names.
    src=t/f'source-{len(body)}.kru';out=t/'quiet.elf'
    result=run_case(normal,src,out)
    assert not result.stderr,result.stderr
    packet=t/'packet.krmach';r=run(normal,src,packet,'--emit-ir')
    assert r.returncode==0,(r.returncode,r.stderr)
    ir_out=t/'replayed.elf';r=run(normal,packet,ir_out,'--resource-report')
    assert r.returncode==0 and b'raw IR' in r.stderr and run(ir_out).returncode==75,r.stderr
    print('PASS: report opt-in, raw Machine IR resource summary and replay')
    locals_src=t/'big-local.kru'
    locals_src.write_text('fn oversubscribed()->i32 {\n'+''.join(f'let x{i}:i32={i%19};\n' for i in range(4150))+'ret 1;}\nfn main()->i32 {ret oversubscribed();}\n')
    forbidden=t/'locals-not-created.elf'
    r=run(normal,locals_src,forbidden)
    assert r.returncode!=0 and b'function oversubscribed' in r.stderr and b'local-variable budget' in r.stderr and not forbidden.exists(),r.stderr
    print('PASS: exhaustion names the offending function and publishes no ELF')

if __name__=='__main__': main()
