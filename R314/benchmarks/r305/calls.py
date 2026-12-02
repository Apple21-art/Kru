"""R305 versus its frozen R304 predecessor and the C reference toolchains."""
from pathlib import Path
import argparse
import importlib.util
import json
import shutil
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('r304_benchmark',ROOT/'benchmarks/r304/calls.py')
suite=importlib.util.module_from_spec(spec)
spec.loader.exec_module(suite)

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--rounds',type=int,default=25)
    parser.add_argument('--output',type=Path,required=True)
    args=parser.parse_args()
    if args.rounds<1:parser.error('positive round count required')
    work=Path(tempfile.mkdtemp(prefix='kru305-call-bench-'))
    try:
        result=suite.base.compare(work,args.rounds,'r304',suite.KERNELS,suite.oracle,suite.memory_at_input)
    except BaseException:
        print('Benchmark inputs retained in',work,file=sys.stderr)
        raise
    else:
        shutil.rmtree(work)
        args.output.write_text(json.dumps(result,indent=2)+'\n')
