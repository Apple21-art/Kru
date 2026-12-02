#!/usr/bin/env python3
"""Seeded bounded wire mutation; parser must reject or emit valid verified IR."""
import json
import os
import random
from pathlib import Path
import sys

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r178'))
sys.path.insert(0,str(ROOT/'tools/development'))
from wide_registers import lots_of_dead_values, call16, pressure, diamond, double_call
from wide_machine178 import WideProgram, WideError
from verify_machine176 import Program


def main():
    rng=random.Random(0x178CAFE)
    templates=[lots_of_dead_values(480)[0],pressure(220)[0],call16()[0],
               diamond(3,11,12)[0],double_call()[0]]
    accepted=0
    rejected=0
    for i in range(800):
        b=bytearray(templates[i%len(templates)])
        for _ in range(rng.randrange(1,4)):
            off=rng.randrange(len(b))
            b[off]^=rng.randrange(1,256)
        try:
            compact,_=WideProgram(bytes(b)).convert()
            Program(compact)
            accepted+=1
        except WideError:
            rejected+=1
    assert accepted+rejected==800
    print(json.dumps({'mutations':800,'accepted_and_verified':accepted,
                      'rejected':rejected,'seed':'0x178CAFE'},indent=2))

if __name__=='__main__':main()
