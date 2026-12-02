/* Raw Machine CFG cycle is unreachable on the actual execution path.
 * The jump threading pass must terminate and preserve behavior. */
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
rec 1,0,0,0,1  /* r0=1 */
rec 8,0,0,0,3  /* if r0==0 jump into cycle */
rec 6,0,0,0,0  /* expected return 1 */
rec 7,0,0,0,4
rec 7,0,0,0,3
.ascii "KRMTYP78"
.long 1,5
.byte 1
.zero 16
.word 1
.byte 1,0
