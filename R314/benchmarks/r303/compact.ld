/* Matched freestanding control for competitors. GNU ld arguments remove
 * section headers. Preserve a non-executable stack and read/execute code. */
ENTRY(_start)
PHDRS
{
  code PT_LOAD FILEHDR PHDRS FLAGS(5);
  stack PT_GNU_STACK FLAGS(6);
}
SECTIONS
{
  . = 0x400000 + SIZEOF_HEADERS;
  .text : { *(.text .text.*) *(.rodata .rodata.*) } :code
  /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame*) }
}
