/* R201 raw KRMAC178 packet for new i64/f64 typed conversion gates.
 * BADCASE=1: wrong FLOAT64_I64 destination, 2: wrong source, 3: forged
 * immediate, 4: wrong TRUNC_I64 destination, 5: wrong conversion source. */
.ifndef BADCASE
 .set BADCASE,0
.endif
.section .rodata
.ascii "KRMAC178"
.long 1,5
.word 0,5
.long 0
.macro rec op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
rec 1,0,0,0,12         /* input i64 */
.if BADCASE == 3
 rec 76,1,0,0,1
.else
 rec 76,1,0,0,0       /* i64 -> f64 */
.endif
.if BADCASE == 5
 rec 77,2,0,0,0       /* wrong: i64 where f64 is required */
.else
 rec 77,2,1,0,0       /* f64 -> i64 */
.endif
rec 1,3,0,0,42
rec 6,3,0,0,0
.ascii "KRMTYP78"
.long 1,5
.byte 1
.zero 16
.word 4
.if BADCASE == 2
 .byte 1
.else
 .byte 2
.endif
.if BADCASE == 1
 .byte 3
.else
 .byte 10
.endif
.if BADCASE == 4
 .byte 1
.else
 .byte 2
.endif
.byte 1
.byte 0
