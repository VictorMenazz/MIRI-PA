.global main
.data

.text

main:

        li   t1, 0x1000
	lw   t2, 0 (t1)
	lw   t2, 2 (t1)
end:
        j main
