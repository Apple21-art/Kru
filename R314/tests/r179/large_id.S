/* Native wide-ID edge: v65534 is a real value, not truncated to 8 bits. */
.section .rodata
.ascii "KRMAC178"
.long 1,2
.word 0,2
.long 0
.byte 1
.word 65534,0,0
.long 123
.byte 0
.byte 6
.word 65534,0,0
.long 0
.byte 0
.ascii "KRMTYP78"
.long 1,2
.byte 1
.zero 16
.word 65535
.rept 65535
 .byte 1
.endr
.byte 0
