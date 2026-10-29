import sys,tempfile,unittest,hashlib,io
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from scan_asset import verify_download
class ScanRules(unittest.TestCase):
 def test_verified_bytes(self):
  b=b'verified audio bytes'
  with tempfile.TemporaryDirectory() as d:
   self.assertEqual(verify_download(io.BytesIO(b),Path(d)/'a',len(b),hashlib.sha256(b).hexdigest()),hashlib.sha256(b).hexdigest())
 def test_size_and_checksum_mismatch(self):
  for n,h in [(2,'0'*64),(20,'0'*64),(3,'0'*64)]:
   with tempfile.TemporaryDirectory() as d,self.assertRaises(ValueError):verify_download(io.BytesIO(b'abc'),Path(d)/'a',n,h)
