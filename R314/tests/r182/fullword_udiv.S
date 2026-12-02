/* Full unsigned 64-bit operands: 0x8000000000000000 / 0x4000000000000000 == 2 */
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
rec 25,0,0,0,0x80000000
rec 25,1,0,0,0x40000000
rec 35,2,0,1,0
rec 6,2,0,0,0
.ascii "KRMTYP78"
.long 1,4
.byte 3
.zero 16
.word 3
.rept 3
 .byte 3
.endr
.byte 0
