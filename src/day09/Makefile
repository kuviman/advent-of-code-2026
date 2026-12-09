main.exe: main.o
	ld main.o -o main.exe

main.o: main.s
	as main.s -g -o main.o

clean:
	rm *.exe *.o
