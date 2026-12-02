/* u64 full-range quotient: (0xffffffff00000000 / 0x100000000)==0xffffffff. */
.section .rodata
.ascii "KRMAC178"
.long 1,4
.word 0,4
.long 0
.macro rec op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
rec 25,1000,0,0,0xffffffff
rec 25,1001,0,0,1
rec 35,1002,1000,1001,0
rec 6,1002,0,0,0
.ascii "KRMTYP78"
.long 1,4
.byte 3
.zero 16
.word 1003
.rept 1003
 .byte 3
.endr
.byte 0
