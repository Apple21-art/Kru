/* Known-zero branch skips a checked trap. Only unreachable code may vanish. */
.section .rodata
.ascii "KRMAC178"
.long 1,7
.word 0,7
.long 0
.macro rec op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
rec 1,0,0,0,0
rec 8,0,0,0,5
rec 1,1,0,0,3
rec 1,2,0,0,0
rec 35,3,1,2,0
rec 1,4,0,0,42
rec 6,4,0,0,0
.ascii "KRMTYP78"
.long 1,7
.byte 3
.zero 16
.word 5
.rept 5
 .byte 3
.endr
.byte 0
