"""Encode the assembled driver for the historical seed/image reconstruction proof."""
import hashlib
from pathlib import Path
import sys

def main(driver, dest):
    data=driver.read_bytes()
    dest.mkdir()
    def digest(raw):
        return hashlib.sha256(raw).hexdigest()
    pins=["native75_digest="+digest(data)]
    for i,start in enumerate(range(0,len(data),32768)):
        block=data[start:start+32768]
        encoded="".join(block[j:j+32].hex(" ")+"\n" for j in range(0,len(block),32)).encode()
        (dest/f"driver.part{i}.hex").write_bytes(encoded)
        pins.append(f"native75_part{i}_digest="+digest(encoded))
    (dest/"driver.pins").write_text("\n".join(pins)+"\n")

if __name__=="__main__":
    main(*(Path(arg) for arg in sys.argv[1:]))
