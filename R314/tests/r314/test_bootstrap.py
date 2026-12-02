"""Run the released seed verifier with fresh caches, damaged inputs and a coherently repinned wrong image."""
from pathlib import Path
import hashlib
import json
import shutil
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]

def verify(path,good,alias="native-bootstrap"):
    r=subprocess.run([path/"kru",alias],cwd=path,capture_output=True,timeout=30)
    if good:
        assert r.returncode==0 and b"R2 fixed point" in r.stdout and not r.stderr,r
    else:
        assert r.returncode==78 and not r.stdout and r.stderr,r

def main():
    selected=(ROOT/".kru-current").resolve();verify(selected,True)
    with tempfile.TemporaryDirectory() as tmp:
        p=Path(tmp)/"portable copy";p.mkdir()
        for name in ("compiler","runtime"):
            (p/name).symlink_to(ROOT/name)
        shutil.copy2(selected/"kru",p/"kru")
        shutil.copytree(selected/"bootstrap-input",p/"bootstrap-input")
        # Some release images used by the native seed must be present.
        for entry in ROOT.iterdir():
            if not entry.name.startswith(".") and entry.name not in ("build","compiler","runtime","kru","bootstrap-input"):
                (p/entry.name).symlink_to(entry.resolve())
        verify(p,True)
        files=sorted((p/"build/bootstrap").glob("*.elf"))
        assert files and all(f.is_file() and not f.is_symlink() for f in files)
        expected={f.name:f.read_bytes() for f in files}
        files[0].unlink();verify(p,True,"bootstrap")
        assert expected=={f.name:f.read_bytes() for f in (p/"build/bootstrap").glob("*.elf")}
        part=p/"bootstrap-input/driver.part0.hex";original=part.read_bytes()
        meta=p/"bootstrap-input/driver.pins";pins=meta.read_bytes()
        part.write_bytes(original.replace(b"7f",b"7e",1));verify(p,False)
        # Supply matching hashes for the wrong reconstructed bytes. The last
        # comparison to /proc/self/exe must still distinguish the real driver.
        fake=bytearray((p/"kru").read_bytes());fake[0]^=1
        h=lambda x:hashlib.sha256(x).hexdigest().encode()
        meta.write_bytes(pins.replace(h(original),h(part.read_bytes())).replace(h((p/"kru").read_bytes()),h(fake)))
        verify(p,False)
        part.write_bytes(original);meta.write_bytes(pins)
        part.unlink();verify(p,False);part.write_bytes(original)
        verify(p,True)
        print(json.dumps({"native_seed_verification":"passed","cache_images_regenerated":len(files),"cache_repair":"byte-identical",
                          "tamper_tests":3,"scope":"historical seeds and installed driver byte reconstruction"},indent=2))

if __name__=="__main__":main()
