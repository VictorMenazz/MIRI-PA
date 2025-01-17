.global _start
.global exception_handler

.section .text

_start:
    # Initialize stack pointer for OS
    la sp, os_stack_top

    # Initialize satp register (set bit 31 and 0x8000 for address translation)
    li t0, 0x80008000
    csrrw zero, satp, t0

    # Prepare the user stack pointer
    la t1, user_stack_top
    csrrw zero, mscratch, t1

    # Load user program counter
    la t2, user_code_start
    csrrw zero, mepc, t2

    # Set machine mode cause handler address
    la t3, exception_handler
    csrrw zero, mtvec, t3

    # Return to user mode using sret
    csrrw zero, mcause, zero
    sret

# Context switch (save and restore registers)
context_switch:
    # Save current registers
    csrrw sp, mscratch, sp
    sw ra, 0(sp)
    sw t0, 4(sp)
    sw t1, 8(sp)
    sw t2, 12(sp)
    sw t3, 16(sp)
    addi sp, sp, 20

    # Restore context
    lw ra, -20(sp)
    lw t0, -16(sp)
    lw t1, -12(sp)
    lw t2, -8(sp)
    lw t3, -4(sp)
    csrrw sp, mscratch, sp
    ret

# Exception handler
exception_handler:
    # Save registers for debugging
    csrrw sp, mscratch, sp
    sw ra, 0(sp)
    sw t0, 4(sp)
    sw t1, 8(sp)
    sw t2, 12(sp)
    sw t3, 16(sp)
    addi sp, sp, 20

    # Check exception cause (illegal instruction or misaligned access)
    csrr t0, mcause
    li t1, 2               # Illegal instruction
    beq t0, t1, handle_illegal
    li t1, 4               # Misaligned address
    beq t0, t1, handle_misaligned

    # Return from exception
    handle_illegal:
    handle_misaligned:
    # Restore and return
    lw ra, -20(sp)
    lw t0, -16(sp)
    lw t1, -12(sp)
    lw t2, -8(sp)
    lw t3, -4(sp)
    csrrw sp, mscratch, sp
    sret

# User code
.section .data
user_stack: .space 1024
user_stack_top:

.section .text
user_code_start:
    li t0, 42
    addi t0, t0, 10
    j .

.section .data
os_stack: .space 1024
os_stack_top:
