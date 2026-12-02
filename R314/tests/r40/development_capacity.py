#!/usr/bin/env python3
"""Development-only large-source verification. Standard Kru builds do not use Python."""
from pathlib import Path
import subprocess, tempfile, statistics, time, json, hashlib
ROOT=Path(__file__).resolve().parents[2]
CAP=16*1024*1024
MAIN=b'pub fn main() -> i32 { ret 42; }\n'
FRONT=ROOT/'build/bootstrap/kru-source37.elf'

def case(n, multi=False):
    if multi:
        filler=(b'// '+b'x'*60+b'\n')
        body=(filler*((n-len(MAIN))//len(filler)))
        residue=n-len(MAIN)-len(body)
        if residue:
            body+=b' '*residue
    else:
        # One enormous line comment, finalized by newline before real program.
        body=b'//'+b'x'*(n-len(MAIN)-3)+b'\n'
    return body+MAIN

def main():
    subprocess.run([str(ROOT/'kru'),'native-bootstrap'],check=True,stdout=subprocess.DEVNULL)
    result={}
    first_elf=None
    first_hir=None
    with tempfile.TemporaryDirectory(prefix='kru-r40-capacity-') as d:
        tmp=Path(d)
        for size in (8192, 64*1024, 1024*1024, 8*1024*1024, CAP):
            for multi in (False,True):
                if size==8192 and multi: continue
                label=f'{size}-'+('many-lines' if multi else 'one-line')
                source=case(size,multi)
                assert len(source)==size
                inp=tmp/'input.kru'; inp.write_bytes(source)
                times=[]
                for _ in range(5):
                    start=time.perf_counter_ns()
                    r=subprocess.run([str(FRONT)],input=source,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
                    times.append((time.perf_counter_ns()-start)/1e6)
                    assert r.returncode==0 and r.stdout[:8]==b'KRHIR037',(label,r.returncode,r.stderr)
                    if first_hir is None:
                        first_hir=r.stdout
                    else:
                        assert r.stdout==first_hir,(label,'HIR differs from small source')
                out=tmp/'compiled.elf'
                start=time.perf_counter_ns()
                subprocess.run([str(ROOT/'kru'),'build',str(inp),str(out)],check=True)
                build_ms=(time.perf_counter_ns()-start)/1e6
                assert subprocess.run([str(out)]).returncode==42
                if first_elf is None:
                    first_elf=out.read_bytes()
                else:
                    assert out.read_bytes()==first_elf,(label,'binary differs across whitespace/comments')
                result[label]={'source_mib':size/(1024*1024),'frontend_median_ms':statistics.median(times),'end_to_end_build_ms':build_ms,'source_sha256':hashlib.sha256(source).hexdigest()}
                print(f'{label:24s}  frontend {statistics.median(times):8.3f} ms  complete build {build_ms:8.3f} ms',flush=True)
        source=case(CAP)+b'X'
        inp=tmp/'oversize.kru';inp.write_bytes(source)
        sentinel=tmp/'should-not-exist.elf'
        sentinel.write_bytes(b'KEEP_EXISTING_OUTPUT')
        for name,args in [('frontend',[str(FRONT)]),('build',[str(ROOT/'kru'),'build',str(inp),str(tmp/'should-not-exist.elf')])]:
            if name=='frontend':
                r=subprocess.run(args,input=source,stdout=subprocess.PIPE)
                assert r.returncode!=0 and r.stdout==b'',name
            else:
                r=subprocess.run(args,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
                assert r.returncode!=0 and sentinel.read_bytes()==b'KEEP_EXISTING_OUTPUT',name
        # Malformed huge data also must fail atomically (no HIR/ELF). A long
        # ASCII identifier exceeds the specified 32-byte identifier bound.
        malformed=b'pub fn '+b'a'*33+b'()->i32 { ret 1; }\n'
        bad=subprocess.run([str(FRONT)],input=malformed,stdout=subprocess.PIPE)
        assert bad.returncode!=0 and not bad.stdout
    out=ROOT/'evidence/r40/capacity.json';out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps({'result':result, 'limit_bytes':CAP, 'over_limit_rejected':True, 'equivalent_elf_and_hir_at_all_sizes':True, 'atomic_existing_output_preserved':True, 'limits_not_changed':'511 IR records, 32 functions; source runtime i32/u32/i64/u64','measurement':'5 frontend medians, one full build each, subprocess wall time'},indent=2)+'\n')
    print('R40 CAPACITY PASS: 16MiB accepted; 16MiB+1 rejected; output atomic',flush=True)
if __name__=='__main__':main()
