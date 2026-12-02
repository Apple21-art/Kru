#!/usr/bin/env python3
"""The native object must get materially smaller while preserving its ABI.
This is a deliverable resource budget, not an exact encoding/string check.
"""
from pathlib import Path
import hashlib,json,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
with tempfile.TemporaryDirectory() as td:
 p=Path(td)/'runtime.o';subprocess.run([ROOT/'kru','runtime','object','bigint53',p],check=True,capture_output=True)
 b=p.read_bytes();assert len(b)<=49152,('R146 combined compact+transform bigint object exceeded48KiB feature budget',len(b),49152)
 assert not subprocess.check_output(['nm','-u',p]),'unexpected runtime imports'
 data=dict(object_bytes=len(b),budget_bytes=49152,sha256=hashlib.sha256(b).hexdigest(),failures=[])
 (ROOT/'evidence/r140/size_gate.json').write_text(json.dumps(data,indent=2)+'\n');print(json.dumps(data))
