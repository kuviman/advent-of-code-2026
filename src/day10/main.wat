(module
    (import "" "get_input" (func $native-get-input (param $ptr i32) (result i32)))
    (import "" "print" (func $native-print (param $s i32) (param $len i32)))

    (memory (export "memory") 1000)

    (global $next_alloc (mut i32)
        (i32.const 0))
    (func $allocate (param $bytes i32) (result i32)
        (global.get $next_alloc)
        (global.set $next_alloc
            (i32.add
                (global.get $next_alloc)
                (local.get $bytes))))

    (global $input (mut i32)
        (i32.const 999))
    (global $newlines (mut i32)
        (i32.const 999))
    (data $newlines_data "\n\n\n\n\n\n\n\n\n\n")
    (global $newlines_data_len i32
        (i32.const 10))

    (global $write-char (mut i32)
        (i32.const 999))
    (global $str_solving (mut i32)
        (i32.const 999))
    (data $str_solving_data "solving region\n\00")
    (global $str_solving_data_len i32
        (i32.const 16))

    (table 1000 funcref)
    (elem
        (offset
            i32.const 0) func $solve_region)

    (func $strlen (param $s i32) (result i32)
        (local $i i32)
        (local.set $i
            (local.get $s))
        (loop $loop (result i32)
            (if
                (i32.eq
                    (i32.load8_u
                        (local.get $i))
                    (i32.const 0))
                (then
                    (i32.sub
                        (local.get $i)
                        (local.get $s))
                    (return)))
            (local.set $i
                (i32.add
                    (local.get $i)
                    (i32.const 1)))
            (br $loop)))

    (func $print-cstr (param $s i32)
        (local.get $s)
        (call $strlen
            (local.get $s))
        (call $native-print))

    (type $func_str (func (param $s i32) (param $s_len i32)))

    ;; queue repr: idx, len, cap, ...data
    (func $queue_new (param $capacity i32) (result i32)
        (local $q i32)
        (local.set $q
            (call $allocate
                (i32.add
                    (local.get $capacity)
                    (i32.const 8))))
        (i32.store
            (local.get $q)
            (i32.const 0))
        (i32.store
            (i32.add
                (local.get $q)
                (i32.const 4))
            (i32.const 0))
        (i32.store
            (i32.add
                (local.get $q)
                (i32.const 8))
            (local.get $capacity))
        (local.get $q))
    (func $queue_push (param $q i32) (param $value i32)
        (local $len i32)
        (local $capacity i32)
        (local.set $len
            (i32.load
                (i32.add
                    (local.get $q)
                    (i32.const 4))))
        (local.set $capacity
            (i32.load
                (i32.add
                    (local.get $q)
                    (i32.const 8))))
        (i32.store
            (i32.add
                (i32.add
                    (local.get $q)
                    (i32.const 12))
                (i32.rem_u
                    (i32.add
                        (i32.load
                            (local.get $q))
                        (local.get $len))
                    (local.get $capacity)))
            (local.get $value))
        (i32.store
            (i32.add
                (local.get $q)
                (i32.const 4))
            (i32.add
                (local.get $len)
                (i32.const 1))))

    (func $queue_pop (param $q i32) (result i32)
        (local $offset i32)
        (local $len i32)
        (local $capacity i32)
        (local.set $offset
            (i32.load
                (local.get $q)))
        (local.set $len
            (i32.load
                (i32.add
                    (local.get $q)
                    (i32.const 4))))
        (local.set $capacity
            (i32.load
                (i32.add
                    (local.get $q)
                    (i32.const 8))))
        (if
            (i32.eq
                (local.get $len)
                (i32.const 0))
            (then
                (return
                    (i32.const -1))))
        (i32.load
            (i32.add
                (i32.add
                    (local.get $q)
                    (i32.const 12))
                (local.get $offset)))
        (i32.store
            (local.get $q)
            (i32.rem_u
                (i32.add
                    (local.get $offset)
                    (i32.const 1))
                (local.get $capacity))))

    (func $split
        (param $s i32) (param $s_len i32) (param $p i32) (param $p_len i32) (param $f funcref)
        (local $i i32)
        (local $j i32)
        (local $start i32)

        (local.set $start
            (i32.const 0))
        (local.set $i
            (i32.const 0))
        ;; while $i + $p_len <= $s_len
        (loop $loop_i
            (if
                (i32.le_s
                    (i32.add
                        (local.get $i)
                        (local.get $p_len))
                    (local.get $s_len))
                (then
                    (local.set $i
                        (i32.add
                            (local.get $i)
                            (i32.const 1)))
                    (block $check
                        (local.set $j
                            (i32.const 0))
                        (loop $loop_j
                            (if
                                (i32.lt_s
                                    (local.get $j)
                                    (local.get $p_len))
                                (then
                                    (i32.load8_u
                                        (i32.add
                                            (i32.add
                                                (local.get $s)
                                                (local.get $i))
                                            (local.get $j)))
                                    (i32.load8_u
                                        (i32.add
                                            (local.get $p)
                                            (local.get $j)))
                                    (i32.ne)
                                    br_if $check
                                    (local.set $j
                                        (i32.add
                                            (local.get $j)
                                            (i32.const 1)))
                                    br $loop_j)))
                        (i32.add
                            (local.get $s)
                            (local.get $start))
                        (i32.sub
                            (local.get $i)
                            (local.get $start))
                        (table.set
                            (i32.const 0)
                            (local.get $f))
                        (i32.const 0)
                        (call_indirect (type $func_str))
                        (local.set $start
                            (i32.add
                                (local.get $i)
                                (local.get $p_len))))
                    br $loop_i)))
        (i32.add
            (local.get $s)
            (local.get $start))
        (i32.sub
            (local.get $s_len)
            (local.get $start))
        (table.set
            (i32.const 0)
            (local.get $f))
        (i32.const 0)
        (call_indirect (type $func_str)))

    (func $solve_region (param $s i32) (param $s_len i32)
        (local $region-answer i32)
        (call $print-cstr
            (global.get $str_solving))
        (call $native-print
            (local.get $s)
            (local.get $s_len))
        (call $native-print
            (global.get $newlines)
            (i32.const 2))

        (local.set $region-answer
            (i32.const 67))
        (call $print-int
            (local.get $region-answer))
        (call $native-print
            (global.get $newlines)
            (i32.const 2))
        (global.set $answer
            (i32.mul
                (global.get $answer)
                (local.get $region-answer))))

    (global $answer (mut i32)
        (i32.const 1))

    (func $print-digit (param $x i32)
        (i32.store8
            (global.get $write-char)
            (i32.add
                (local.get $x)
                (i32.const 48)))
        (call $native-print
            (global.get $write-char)
            (i32.const 1)))

    (func $print-int (param $x i32)
        (local $p i32)
        (local.set $p
            (i32.const 1))
        (loop $loop
            (if
                (i32.ne
                    (i32.div_u
                        (local.get $x)
                        (i32.mul
                            (local.get $p)
                            (i32.const 10)))
                    (i32.const 0))
                (then
                    (local.set $p
                        (i32.mul
                            (local.get $p)
                            (i32.const 10)))
                    br $loop)))
        (loop $loop
            (i32.div_u
                (local.get $x)
                (local.get $p))
            (call $print-digit)
            (local.set $x
                (i32.rem_u
                    (local.get $x)
                    (local.get $p)))
            (local.set $p
                (i32.div_u
                    (local.get $p)
                    (i32.const 10)))
            (i32.ne
                (local.get $p)
                (i32.const 0))
            br_if $loop))

    (func (export "run")
        (local $input-len i32)

        (global.set $newlines
            (call $allocate
                (global.get $newlines_data_len)))
        (memory.init $newlines_data
            (global.get $newlines)
            (i32.const 0)
            (global.get $newlines_data_len))

        (global.set $write-char
            (call $allocate
                (i32.const 1)))
        (global.set $str_solving
            (call $allocate
                (global.get $str_solving_data_len)))
        (memory.init $str_solving_data
            (global.get $str_solving)
            (i32.const 0)
            (global.get $str_solving_data_len))

        (global.set $input
            (call $allocate
                (i32.const 10000)))
        (local.set $input-len
            (call $native-get-input
                (global.get $input)))
        (call $split
            (global.get $input)
            (local.get $input-len)
            (global.get $newlines)
            (i32.const 2)
            (ref.func $solve_region))
        (global.get $answer)
        (call $print-int)
        (call $native-print
            (global.get $newlines)
            (i32.const 1))))
