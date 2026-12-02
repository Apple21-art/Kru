/* R202 new typed opcodes: 78 U64_TO_F64, 79 F64_TO_U64.
 * The verifier must reject wrong tags, extra fields and undefined inputs. */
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
rec 1,0,0,0,42
.if BADCASE == 5
 rec 78,1,3,0,0   /* undefined input */
.elseif BADCASE == 3
 rec 78,1,0,0,1   /* forged immediate */
.elseif BADCASE == 6
 rec 78,1,0,2,0   /* forged b operand */
.else
 rec 78,1,0,0,0
.endif
.if BADCASE == 7
 rec 79,2,0,0,0   /* wrong source tag: u64 */
.else
 rec 79,2,1,0,0
.endif
rec 1,3,0,0,42
rec 6,3,0,0,0
.ascii "KRMTYP78"
.long 1,5
.byte 1
.zero 16
.word 4
.if BADCASE == 2
 .byte 2
.else
 .byte 3
.endif
.if BADCASE == 1
 .byte 3
.else
 .byte 10
.endif
.if BADCASE == 4
 .byte 1
.else
 .byte 3
.endif
.byte 1
.byte 0
