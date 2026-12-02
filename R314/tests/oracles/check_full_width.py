#!/usr/bin/env python3
"""Prove full-width native oracles detect values with colliding exit-code bytes."""
import importlib.util
from pathlib import Path
import subprocess
import tempfile
root=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('oracle',root/'tests/r47/full_width_oracle.py')
oracle=importlib.util.module_from_spec(spec);spec.loader.exec_module(oracle)
with tempfile.TemporaryDirectory(prefix='kru-full-width-check-') as name:
    work=Path(name)
    source='pub fn main()->i32{ret 65537}'
    # 65537 and 1 share the exit-code byte. A full-width oracle must reject.
    try:
        oracle.checked_run(source,'return 65537u;',1,work,'wrong-high-bits')
    except AssertionError as error:
        assert '101' in str(error), error
    else:
        raise AssertionError('native oracle accepted mismatching high bits')
    c=work/'reference.c';exe=work/'reference'
    c.write_text(oracle.standalone('return 65537u;',1))
    subprocess.run(['gcc','-O2','-nostdlib','-static','-no-pie','-o',str(exe),str(c)],check=True)
    assert subprocess.run([str(exe)],timeout=10).returncode==100
    assert oracle.checked_run(source,'return 65537u;',65537,work,'correct')==65537
print('Full-width oracle self-check PASS: native and C reject high-bit mismatch, correct value passes')
