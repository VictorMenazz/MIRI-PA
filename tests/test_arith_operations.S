.global main
.data

.text

main:

        li   t1, 83
#        li   t4, 4
        add  t1, t1, t1
	mul  t1, t1, t1

end:
        j main
