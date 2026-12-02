#!/usr/bin/env python3
"""Optional developer commands, excluded from the production Daily package.

Historical shell regression observers are retained as explicit developer-only
comparisons. They never resolve/compile/build production programs on behalf of
the native compiler; new production gates deny all system-shell executions.
"""
from pathlib import Path
import re,subprocess as S,sys
R=Path(__file__).resolve().parents[2]
if len(sys.argv)<2:raise SystemExit(2)
command,*args=sys.argv[1:]
commands={
 'test':['bash',str(R/'tests/run.sh')],
 'examples':['bash',str(R/'examples/showcase/run.sh')],
 'bench':[sys.executable,str(R/'benchmarks/run.py')],
 'conformance':[sys.executable,str(R/'tests/conformance/run.py')],
 'audit':[sys.executable,str(R/'tools/development/audit_x86.py')],
 'unified-test':['bash',str(R/'tests/unified37/run.sh')],
 'capacity-test':[sys.executable,str(R/'tests/r40/development_capacity.py')],
 'verify':[sys.executable,str(R/'tools/development/verify_tree.py')],
}
if command=='unified-test':
 if len(args)>1:raise SystemExit(2)
 args=args or ['12']
elif command=='capacity-test' and args:
 raise SystemExit(2)
elif re.fullmatch(r'(?:numeric[0-9]*|math[0-9]+|bigint53)-test',command):
 family=command.removesuffix('-test')
 script=R/'tests'/('numeric42' if family=='numeric' else family)/'run.sh'
 if args or not script.is_file():raise SystemExit(2)
 commands[command]=['bash',str(script)]
if command not in commands:raise SystemExit(2)
raise SystemExit(S.run(commands[command]+args,cwd=R).returncode)
