"""Report full-process costs for call patterns, including a hot chain of affine calls."""
import argparse
from pathlib import Path
import json
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'benchmarks/r305'))
from calls import suite

KERNELS = dict(suite.KERNELS, hot_affine_calls=(
    'fn stage(x:i32)->i32{var v:i32=x;for j in 0..257{v=v*3+17;}ret v;}',
    'var x:i32=getc()&255;for i in 0..250000{x=stage(x)^i;}ret show(x);',
    'static u32 stage(u32 x){for(u32 j=0;j<257;++j)x=x*3u+17u;return x;}',
    'u32 x=getbyte()&255;for(u32 i=0;i<250000;++i)x=stage(x)^i;return show(x);'))

def oracle(name, byte):
    if name!='hot_affine_calls':
        return suite.oracle(name, byte)
    # Evaluate the inner program for 0 and 1 to recover its affine map.
    mask = 0xffffffff
    a,b = 0,1
    for _ in range(257):
        a,b = (a*3+17)&mask, (b*3+17)&mask
    x = byte&255
    for i in range(250000):
        x = ((b-a)*x+a)^i
        x &= mask
    return x

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--rounds',type=int,default=25)
    parser.add_argument('--output',type=Path,required=True)
    args=parser.parse_args()
    if args.rounds<1:parser.error('positive round count required')
    with tempfile.TemporaryDirectory(prefix='kru306-callbench-') as directory:
        result=suite.base.compare(Path(directory),args.rounds,'r305',KERNELS,oracle,suite.memory_at_input)
    args.output.write_text(json.dumps(result,indent=2)+'\n')
