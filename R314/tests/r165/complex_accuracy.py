#!/usr/bin/env python3
"""Execute the maintained exact/180-digit oracle with additional R165 inputs."""
import importlib.util,json,math,os,random,sys
from pathlib import Path
# Bind the R165 loader before importing the maintained independent oracle.
import complex_support
ROOT=complex_support.ROOT
spec=importlib.util.spec_from_file_location('accuracy164',ROOT/'tests/r164/complex_accuracy.py');oracle=importlib.util.module_from_spec(spec);spec.loader.exec_module(oracle)
original=oracle.corpus

def corpus():
 rows=original();rng=random.Random(0x165C0DE)
 def finite():return complex_support.value(rng.randrange(0x7ff0000000000000)|(rng.randrange(2)<<63))
 for _ in range(3000):rows.append((complex(finite(),finite()),complex(finite(),finite()),'r165_new_seed'))
 for _ in range(300):
  x,y=finite(),finite()
  rows.extend([(complex(x,y),complex(y,x),'r165_exact_cancellation'),(complex(x,y),complex(math.nextafter(y,math.inf),x),'r165_near_cancellation')])
 # Ties and neighboring low mantissa bits for the integer high-part split.
 for top in [0,1,(1<<25)-2,(1<<25)-1]:
  for low in [(1<<26)-1,1<<26,(1<<26)+1,(1<<27)-1]:
   x=complex_support.value((1023<<52)|(top<<27)|low)
   rows.append((complex(x,math.nextafter(x,math.inf)),complex(x,-x),'r165_split_boundary'))
 return rows
oracle.corpus=corpus
if __name__=='__main__':
 if '--output' not in sys.argv:sys.argv += ['--output',str(ROOT/'docs/evidence/r165/complex/accuracy.json')]
 oracle.main()
 if os.environ.get('KRU_COMPLEX165_MACHINE'):
  path=Path(sys.argv[sys.argv.index('--output')+1]);report=json.loads(path.read_text())
  report['oracle']['execution']='release typed-machine plus selected private Machine backend; native generated Kru via assembly pair ABI'
  path.write_text(json.dumps(report,indent=2,allow_nan=False)+'\n')
