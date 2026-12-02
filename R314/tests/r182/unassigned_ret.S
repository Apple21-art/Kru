/* Must be rejected BEFORE DVE drops the otherwise unused CONST. */
.section .rodata
.ascii "KRMAC178"
.long 1,2
.word 0,2
.long 0
.macro rec op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
rec 1,0,0,0,19
rec 6,2,0,0,0
.ascii "KRMTYP78"
.long 1,2
.byte 1
.zero 16
.word 3
.rept 3
 .byte 1
.endr
.byte 0
