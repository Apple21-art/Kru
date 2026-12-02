#!/usr/bin/env python3
"""R178 CLI, byte identity, atomic rejection, canonical serialization."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r178'))
sys.path.insert(0,str(ROOT/'tools/development'))
from wide_registers import lots_of_dead_values, call16, pressure, make, R
from wide_machine178 import WideProgram, WideError, H, W
from verify_machine176 import Program
CLI=ROOT/'tools/development/wide_machine178.py'
KRU=ROOT/'kru'


def run(*argv):
    return subprocess.run([str(x) for x in argv],capture_output=True,
                          env={**os.environ,'PATH':'/nonexistent'},timeout=30)


def main():
    results={'converted_byte_identity':False,'direct_cli_build':False,
             'atomic_failure_preserves_output':False,'malformed_rejections':0,
             'max_vreg_limit':4096,'timing':{}}
    with tempfile.TemporaryDirectory(prefix='r178-cli-') as name:
        folder=Path(name)
        packet=folder/'wide.bin'
        compact=folder/'converted.bin'
        stats=folder/'stats.json'
        elf=folder/'kru.elf'
        packet.write_bytes(lots_of_dead_values(480)[0])
        p=run(sys.executable,CLI,packet,compact,'--report',stats)
        assert p.returncode==0,p.stderr
        first=compact.read_bytes()
        assert Program(first).evaluate()==lots_of_dead_values(480)[1]
        info=json.loads(stats.read_text())
        assert info['functions'][0]['distinct_used_registers']==480
        p=run(sys.executable,CLI,packet,compact)
        assert p.returncode==0,p.stderr
        assert compact.read_bytes()==first
        results['converted_byte_identity']=True
        p=run(sys.executable,CLI,packet,elf,'--build')
        assert p.returncode==0,p.stderr
        assert elf.read_bytes()[:4]==b'\x7fELF'
        p=run(elf)
        assert p.returncode==lots_of_dead_values(480)[1]
        results['direct_cli_build']=True
        compact.write_bytes(b'PREEXISTING')
        packet.write_bytes(b'not a Machine stream')
        p=run(sys.executable,CLI,packet,compact)
        assert p.returncode==2 and compact.read_bytes()==b'PREEXISTING'
        assert b'wide-machine178:' in p.stderr
        results['atomic_failure_preserves_output']=True
        # Canonical padding byte, mismatched ABI, unsupported aggregate shape.
        packet_bytes=bytearray(lots_of_dead_values(300)[0]); packet_bytes[24+11]=1
        rejects=[bytes(packet_bytes)]
        packet_bytes=bytearray(lots_of_dead_values(300)[0]); packet_bytes[24]=41
        rejects.append(bytes(packet_bytes))
        packet_bytes=bytearray(lots_of_dead_values(300)[0]); packet_bytes[24+1:24+3]=b'\xff\xff'
        rejects.append(bytes(packet_bytes))
        packet_bytes=bytearray(call16()[0]);packet_bytes[24+W.size*32+7]=15
        rejects.append(bytes(packet_bytes))
        packet_bytes=bytearray(lots_of_dead_values(300)[0]);packet_bytes[-3]=8
        rejects.append(bytes(packet_bytes))
        for idx,raw in enumerate(rejects):
            try: WideProgram(raw).convert()
            except WideError: results['malformed_rejections']+=1
            else: raise AssertionError(f'malformed wide wire was accepted: {idx}')
        packet.write_bytes(lots_of_dead_values(480)[0])
        n=25
        # Same-process conversion timings exclude Python startup and native
        # Machine emission; do not misrepresent these as Kru build times.
        samples=[]
        for _ in range(n):
            start=time.perf_counter_ns()
            wide=WideProgram(packet.read_bytes())
            blob,_=wide.convert()
            samples.append((time.perf_counter_ns()-start)/1e6)
        samples.sort()
        results['timing']={'metric':'Python wide translation only, warm process',
                           'runs':n,'median_ms':round(samples[n//2],3),
                           'min_ms':round(samples[0],3),'max_ms':round(samples[-1],3),
                           'wide_bytes':packet.stat().st_size,'narrow_bytes':len(blob)}
        results['compact_sha256']=hashlib.sha256(blob).hexdigest()
    assert results['malformed_rejections']==5
    print(json.dumps(results,indent=2,sort_keys=True))

if __name__=='__main__':main()
