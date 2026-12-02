#!/usr/bin/env python3
"""Native CLI binary data oracle with streaming/chunk/size errors."""
import pathlib, subprocess, tempfile, os
import numpy as np
R=pathlib.Path(__file__).resolve().parents[2]
BIN=R/os.environ.get('KRU_STREAM_BIN','build/kru_numeric41_cli.elf')
rng=np.random.default_rng(41)
count=0
with tempfile.TemporaryDirectory() as temp:
    td=pathlib.Path(temp)
    def invoke(op,a,b=None):
        (td/'a').write_bytes(a.tobytes())
        cmd=[str(BIN),op,str(td/'a')]
        if b is not None:
            (td/'b').write_bytes(b.tobytes())
            cmd.append(str(td/'b'))
        return subprocess.run(cmd,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
    for n in [0,1,2,3,7,8,31,129,131071,131072,131073,131078,262144,262145,524289]:
        a=rng.uniform(-1,1,n).astype('<f8');b=rng.uniform(-1,1,n).astype('<f8')
        for op, expected in [('f64-add',a+b),('f64-mul',a*b)]:
            p=invoke(op,a,b)
            assert p.returncode==0,(op,n,p.stderr)
            assert np.array_equal(np.frombuffer(p.stdout,dtype='<f8'),expected),(op,n)
            count+=1
        for op,expect in [('f64-sum',a.sum()),('f64-dot',np.dot(a,b))]:
            p=invoke(op,a,b if op=='f64-dot' else None)
            assert p.returncode==0,(op,n,p.stderr)
            assert len(p.stdout)==8
            actual=np.frombuffer(p.stdout,dtype='<f8')[0]
            assert np.isclose(actual,expect,rtol=1e-11,atol=1e-8),(op,n,actual,expect)
            count+=1
        ai=rng.integers(-(1<<31),1<<31,size=n,dtype=np.int32)
        bi=rng.integers(-(1<<31),1<<31,size=n,dtype=np.int32)
        p=invoke('i32-add',ai,bi)
        assert p.returncode==0,p.stderr
        assert np.array_equal(np.frombuffer(p.stdout,dtype='<i4'),np.add(ai,bi,dtype=np.int32))
        count+=1
        p=invoke('i32-sum',ai)
        assert p.returncode==0,p.stderr
        actual=np.frombuffer(p.stdout,dtype='<i4')[0]
        expected=np.int32(int(ai.astype(np.int64).sum())%(1<<32)) if False else ((int(ai.astype(np.int64).sum())+(1<<31))%(1<<32)-(1<<31))
        assert int(actual)==expected,(n,actual,expected)
        count+=1
    # Truncated / extra / misaligned / unsupported operation paths fail, and no output is accepted.
    a=np.zeros(7,np.float64);b=np.zeros(8,np.float64)
    assert invoke('f64-add',a,b).returncode !=0;count+=1
    a=np.zeros(8,np.float64);b=np.zeros(7,np.float64)
    assert invoke('f64-add',a,b).returncode !=0;count+=1
    (td/'a').write_bytes(b'\0'*7)
    p=subprocess.run([str(BIN),'f64-sum',str(td/'a')],stdout=subprocess.PIPE)
    assert p.returncode!=0;count+=1
    assert invoke('not-a-command',np.zeros(1,np.float64)).returncode!=0;count+=1
    # Native executable always follows Linux no-symlink for inputs.
    (td/'target').write_bytes(np.zeros(2,np.float64).tobytes())
    (td/'link').symlink_to(td/'target')
    p=subprocess.run([str(BIN),'f64-sum',str(td/'link')],capture_output=True)
    assert p.returncode!=0;count+=1
print(f'R41_STREAMING_ORACLE_PASS cases={count}, chunk_size=1048576')
