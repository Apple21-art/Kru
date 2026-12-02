/* Generic typed KRMAC178 expression fixture; as --defsym OP/N0/N1/TAG. */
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
rec 1,0,0,0,N0
rec 1,1,0,0,N1
rec OP,2,0,1,0
rec 6,2,0,0,0
.ascii "KRMTYP78"
.long 1,4
.byte TAG
.zero 16
.word 3
.rept 3
 .byte TAG
.endr
.byte 0
