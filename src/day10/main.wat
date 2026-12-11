(module
  (import "" "get_input" (func $native-get-input (param $ptr i32) (result i32)))
  (import "" "print" (func $native-print (param $s i32) (param $len i32)))

  (memory (export "memory") 1)
  (data $hello-world "Hello, world")
  (func (export "run")
    i32.const 0
    i32.const 0
    i32.const 12
    memory.init $hello-world
    i32.const 0
    i32.const 0
    call $native-get-input
    call $native-print
  )
)
