"""Combine independently checked combinatorics/GCD library calls with integer leaves."""
from pathlib import Path
import argparse
import hashlib
import json
import math
import os
import random
import subprocess
import tempfile

def compare(kit, folder):
    rng=random.Random(310455);stats=[];old_rejections=0;executions=0
    baseline,=(kit/'.kru-releases').glob('r309-*/kru')
    for width in (32,64):
        mask=(1<<width)-1;t=f'u{width}'
        for sample in range(12):
            constants=[rng.randint(1,255) for _ in range(12)]
            mix='fn mix(x:'+t+')->'+t+'{var y:=x;\n'
            for i,c in enumerate(constants):
                op=('^','|','&')[i%3];mix+=f'y=(y{op}{c}{t})+x;\n'
            code='use std::math::disc160::comb as comb;\nuse std::math::disc160::int as ints;\n'+mix+'ret y;}\npub fn main()->i32{\n'
            for n in range(12):
                if n%3==0:
                    a=rng.randint(0,65);b=rng.randint(0,a)
                    value=math.comb(a,b);expr=f'comb::binomial({a}u64,{b}u64)'
                elif n%3==1:
                    a=rng.randint(0,30);b=rng.randint(0,min(a,12))
                    value=math.perm(a,b);expr=f'comb::permute({a}u64,{b}u64)'
                else:
                    a=rng.getrandbits(64);b=rng.getrandbits(64) if sample%2 else 0
                    value=math.gcd(a,b);expr=f'ints::gcd({a}u64,{b}u64)'
                x=value & mask;y=x
                for i,c in enumerate(constants):
                    intermediate=(y^c,y|c,y&c)[i%3];y=(intermediate+x)&mask
                arg=expr if width==64 else f'cast<u32>({expr}&4294967295u64)'
                code+=f'assert_equal(mix({arg}),{y}{t});\n'
            source=folder/'input.kru';source.write_text(code+'ret 19;}\n')
            outputs=[]
            for index,(compiler,mode) in enumerate(((baseline,'build'),(kit/'kru','build'),(kit/'kru','unified-build'))):
                exe=folder/'program'
                env=dict(os.environ)
                if index==2:env['KRU_FUSED']='0'
                p=subprocess.run([compiler,mode,source,exe],capture_output=True,env=env,timeout=25)
                if index==0 and p.returncode:
                    assert p.returncode==1 and not exe.exists() and b'source error' in p.stderr,p
                    old_rejections+=1;outputs.append((None,None));continue
                assert p.returncode==0,(sample,width,p.stderr,source.read_text())
                r=subprocess.run([exe],capture_output=True,timeout=25)
                assert (r.returncode,r.stdout,r.stderr)==(19,b'',b''),(sample,width,r)
                executions+=1
                info=exe.read_bytes();outputs.append((len(info),hashlib.sha256(info).hexdigest()));exe.unlink()
            assert outputs[1]==outputs[2],(sample,width)
            stats.append({'width':width,'sample':sample,'checks_per_execution':12,'r309_bytes':outputs[0][0],
                          'r310_bytes':outputs[1][0],'r310_sha256':outputs[1][1]})
    return {'seed':310455,'programs':len(stats),'host_executions':executions,'r309_rejections':old_rejections,'distinct_full_width_checks':12*len(stats),
            'r310_fused_unfused_matches':len(stats),'sizes':stats}
if __name__=='__main__':
    root=Path(__file__).resolve().parents[2]
    with tempfile.TemporaryDirectory(prefix='kru-library-mix-') as d:
        print(json.dumps(compare(root,Path(d)),indent=2))
