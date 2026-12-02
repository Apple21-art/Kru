/* Raw typed Machine v178 fixture, independent of source frontend.
 * Build with --defsym BADTAG=1 or --defsym BADIMM=1 to force rejection. */
.ifndef BADTAG
 .set BADTAG,0
.endif
.ifndef BADIMM
 .set BADIMM,0
.endif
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
rec 1,0,0,0,16    /* i64 length */
rec 67,1,0,0,0    /* buffer=buf64(16) */
rec 1,2,0,0,8     /* offset i64 */
rec 1,3,0,0,4     /* count i64 */
rec 71,4,1,2,3    /* view=subbuf64(buffer,8,4) */
rec 1,5,0,0,3     /* index i64 */
rec 1,6,0,0,91    /* byte i32 */
rec 70,7,4,5,(6+65536*BADIMM)  /* set64(view,3,91) */
rec 69,8,4,5,0    /* get64(view,3) -> 91 */
rec 6,8,0,0,0     /* return 91 */
.ascii "KRMTYP78"
.long 1,10
.byte 1            /* return i32 */
.zero 16            /* no formal arguments */
.word 9
.byte 2,9,2,2,9,2,1
.if BADTAG
 .byte 2           /* wrong: opcode 70 result must be i32 */
.else
 .byte 1
.endif
.byte 1
.byte 0
