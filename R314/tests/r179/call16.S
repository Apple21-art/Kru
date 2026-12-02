/* Two functions with real SysV stack arguments and >2000-valued IDs. */
.section .rodata
.ascii "KRMAC178"
.long 2,50
.word 0,34
.long 0
.word 34,16
.long 16
.set i,0
.rept 16
 .byte 1
 .word 1200+i,0,0
 .long i+1
 .byte 0
 .set i,i+1
.endr
.set i,0
.rept 16
 .byte 11
 .word 1800+i,1200+i,1200+i
 .long 0
 .byte 0
 .set i,i+1
.endr
.byte 5
.word 2200,1,1800
.long 16
.byte 0
.byte 6
.word 2200,0,0
.long 0
.byte 0
/* callee: arg0+arg1, then args2..15. */
.byte 15
.word 3010,0,1
.long 0
.byte 0
.set i,2
.rept 14
 .byte 15
 .word 3010,3010,i
 .long 0
 .byte 0
 .set i,i+1
.endr
.byte 6
.word 3010,0,0
.long 0
.byte 0
.ascii "KRMTYP78"
.long 2,50
.byte 1
.zero 16
.word 2201
.set i,0
.rept 2201
 .if i>=1800 && i<1816
 .byte 0
 .else
 .byte 1
 .endif
 .set i,i+1
.endr
.byte 0
.byte 1
.rept 16
 .byte 1
.endr
.word 3011
.rept 3011
 .byte 1
.endr
.byte 0
