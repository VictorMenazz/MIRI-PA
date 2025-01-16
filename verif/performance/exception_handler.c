#include <stdint.h>
#include <stdio.h>

void exception_handler(void) {
    uint32_t mepc, mcause;

    // Read mepc and mcause using csrrw
    asm volatile (
        "csrrw %0, mepc, zero\n"
        "csrrw %1, mcause, zero\n"
        : "=r" (mepc), "=r" (mcause)
    );

    switch (mcause) {
        case 2: // Illegal instruction
            //printf("Illegal instruction exception at MEPC: 0x%08x\n", mepc);
            break;
        case 4: // Misaligned load address
            //printf("Misaligned load address at MEPC: 0x%08x\n", mepc);
            break;
        case 6: // Misaligned store address
            //printf("Misaligned store address at MEPC: 0x%08x\n", mepc);
            break;
        default:
            //printf("Unknown exception, MEPC: 0x%08x, MCAUSE: 0x%08x\n", mepc, mcause);
    }

    // Increment mepc to skip the faulting instruction
    mepc += 4;
    asm volatile ("csrrw zero, mepc, %0" :: "r" (mepc));

    // Return using sret
    asm volatile ("sret");
}
