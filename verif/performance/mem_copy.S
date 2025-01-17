.global main
.data
a: .space 512
b: .space 512

.text
main:
    # Initialize stack pointer for user code
    # la sp, stack_top

    # Initialize satp and enable user mode with sret
    # li t0, 0x8000
    # csrrw zero, satp, t0
    # csrrw zero, mepc, ra
    # sret

user_code:
    # Initialize array a with 5
    li t0, %hi(a)       # Load upper 20 bits of 'a'
    addi t0, t0, %lo(a)
    li t1, 128
    li t2, 5
    li t3, 0

init_loop:
    bge t3, t1, copy_loop
    sw t2, 0(t0)
    addi t0, t0, 4
    addi t3, t3, 1
    j init_loop

# Copy array a to b
copy_loop:
    li t0, %hi(a)       # Load upper 20 bits of 'a'
    addi t0, t0, %lo(a)
    li t1, %hi(b)       # Load upper 20 bits of 'a'
    addi t1, t1, %lo(b)
    li t3, 0
    li t4, 128

copy_loop_body:
    bge t3, t4, end_program
    lw t5, 0(t0)
    sw t5, 0(t1)
    addi t0, t0, 4
    addi t1, t1, 4
    addi t3, t3, 1
    j copy_loop_body

end_program:
    j end_program

.section .bss
.space 1024
stack_top:
