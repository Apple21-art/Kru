/* Checked signed overflow INT64_MIN / -1 must exit with Kru trap 101. */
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
rec 25,1000,0,0,0x80000000
rec 1,1001,0,0,0xffffffff
rec 31,1002,1000,1001,0
rec 6,1002,0,0,0
.ascii "KRMTYP78"
.long 1,4
.byte 2
.zero 16
.word 1003
.rept 1003
 .byte 2
.endr
.byte 0
