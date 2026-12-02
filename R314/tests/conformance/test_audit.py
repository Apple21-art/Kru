#!/usr/bin/env python3
"""Development-only negative tests for the independent x86 decoder/ELF checker."""
from pathlib import Path
import importlib.util
import subprocess
import tempfile
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('kru_audit',ROOT/'tools/development/audit_x86.py')
audit=importlib.util.module_from_spec(spec);spec.loader.exec_module(audit)
with tempfile.TemporaryDirectory(prefix='kru-decoder-negative-') as dirname:
    p=Path(dirname)
    src=ROOT/'tests/conformance/fixtures/l0_modular.kru'
    elf=p/'valid'
    subprocess.run([str(ROOT/'kru'),'build',str(src),str(elf)],check=True,stdout=subprocess.PIPE)
    assert audit.audit(elf)['result']=='PASS'
    data=bytearray(elf.read_bytes())
    for tag, mutate in [
        ('not-ELF',lambda b:b.__setitem__(slice(0,4),b'FAKE')),
        ('bad-entry',lambda b:b.__setitem__(slice(24,32),bytes(8))),
        ('truncated-instruction',lambda b:b.__delitem__(slice(-1,None))),
    ]:
        bad=p/tag
        b=bytearray(data);mutate(b);bad.write_bytes(b)
        try:audit.audit(bad)
        except (RuntimeError,ValueError):pass
        else:raise AssertionError(f'auditor accepted {tag}')
print('Decoder auditor PASS: valid ELF accepted, three corrupted images rejected')
