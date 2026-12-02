"""Reproduce the stage4/stage5 comparison and verify the extracted function bytes."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
HERE=Path(__file__).resolve().parent
EXCERPT=HERE/"stage4_arrays.kru"

def main():
    old,=(ROOT/".kru-releases").glob("r313-*/kru")
    stage4=(HERE/"historical/stage4.kru").read_bytes()
    pieces=re.findall(rb"^fn (?!main\()\w+\(.*?^\}",EXCERPT.read_bytes(),re.S|re.M)
    assert len(pieces)==10 and all(stage4.count(piece)==1 for piece in pieces)
    rows=[]
    with tempfile.TemporaryDirectory() as tmp:
        out=Path(tmp)/"result"
        for src in [HERE/"historical/stage4.kru",HERE/"historical/stage5.kru",EXCERPT]:
            for release,cli in [("R313",old),("R314",ROOT/"kru")]:
                for cmd in ("cfg-native","wide-native","unified-build"):
                    p=subprocess.run([cli,cmd,src,out],capture_output=True,timeout=30)
                    made=out.exists()
                    execute=subprocess.run([out],capture_output=True,timeout=10) if made else None
                    if made:out.unlink()
                    assert p.returncode>=0 and made==(p.returncode==0)
                    if src==EXCERPT and release=="R314":
                        assert made and (execute.returncode,execute.stdout,execute.stderr)==(19,b"",b"")
                    rows.append(dict(fixture=src.name,sha256=hashlib.sha256(src.read_bytes()).hexdigest(),
                                     compiler=release,command=cmd,status=p.returncode,published=made,
                                     stderr=p.stderr.decode(),exit=execute.returncode if made else None))
    return {"verbatim_stage4_functions":len(pieces),"runs":rows}

if __name__=="__main__":print(json.dumps(main(),indent=2))
