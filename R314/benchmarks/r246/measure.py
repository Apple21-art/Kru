#!/usr/bin/env python3
"""Reproducible measured process-invocation compile samples for R245/R246.
No performance numbers are hardcoded into the runner. Python only orchestrates.
"""
from pathlib import Path
import hashlib,json,os,platform,random,statistics,struct,subprocess,tempfile,time
ROOT=Path(__file__).resolve().parents[2]
OLD=Path('/mnt/data/Kru-R245-Native-Working-Kit/kru-wide180')
NEW=ROOT/'kru-wide180'
S=struct.Struct('<BBHIIII')
def create_chain(path,n):
    with path.open('wb') as f:
        f.write(b'KRMIR242'+struct.pack('<II',1,n+1)+struct.pack('<IIII',0,n+1,0,0))
        f.write(S.pack(1,0,0,0,0,0,1))
        buf=bytearray()
        for i in range(1,n):
            buf.extend(S.pack(2,0,0,i,i-1,0,0))
            if len(buf)>1<<20:f.write(buf);buf.clear()
        f.write(buf);f.write(S.pack(6,0,0,n-1,0,0,0))
        f.write(b'KRMTYP42'+struct.pack('<II',1,n+1))
        f.write(bytes([1])+bytes(16)+struct.pack('<I',n+5)+bytes([1])*(n+5)+b'\0')
def measure(command,out,n=50,warmups=5):
    for _ in range(warmups):
        out.unlink(missing_ok=True)
        p=subprocess.run(command,cwd=ROOT,timeout=15,capture_output=True)
        assert p.returncode==0,(p.returncode,p.stderr[-500:])
    samples=[]
    for _ in range(n):
        out.unlink(missing_ok=True)
        t=time.perf_counter_ns()
        p=subprocess.run(command,cwd=ROOT,timeout=15,capture_output=True)
        samples.append((time.perf_counter_ns()-t)/1e6)
        assert p.returncode==0,(p.returncode,p.stderr[-500:])
    return {'median_ms':statistics.median(samples),'min_ms':min(samples),'max_ms':max(samples),'samples_ms':samples,'elf_bytes':out.stat().st_size}
def main():
    assert NEW.exists()
    result={'host':platform.platform(),'cpu':platform.processor(),'version':'R246','sample_count':50,
            'compiler_sha256':hashlib.sha256(NEW.read_bytes()).hexdigest(),'series':{}}
    with tempfile.TemporaryDirectory(prefix='r246-measure-') as td:
        d=Path(td)
        tiny=d/'tiny.kru';tiny.write_text('fn main()->i32 {ret 19;}\n')
        for label,compiler in [('R245_tiny',OLD),('R246_tiny',NEW)]:
            if not compiler.exists():continue
            out=d/(label+'.elf')
            result['series'][label]=measure([str(compiler),str(tiny),str(out)],out)
            assert subprocess.run([out],timeout=5).returncode==19
        source=d/'chain100k.krir32';create_chain(source,100_000)
        out=d/'chain100k.elf'
        result['series']['R246_wide_chain_100k']=measure([str(NEW),str(source),str(out)],out)
        assert subprocess.run([out],timeout=10).returncode==100_000&255
        result['wide_packet_bytes']=source.stat().st_size
        # Independent, single-run peak RSS measured via the OS; not averaged.
        if Path('/usr/bin/time').exists():
            p=subprocess.run(['/usr/bin/time','-f','MAXRSS_KIB=%M',str(NEW),str(source),str(d/'rss.elf')],capture_output=True,text=True,timeout=20)
            if p.returncode==0:result['wide_peak_rss_measurement']=p.stderr.strip()
    dest=Path(__file__).with_name('results.json')
    dest.write_text(json.dumps(result,indent=2)+'\n')
    for k,v in result['series'].items():
        print(f'{k}: median {v["median_ms"]:.3f} ms, executable {v["elf_bytes"]:,} bytes')
    print('saved',dest)
if __name__=='__main__':main()
