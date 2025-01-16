.global main
.org 0x1000

.data

.text

main:
    # Initialize stack
    la sp, stack_top

    # Enable TLB (Set bit 31 of satp)
    li t0, 0x80000000  # Set bit 31
    csrrw zero, satp, t0

    # Set the exception handler address to 0x2000
    li t0, 0x2000
    csrrw zero, mepc, t0

    # Jump to the test program at 0x9000
    li t0, 0x9000
    csrrw zero, mepc, t0
    sret  # Switch to user mode and start test

stack_top: .space 1024
