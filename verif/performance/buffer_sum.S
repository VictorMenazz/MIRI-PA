.global main

.data
a: .space 512
sum: .word 0

.text
main:
    # Initialize stack pointer for user code
    #la sp, stack_top

    # Initialize satp and enable user mode with sret
    # li t0, 0x8000
    # csrrw zero, satp, t0
    # csrrw zero, mepc, ra
    # sret

user_code:
    # RISC-V equivalent of int sum = 0; int a[128];
    li t0, %hi(a)
    addi t0, t0, %lo(a)
    li t1, 128
    li t2, 0      # sum
    li t3, 0      # loop counter

loop:
    bge t3, t1, end_loop
    lw t4, 0(t0)
    add t2, t2, t4
    addi t0, t0, 4
    addi t3, t3, 1
    j loop

end_loop:
    la t0, sum
    sw t2, 0(t0)

    # End program
end_program:
    j end_program

.section .bss
.space 1024
stack_top:
