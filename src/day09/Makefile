main.exe: main.o
	ld main.o -o main.exe

main.o: main.nasm
	nasm main.nasm -g -f elf64 -w-macro-params -o main.o

# main.o: main.s
# 	as main.s -g -o main.o

clean:
	rm *.exe *.o
