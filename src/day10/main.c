/*
Example of instantiating of the WebAssembly module and invoking its exported
function.

You can build and run this example using cmake:

    cmake -B build -S examples
    cmake --build build --target wasmtime-hello
    ./build/wasmtime-hello
*/

#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <wasm.h>
#include <wasmtime.h>
#include <wasmtime/config.h>
#include <wasmtime/func.h>

int strn_str_cmp(const char* a, size_t an, const char* b) {
    for (size_t i = 0; i <= an; i++) {
        char ac = i < an ? a[i] : 0;
        char bc = b[i];
        if (ac != bc) {
            return ac - bc;
        }
        if (bc == 0) {
            break;
        }
    }
    return 0;
}

static void exit_with_error(
    const char* message,
    wasmtime_error_t* error,
    wasm_trap_t* trap
);

static wasm_trap_t* get_input_callback(
    void* env,
    wasmtime_caller_t* caller,
    const wasmtime_val_t* args,
    size_t nargs,
    wasmtime_val_t* results,
    size_t nresults
) {
    (void)env;
    (void)caller;
    (void)args;
    (void)nargs;
    (void)results;
    (void)nresults;
    wasmtime_extern_t memory_extern;
    wasmtime_func_t size_func, load_func, store_func;
    wasmtime_context_t* context = wasmtime_caller_context(caller);
    bool ok = wasmtime_caller_export_get(
        caller,
        "memory",
        strlen("memory"),
        &memory_extern
    );
    assert(ok && memory_extern.kind == WASMTIME_EXTERN_MEMORY);
    wasmtime_memory_t* memory = &memory_extern.of.memory;
    int32_t s = args[0].of.i32;
    uint8_t* raw_memory = wasmtime_memory_data(context, memory);
    FILE* f = fopen("example.txt", "r");
    assert(f != NULL);
    fseek(f, 0, SEEK_END);
    size_t input_len = ftell(f);
    fseek(f, 0, SEEK_SET);
    unsigned long _unused = fread(raw_memory + s, 1, input_len, f);
    fclose(f);
    results[0].kind = WASM_I32;
    results[0].of.i32 = input_len;
    return NULL;
}

static wasm_trap_t* print_callback(
    void* env,
    wasmtime_caller_t* caller,
    const wasmtime_val_t* args,
    size_t nargs,
    wasmtime_val_t* results,
    size_t nresults
) {
    (void)env;
    (void)caller;
    (void)args;
    (void)nargs;
    (void)results;
    (void)nresults;
    wasmtime_extern_t memory_extern;
    wasmtime_func_t size_func, load_func, store_func;
    wasmtime_context_t* context = wasmtime_caller_context(caller);
    bool ok = wasmtime_caller_export_get(
        caller,
        "memory",
        strlen("memory"),
        &memory_extern
    );
    assert(ok && memory_extern.kind == WASMTIME_EXTERN_MEMORY);
    wasmtime_memory_t* memory = &memory_extern.of.memory;
    int32_t s = args[0].of.i32;
    int32_t len = args[1].of.i32;
    const uint8_t* raw_memory = wasmtime_memory_data(context, memory);
    fwrite(raw_memory + s, 1, len, stdout);
    return NULL;
}

int main() {
    int ret = 0;
    // Set up our compilation context. Note that we could also work with a
    // `wasm_config_t` here to configure what feature are enabled and various
    // compilation settings.
    // printf("Initializing...\n");
    wasm_config_t* wasm_config = wasm_config_new();
    wasmtime_config_debug_info_set(wasm_config, true);
    wasmtime_config_cranelift_opt_level_set(
        wasm_config,
        WASMTIME_OPT_LEVEL_NONE
    );
    wasm_engine_t* engine = wasm_engine_new_with_config(wasm_config);
    assert(engine != NULL);

    // With an engine we can create a *store* which is a long-lived group of
    // wasm modules. Note that we allocate some custom data here to live in the
    // store, but here we skip that and specify NULL.
    wasmtime_store_t* store = wasmtime_store_new(engine, NULL, NULL);
    assert(store != NULL);
    wasmtime_context_t* context = wasmtime_store_context(store);

    // Read our input file, which in this case is a wasm text file.
    FILE* file = fopen("main.wat", "r");
    assert(file != NULL);
    fseek(file, 0L, SEEK_END);
    size_t file_size = ftell(file);
    fseek(file, 0L, SEEK_SET);
    wasm_byte_vec_t wat;
    wasm_byte_vec_new_uninitialized(&wat, file_size);
    if (fread(wat.data, file_size, 1, file) != 1) {
        printf("> Error loading module!\n");
        return 1;
    }
    fclose(file);

    // Parse the wat into the binary wasm format
    wasm_byte_vec_t wasm;
    wasmtime_error_t* error = wasmtime_wat2wasm(wat.data, wat.size, &wasm);
    if (error != NULL) {
        exit_with_error("failed to parse wat", error, NULL);
    }
    wasm_byte_vec_delete(&wat);

    // Now that we've got our binary webassembly we can compile our module.
    // printf("Compiling module...\n");
    wasmtime_module_t* module = NULL;
    error =
        wasmtime_module_new(engine, (uint8_t*)wasm.data, wasm.size, &module);
    wasm_byte_vec_delete(&wasm);
    if (error != NULL) {
        exit_with_error("failed to compile module", error, NULL);
    }

    // Next up we need to create the function that the wasm module imports. Here
    // we'll be hooking up a thunk function to the `hello_callback` native
    // function above. Note that we can assign custom data, but we just use NULL
    // for now).
    // printf("Creating callback...\n");
    wasmtime_func_t print;
    {
        wasm_functype_t* ty = wasm_functype_new_2_0(
            wasm_valtype_new(WASM_I32),
            wasm_valtype_new(WASM_I32)
        );
        wasmtime_func_new(context, ty, print_callback, store, NULL, &print);
        wasm_functype_delete(ty);
    }
    wasmtime_func_t get_input;
    {
        wasm_functype_t* ty = wasm_functype_new_1_1(
            wasm_valtype_new(WASM_I32),
            wasm_valtype_new(WASM_I32)
        );
        wasmtime_func_new(
            context,
            ty,
            get_input_callback,
            store,
            NULL,
            &get_input
        );
        wasm_functype_delete(ty);
    }

    // With our callback function we can now instantiate the compiled module,
    // giving us an instance we can then execute exports from. Note that
    // instantiation can trap due to execution of the `start` function, so we
    // need to handle that here too. printf("Instantiating module...\n");
    wasm_trap_t* trap = NULL;
    wasmtime_instance_t instance;
    wasm_importtype_vec_t import_types;
    wasmtime_module_imports(module, &import_types);
    wasmtime_extern_t imports[import_types.size];
    for (size_t i = 0; i < import_types.size; i++) {
        wasm_importtype_t* import_type = import_types.data[i];
        const wasm_name_t* name = wasm_importtype_name(import_type);
        if (strn_str_cmp(name->data, name->size, "print") == 0) {
            imports[i].kind = WASMTIME_EXTERN_FUNC;
            imports[i].of.func = print;
        } else if (strn_str_cmp(name->data, name->size, "get_input") == 0) {
            imports[i].kind = WASMTIME_EXTERN_FUNC;
            imports[i].of.func = get_input;
        } else {
            printf("no import %.*s\n", (int)name->size, name->data);
            exit(-1);
        }
    }
    error = wasmtime_instance_new(
        context,
        module,
        imports,
        import_types.size,
        &instance,
        &trap
    );
    if (error != NULL || trap != NULL) {
        exit_with_error("failed to instantiate", error, trap);
    }

    // Lookup our `run` export function
    // printf("Extracting export...\n");
    wasmtime_extern_t run;
    bool ok = wasmtime_instance_export_get(
        context,
        &instance,
        "run",
        strlen("run"),
        &run
    );
    assert(ok);
    assert(run.kind == WASMTIME_EXTERN_FUNC);

    wasmtime_memory_t memory;
    wasmtime_func_t size_func, load_func, store_func;
    wasmtime_extern_t item;
    ok = wasmtime_instance_export_get(
        context,
        &instance,
        "memory",
        strlen("memory"),
        &item
    );
    assert(ok && item.kind == WASMTIME_EXTERN_MEMORY);

    // And call it!
    // printf("Calling export...\n");
    error = wasmtime_func_call(context, &run.of.func, NULL, 0, NULL, 0, &trap);
    if (error != NULL || trap != NULL) {
        exit_with_error("failed to call function", error, trap);
    }

    // Clean up after ourselves at this point
    ret = 0;

    wasmtime_module_delete(module);
    wasmtime_store_delete(store);
    wasm_engine_delete(engine);
    return ret;
}

static void exit_with_error(
    const char* message,
    wasmtime_error_t* error,
    wasm_trap_t* trap
) {
    fprintf(stderr, "error: %s\n", message);
    wasm_byte_vec_t error_message;
    if (error != NULL) {
        wasmtime_error_message(error, &error_message);
        wasmtime_error_delete(error);
    } else {
        wasm_trap_message(trap, &error_message);
        wasm_trap_delete(trap);
    }
    fprintf(stderr, "%.*s\n", (int)error_message.size, error_message.data);
    wasm_byte_vec_delete(&error_message);
    exit(1);
}
