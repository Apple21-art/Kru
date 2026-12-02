/* Pure-assembler source of a cyclic KRMAC178 test: sum(0..19) =190. */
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
rec 1,1500,0,0,0
rec 1,1300,0,0,0
rec 1,1200,0,0,1
rec 1,1100,0,0,20
rec 12,2900,1500,1100,0
rec 8,0,2900,0,9
rec 15,1300,1300,1500,0
rec 15,1500,1500,1200,0
rec 7,0,0,0,4
rec 6,1300,0,0,0
.ascii "KRMTYP78"
.long 1,10
.byte 1
.zero 16
.word 2901
.rept 2901
 .byte 1
.endr
.byte 0
