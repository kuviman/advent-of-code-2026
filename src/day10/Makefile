all: main.exe main.wasm

main.exe: main.c
	gcc -g main.c -o main.exe -lwasmtime

main.wasm: main.wat
	# wat2wasm --enable-all --debug-names main.wat -o main.wasm
	wasm-tools parse main.wat -g -o main.wasm

clean:
	rm -f main.exe main.wasm
