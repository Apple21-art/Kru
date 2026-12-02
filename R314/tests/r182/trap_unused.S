/* Checked division by zero must NOT be removed when its result is unused. */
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
rec 1,0,0,0,3
rec 1,1,0,0,0
rec 35,2,0,1,0
rec 6,0,0,0,0
.ascii "KRMTYP78"
.long 1,4
.byte 3
.zero 16
.word 3
.rept 3
 .byte 3
.endr
.byte 0
