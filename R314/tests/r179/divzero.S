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
rec 1,1000,0,0,100
rec 1,1001,0,0,0
rec 35,1300,1000,1001,0
rec 6,1300,0,0,0
.ascii "KRMTYP78"
.long 1,4
.byte 3
.zero 16
.word 1301
.rept 1301
 .byte 3
.endr
.byte 0
