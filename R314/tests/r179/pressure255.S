/* Reproducible pure-assembler KRMAC178 fixture: 255 simultaneous live values. */
.section .rodata
.ascii "KRMAC178"
.long 1,510
.word 0,510
.long 0
.set i,0
.rept 255
 .byte 1
 .word 400+2*i
 .word 0,0
 .long i+1
 .byte 0
 .set i,i+1
.endr
.byte 15
.word 1800,400,402
.long 0
.byte 0
.set i,2
.rept 253
 .byte 15
 .word 1800,1800,400+2*i
 .long 0
 .byte 0
 .set i,i+1
.endr
.byte 6
.word 1800,0,0
.long 0
.byte 0
.ascii "KRMTYP78"
.long 1,510
.byte 1
.zero 16
.word 1801
.rept 1801
 .byte 1
.endr
.byte 0
