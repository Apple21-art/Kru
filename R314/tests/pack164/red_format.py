#!/usr/bin/env python3
"""The old format must fail the R164 anchor contract before implementation."""
from pathlib import Path
import struct
R=Path(__file__).resolve().parents[2]
b=(R/'runtime/pack163/math163.kpack').read_bytes()
assert b[:8]==b'KRUPK164' and struct.unpack_from('<I',b,8)[0]==3, 'R163 is v2: anchor format missing'
assert struct.unpack_from('<Q',b,32)[0]==struct.unpack_from('<Q',b,40)[0], 'front shared proof table remains'
