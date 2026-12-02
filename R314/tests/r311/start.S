.text
.globl _start
_start:
 mov (%rsp),%rdi
 call entry
 push %rax
 mov %rsp,%rsi
 mov $8,%edx
 mov $1,%edi
 mov $1,%eax
 syscall
 mov $19,%edi
 mov $60,%eax
 syscall
.section .note.GNU-stack,"",@progbits
