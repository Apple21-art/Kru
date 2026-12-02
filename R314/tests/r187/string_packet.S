/* KRMAC178 native Machine fixture for effectful static-string opcode 42.
 * The literal payload is in KRMSTR87, not within the register type table. */
.section .rodata
.ascii "KRMAC178"
.long 1,2
.word 0,2
.long 0
.macro record op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
record 42,0,5,0,0
record 6,0,0,0,0
.ascii "KRMTYP78"
.long 1,2
.byte 1
.zero 16
.word 1
.byte 1
.byte 0
.ascii "KRMSTR87"
.long 5
.ascii "HELLO"
