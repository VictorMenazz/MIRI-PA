.global main
.data

.text

main:

        li   t1, 83           #0
        li   t4, 4
	csrrw t4, 0x342, t4
	li   t1, 0x1

	li   t2, 0x1000		#4
	lw   t4, 0 (t2)
	li   t3, 0x530
	lw   t4, 0 (t2)		#0
	slli t3, t3, 16
        addi t3, t3, 0x0313
	sw   t3, 0 (t2)
#	li   t3, 0x15300313

	csrr t4, 0x180
	li   t2, 0x1000
	csrrs t4, 0x180, x0
	li   t0, 0x1000

        add  t1, t1, t1
	mul  t1, t1, t1
	sret

end:
        j main
