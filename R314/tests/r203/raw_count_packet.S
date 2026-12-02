/* Raw Machine packet for bitcount validator: compile BADCASE=0..7. */
.ifndef BADCASE
 .set BADCASE,0
.endif
.section .rodata
.ascii "KRMAC178"
.long 1,3
.word 0,3
.long 0
.macro rec op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
rec 1,0,0,0,42
.if BADCASE == 3
 rec 81,1,0,2,0     /* illegal extra operand */
.elseif BADCASE == 4
 rec 81,1,0,0,1     /* illegal immediate */
.elseif BADCASE == 5
 rec 81,1,2,0,0     /* use before definition */
.elseif BADCASE == 6
 rec 84,1,0,0,0     /* unimplemented opcode */
.else
 rec 81,1,0,0,0
.endif
rec 6,1,0,0,0
.ascii "KRMTYP78"
.long 1,3
.byte 1
.zero 16
.word 3
.if BADCASE == 1
 .byte 1               /* wrong source type: i32 */
.else
 .byte 3
.endif
.if BADCASE == 2
 .byte 3               /* wrong destination type: u64 */
.else
 .byte 1
.endif
.if BADCASE == 7
 .byte 255             /* invalid unused register type tag */
.else
 .byte 0
.endif
.byte 0
