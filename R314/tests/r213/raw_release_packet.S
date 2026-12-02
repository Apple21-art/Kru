/* Typed Machine packet for opcode 102. BADCASE 0 valid; 1-5 rejected. */
.ifndef BADCASE
.set BADCASE,0
.endif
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
rec 1,0,0,0,8
rec 52,1,0,0,0
.if BADCASE == 2
 rec 102,2,1,2,0    /* extra rhs forbidden */
.elseif BADCASE == 3
 rec 102,2,1,0,1    /* immediate forbidden */
.elseif BADCASE == 4
 rec 102,2,4,0,0    /* out-of-range handle */
.else
 rec 102,2,1,0,0
.endif
rec 6,2,0,0,0
.ascii "KRMTYP78"
.long 1,4
.byte 1
.zero 16
.word 3
.byte 1
.if BADCASE == 1
 .byte 1              /* source not buffer */
.else
 .byte 9
.endif
.if BADCASE == 5
 .byte 9              /* result must be i32 */
.else
 .byte 1
.endif
.byte 0
