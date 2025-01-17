firmware:
	as-riscv -o os.o os.S

	gcc-riscv -o exception_handler.o  -c exception_handler.c
	gcc-riscv -c buffer_sum.c -o buffer_sum.o

	ld-riscv -T linker.ld os.o exception_handler.o buffer_sum.o -o firmware.elf
	objcopy-riscv -O binary firmware.elf firmware.bin
	#hexdump  -v -e '4/4 "%08x " "\n"' firmware.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> firmware.hex
	hexdump  -v -e '"%08x " "\n"' firmware.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> firmware.hex

memcopy:
	as-riscv ../memcopy.S -o memcopy.o
	ld-riscv  -o memcopy.elf -T riscv.ld -m elf64lriscv -nostdlib --no-relax memcopy.o
	objcopy-riscv -O binary memcopy.elf memcopy.bin
	hexdump  -v -e '4/4 "%08x " "\n"' memcopy.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> memcopy.hex

clean:
	rm *.o *.elf
