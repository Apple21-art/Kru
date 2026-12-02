.section .rodata
.ascii "KRMAC178"
.long 1,14
.word 0,14
.long 0
.macro rec op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
rec 1,1000,0,0,100
rec 1,1001,0,0,7
rec 31,1300,1000,1001,0
rec 36,1301,1000,1001,0
rec 2,1302,1300,1301,0
rec 25,2000,0,0,0x3ff00000
rec 25,2001,0,0,0x40000000
rec 44,2400,2000,2001,0
rec 1,2500,0,0,48
rec 34,2600,2400,2500,0
rec 1,3000,0,0,0x80000001
rec 1,3001,0,0,1
rec 48,3100,3000,3001,0
rec 6,3100,0,0,0
.ascii "KRMTYP78"
.long 1,14
.byte 4
.zero 16
.word 3101
.set i,0
.rept 3101
 .if i==2000 || i==2001 || i==2400
  .byte 3
 .else
  .byte 4
 .endif
 .set i,i+1
.endr
.byte 0
