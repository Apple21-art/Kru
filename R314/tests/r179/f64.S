/* SSE2 binary64 bit carriers. 1+2=3 and sqrt(4)=2; return two matches. */
.section .rodata
.ascii "KRMAC178"
.long 1,10
.word 0,10
.long 0
.macro rec op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
rec 25,1000,0,0,0x3ff00000
rec 25,1001,0,0,0x40000000
rec 44,1002,1000,1001,0
rec 25,1003,0,0,0x40080000
rec 9,1004,1002,1003,0
rec 25,1005,0,0,0x40100000
rec 61,1006,1005,1005,0
rec 9,1007,1006,1001,0
rec 15,1008,1004,1007,0
rec 6,1008,0,0,0
.ascii "KRMTYP78"
.long 1,10
.byte 1
.zero 16
.word 1009
.set i,0
.rept 1009
 .if i==1004 || i==1007 || i==1008
  .byte 1
 .else
  .byte 3
 .endif
 .set i,i+1
.endr
.byte 0
