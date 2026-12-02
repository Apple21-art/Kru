/* Frozen R209 raw KRMAC178/KRMTYP78 control-flow fixture.
 * fn main(argc:i32)->i32 {
 *   var v:i32=77; if argc!=1 {v=other();} ret v;
 * }
 * fn other()->i32 {ret 209;}
 * The final RET is the BRZ destination AND the immediate CALL successor.
 * Tail-JMP is permitted, but the RET epilogue must remain a branch target.
 */
.section .rodata
    .ascii "KRMAC178"
    .long 2,8
    .word 0,6
    .long 1
    .word 6,2
    .long 0
.macro OP code,dst,a,b,imm
    .byte \code
    .word \dst,\a,\b
    .long \imm
    .byte 0
.endm
    OP 1,1,0,0,77         /* r1 = 77 */
    OP 1,2,0,0,1          /* r2 = 1 */
    OP 3,3,0,2,0          /* r3 = argc - 1 */
    OP 8,0,3,0,5          /* if r3==0 goto ret */
    OP 5,1,1,2,0          /* r1 = fn1(), argument range starts at r2 */
    OP 6,1,0,0,0          /* return r1 -- also BRZ target */
    OP 1,0,0,0,209
    OP 6,0,0,0,0
    .ascii "KRMTYP78"
    .long 2,8
    .byte 1
    .byte 1              /* main(argc:i32) */
    .zero 15
    .word 4
    .byte 1,1,1,1,0
    .byte 1
    .zero 16
    .word 1
    .byte 1,0
