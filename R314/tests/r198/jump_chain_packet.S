/* R198 raw typed Machine v178: deliberately indirect 3-hop jump chain.
 * Makes the CFG optimization measurable independent of source frontend. */
.section .rodata
.ascii "KRMAC178"
.long 1,8
.word 0,8
.long 0
.macro rec op,d,a,b,imm
 .byte \op
 .word \d,\a,\b
 .long \imm
 .byte 0
.endm
rec 7,0,0,0,2   /* goto record 2 */
rec 1,0,0,0,13  /* never reached */
rec 7,0,0,0,4   /* goto record 4 */
rec 1,0,0,0,17  /* never reached */
rec 7,0,0,0,6   /* goto record 6 */
rec 1,0,0,0,19  /* never reached */
rec 1,0,0,0,91  /* actual value */
rec 6,0,0,0,0   /* return */
.ascii "KRMTYP78"
.long 1,8
.byte 1
.zero 16
.word 1
.byte 1
.byte 0
