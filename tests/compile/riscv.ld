ENTRY(main)

MEMORY {
    INS1 : ORIGIN = 0x1000, LENGTH = 0x1000
    INS2 : ORIGIN = 0x2000, LENGTH = 0x1000
    INSX : ORIGIN = 0x3000, LENGTH = 0x1D000
    DAT1 : ORIGIN = 0x20000, LENGTH = 0x30000
    DAT2 : ORIGIN = 0x50000, LENGTH = 0x10000
}

SECTIONS {
    ins1 : { *(.text); } > INS1
    ins2 : { *(.text.exec); } > INS2
    insx : { *(.text); } > INSX
    dat1 : { *(.data); } > DAT1
    dat2 : { *(.bss); } > DAT2
}
