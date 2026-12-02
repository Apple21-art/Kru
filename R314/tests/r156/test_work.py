from pathlib import Path
import tempfile,unittest
from tests.r156.model import load,call,R
class Work(unittest.TestCase):
 def test_short_leaf_writes_all_digits_without_dividing_them(self):
  with tempfile.TemporaryDirectory() as td:
   l=load(R,Path(td));n=32;b=(1<<(64*n))-5
   self.assertLessEqual(call(l,2,1,b,n)[1],1,'zero quotient still pays32 digit divisions')
   self.assertLessEqual(call(l,2,b+1,b,n)[1],1)
 def test_zero_quotient_avoids_multiplication(self):
  with tempfile.TemporaryDirectory() as td:
   l=load(R,Path(td));n=32;b=(1<<(128*n))-5;a=(1<<(64*n))+1
   counts=call(l,3,a,b,n);self.assertEqual(counts[0],0,'multiplying a known zero quotient block');self.assertEqual(counts[2],0,'zero quotient still enters recursive division')
if __name__=='__main__':unittest.main()
