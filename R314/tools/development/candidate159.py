"""Development-only candidate originator; never a production dependency."""
from pathlib import Path
import subprocess as S,sys
R=Path(__file__).resolve().parents[2];D=R/'build/r159';D.mkdir(parents=True,exist_ok=True)
flags=['-O3','-march=x86-64','-mtune=generic','-fno-ident','-ffreestanding','-fno-builtin','-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-unwind-tables','-fPIC','-DKRU_NATIVE_BASE140','-DKRU_RADIX144','-DKRU_NATIVE_EVAL145','-DKRU_NTT146','-DKRU_NATIVE_SUBMUL148','-DKRU_NATIVE_DIV155']
name=sys.argv[1] if len(sys.argv)>1 else 'candidate';asm=D/(name+'.S');obj=D/(name+'.o')
S.run(['gcc',*flags,*sys.argv[2:],'-S',R/'runtime/bigint53/kru_bigint53.c','-o',asm],check=True)
asm.write_text(asm.read_text()+''.join('\n.include "'+p+'"\n' for p in ['runtime/math52/native_base140.S','runtime/math52/radix144.S','runtime/math52/eval145.S','runtime/math52/ntt146.S','runtime/bigint53/submul148.S','runtime/bigint53/submul157.S','runtime/bigint53/div155.S'])+'\n.section .note.GNU-stack,"",@progbits\n')
S.run(['as','--64','-I',R,'-o',obj,asm],check=True);S.run(['strip','--strip-unneeded',obj],check=True);assert not S.check_output(['nm','-u',obj]);S.run(['ld','-shared','-z','noexecstack','-o',D/(name+'.so'),obj],check=True);print(name,obj.stat().st_size,flush=True)
