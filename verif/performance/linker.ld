ENTRY(main)

SECTIONS
{
    . = 0x1000;
    .os : { *(.text) }

    . = 0x2000;
    .exception_handler : { *(.text) }

    . = 0x9000;
    .buffer_sum : { *(.text) }
}
