.global main
.data

.text

main:

        li   t0, 83
        add  t0, t0, t0
	mul  t0, t0, t0

end:
        j end
