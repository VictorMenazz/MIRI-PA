firmware:
	/opt/riscv/bin/riscv32-unknown-linux-gnu-as -o os.o os.S

	/opt/riscv/bin/riscv32-unknown-linux-gnu-gcc -o exception_handler.o  -c exception_handler.c
	/opt/riscv/bin/riscv32-unknown-linux-gnu-gcc -c buffer_sum.c -o buffer_sum.o

	/opt/riscv/bin/riscv32-unknown-linux-gnu-ld -T linker.ld os.o exception_handler.o buffer_sum.o -o firmware.elf
	/opt/riscv/bin/riscv32-unknown-linux-gnu-objcopy -O binary firmware.elf firmware.bin
	hexdump  -v -e '4/4 "%08x " "\n"' firmware.bin | awk '{for(i=4;i>=1;i--) printf "%s", $$i; printf "\n"}'> firmware.hex

clean:
	rm *.o *.elf
