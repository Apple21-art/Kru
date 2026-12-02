/* 255 simultaneous unknown live i32 values (stack alignment opcode 10).
 * 509 wide IDs and 510 Machine records; native optimization cannot fold them. */
.section .rodata
.ascii "KRMAC178"
.long 1,510
.word 0,510
.long 0
.macro rec op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
.set i,0
.rept 255
 rec 10,i,0,0,0
 .set i,i+1
.endr
rec 2,255,0,1,0
.set i,2
.rept 253
 rec 2,(254+i),(253+i),i,0
 .set i,i+1
.endr
rec 6,508,0,0,0
.ascii "KRMTYP78"
.long 1,510
.byte 1
.zero 16
.word 509
.rept 509
 .byte 1
.endr
.byte 0
