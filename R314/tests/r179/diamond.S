/* Both paths assign the same wide ID; merge must remain defined. */
.section .rodata
.ascii "KRMAC178"
.long 1,6
.word 0,6
.long 0
.macro rec op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
rec 1,1000,0,0,0
rec 8,0,1000,0,4
rec 1,2000,0,0,7
rec 7,0,0,0,5
rec 1,2000,0,0,9
rec 6,2000,0,0,0
.ascii "KRMTYP78"
.long 1,6
.byte 1
.zero 16
.word 2001
.rept 2001
 .byte 1
.endr
.byte 0
