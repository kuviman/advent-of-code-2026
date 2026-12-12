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

    (type $pair
        (struct
            (field $x i32)
            (field $y i32)))
    (type $array_pair (array (mut (ref null $pair))))
    (type $queue_pair
        (struct
            (field $offset (mut i32))
            (field $len (mut i32))
            (field $capacity i32)
            (field $data (ref $array_pair))))
    ;; queue repr: idx, len, cap, ...data
    (func $queue_pair_new (param $capacity i32) (result (ref $queue_pair))
        (struct.new $queue_pair
            (i32.const 0)
            (i32.const 0)
            (local.get $capacity)
            (array.new_default $array_pair
                (local.get $capacity))))
    (func $queue_pair_push
        (param $q (ref $queue_pair)) (param $value (ref $pair))
        (array.set $array_pair
            (struct.get $queue_pair $data
                (local.get $q))
            (i32.rem_u
                (i32.add
                    (struct.get $queue_pair $offset
                        (local.get $q))
                    (struct.get $queue_pair $len
                        (local.get $q)))
                (struct.get $queue_pair $capacity
                    (local.get $q)))
            (local.get $value))
        (struct.set $queue_pair $len
            (local.get $q)
            (i32.add
                (i32.const 1)
                (struct.get $queue_pair $len
                    (local.get $q)))))

    (func $queue_pair_pop (param $q (ref $queue_pair)) (result (ref null $pair))
        (if
            (i32.eq
                (struct.get $queue_pair $len
                    (local.get $q))
                (i32.const 0))
            (then
                (return
                    (ref.null $pair))))
        (array.get $array_pair
            (struct.get $queue_pair $data
                (local.get $q))
            (struct.get $queue_pair $offset
                (local.get $q)))
        (struct.set $queue_pair $len
            (local.get $q)
            (i32.sub
                (struct.get $queue_pair $len
                    (local.get $q))
                (i32.const 1)))
        (struct.set $queue_pair $offset
            (local.get $q)
            (i32.rem_u
                (i32.add
                    (i32.const 1)
                    (struct.get $queue_pair $offset
                        (local.get $q)))
                (struct.get $queue_pair $capacity
                    (local.get $q)))))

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

    (type $row (array (mut i32)))
    (type $grid (array (mut (ref $row))))

    (func $row_append
        (param $row (ref $row)) (param $value i32) (result (ref $row))
        (local $result (ref $row))
        (local.set $result
            (array.new $row
                (local.get $value)
                (i32.add
                    (array.len
                        (local.get $row))
                    (i32.const 1))))
        (array.copy $row $row
            (local.get $result)
            (i32.const 0)
            (local.get $row)
            (i32.const 0)
            (array.len
                (local.get $row)))
        (local.get $result))

    (func $grid_append
        (param $grid (ref $grid)) (param $row (ref $row)) (result (ref $grid))
        (local $result (ref $grid))
        (local.set $result
            (array.new $grid
                (local.get $row)
                (i32.add
                    (array.len
                        (local.get $grid))
                    (i32.const 1))))
        (array.copy $grid $grid
            (local.get $result)
            (i32.const 0)
            (local.get $grid)
            (i32.const 0)
            (array.len
                (local.get $grid)))
        (local.get $result))

    (func $parse_grid (param $s i32) (param $s_len i32) (result (ref $grid))
        (local $grid (ref $grid))
        (local $row (ref $row))
        (local $c i32)
        (local.set $grid
            (array.new_fixed $grid 0))
        (local.set $row
            (array.new_fixed $row 0))
        (loop $loop (result (ref $grid))
            (if
                (i32.eq
                    (local.get $s_len)
                    (i32.const 0))
                (then
                    (return
                        (local.get $grid))))
            (local.set $c
                (i32.load8_u
                    (local.get $s)))
            (if
                (i32.eq
                    (local.get $c)
                    (i32.const 10))
                (then
                    (call $grid_append
                        (local.get $grid)
                        (local.get $row))
                    (local.set $grid)
                    (local.set $row
                        (array.new_fixed $row 0)))
                (else
                    (call $row_append
                        (local.get $row)
                        (local.get $c))
                    (local.set $row)))
            (local.set $s
                (i32.add
                    (local.get $s)
                    (i32.const 1)))
            (local.set $s_len
                (i32.sub
                    (local.get $s_len)
                    (i32.const 1)))
            (br $loop)))

    (func $grid_new
        (param $rows i32) (param $cols i32) (param $value i32) (result (ref $grid))
        (local $grid (ref $grid))
        (local.set $grid
            (array.new_fixed $grid 0))
        (loop $row_loop
            (if
                (i32.ne
                    (local.get $rows)
                    (i32.const 0))
                (then
                    (call $grid_append
                        (local.get $grid)
                        (array.new $row
                            (local.get $value)
                            (local.get $cols)))
                    (local.set $grid)
                    (local.set $rows
                        (i32.sub
                            (local.get $rows)
                            (i32.const 1)))
                    (br $row_loop))))
        (local.get $grid))

    (func $bfs
        (param $grid (ref $grid)) (param $i i32) (param $j i32) (result i32)
        (local $q (ref $queue_pair))
        (local $rows i32)
        (local $cols i32)
        (local $distances (ref $grid))
        (local $cur_distance i32)
        (local $c i32)
        (local $pos (ref $pair))
        (local $dir i32)
        (local $dir_di i32)
        (local $dir_dj i32)
        (local $ni i32)
        (local $nj i32)
        (local.set $rows
            (array.len
                (local.get $grid)))
        (local.set $cols
            (array.len
                (array.get $grid
                    (local.get $grid)
                    (i32.const 0))))
        (local.set $distances
            (call $grid_new
                (local.get $rows)
                (local.get $cols)
                (i32.const -1)))
        (local.set $q
            (call $queue_pair_new
                (i32.mul
                    (local.get $rows)
                    (local.get $cols))))
        (call $queue_pair_push
            (local.get $q)
            (struct.new $pair
                (local.get $i)
                (local.get $j)))
        (array.set $row
            (array.get $grid
                (local.get $distances)
                (local.get $i))
            (local.get $j)
            (i32.const 0))
        (; (call $native-print
            (global.get $newlines)
            (i32.const 1)) ;)
        (loop $bfs_loop (result i32)
            (local.set $pos
                (ref.as_non_null
                    (call $queue_pair_pop
                        (local.get $q))))
            (local.set $i
                (struct.get $pair $x
                    (local.get $pos)))
            (local.set $j
                (struct.get $pair $y
                    (local.get $pos)))
            (; (call $print-int
                (local.get $i))
            (call $print-int
                (local.get $j))
            (call $native-print
                (global.get $newlines)
                (i32.const 1)) ;)
            (local.set $c
                (array.get $row
                    (array.get $grid
                        (local.get $grid)
                        (local.get $i))
                    (local.get $j)))
            (local.set $cur_distance
                (array.get $row
                    (array.get $grid
                        (local.get $distances)
                        (local.get $i))
                    (local.get $j)))
            (if
                (i32.eq
                    (local.get $c)
                    (i32.const 83))
                (then
                    (return
                        (local.get $cur_distance))))
            (local.set $dir
                (i32.const 0))
            (local.set $dir_di
                (i32.const 1))
            (local.set $dir_dj
                (i32.const 0))
            (loop $dir_loop
                (if
                    (i32.lt_u
                        (local.get $dir)
                        (i32.const 4))
                    (then
                        (local.set $ni
                            (i32.add
                                (local.get $i)
                                (local.get $dir_di)))
                        (local.set $nj
                            (i32.add
                                (local.get $j)
                                (local.get $dir_dj)))
                        (if
                            (i32.and
                                (i32.lt_u
                                    (local.get $ni)
                                    (local.get $rows))
                                (i32.lt_u
                                    (local.get $nj)
                                    (local.get $cols)))
                            (then
                                (if
                                    (i32.eq
                                        (array.get $row
                                            (array.get $grid
                                                (local.get $distances)
                                                (local.get $ni))
                                            (local.get $nj))
                                        (i32.const -1))
                                    (i32.ne
                                        (array.get $row
                                            (array.get $grid
                                                (local.get $grid)
                                                (local.get $ni))
                                            (local.get $nj))
                                        (i32.const 35))
                                    (i32.and)
                                    (then
                                        (array.set $row
                                            (array.get $grid
                                                (local.get $distances)
                                                (local.get $ni))
                                            (local.get $nj)
                                            (i32.add
                                                (local.get $cur_distance)
                                                (i32.const 1)))
                                        (call $queue_pair_push
                                            (local.get $q)
                                            (struct.new $pair
                                                (local.get $ni)
                                                (local.get $nj)))))))
                        (local.get $dir_di)
                        (i32.sub
                            (i32.const 0)
                            (local.get $dir_dj))
                        (local.set $dir_di)
                        (local.set $dir_dj)
                        (local.set $dir
                            (i32.add
                                (local.get $dir)
                                (i32.const 1)))
                        (br $dir_loop))))
            (br $bfs_loop)))

    (func $solve_grid (param $grid (ref $grid)) (result i32)
        (local $i i32)
        (local $j i32)
        (local $row (ref $row))
        (local $result i32)
        (local.set $i
            (i32.const 0))
        (local.set $result
            (i32.const 0))
        (loop $loop_i
            (if
                (i32.lt_u
                    (local.get $i)
                    (array.len
                        (local.get $grid)))
                (then
                    (local.set $j
                        (i32.const 0))
                    (local.set $row
                        (array.get $grid
                            (local.get $grid)
                            (local.get $i)))
                    (loop $loop_j
                        (if
                            (i32.lt_u
                                (local.get $j)
                                (array.len
                                    (local.get $row)))
                            (then
                                (if
                                    (i32.eq
                                        (array.get $row
                                            (local.get $row)
                                            (local.get $j))
                                        (i32.const 64))
                                    (then
                                        (call $bfs
                                            (local.get $grid)
                                            (local.get $i)
                                            (local.get $j))
                                        (local.set $result
                                            (i32.add
                                                (local.get $result)))))
                                (local.set $j
                                    (i32.add
                                        (local.get $j)
                                        (i32.const 1)))
                                br $loop_j)))
                    (local.set $i
                        (i32.add
                            (local.get $i)
                            (i32.const 1)))
                    br $loop_i)))
        (local.get $result))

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

        (call $parse_grid
            (local.get $s)
            (local.get $s_len))
        (call $solve_grid)
        (local.set $region-answer)
        (call $print-int
            (local.get $region-answer)
            (i64.extend_i32_u))
        (call $native-print
            (global.get $newlines)
            (i32.const 2))
        (global.set $answer
            (i64.mul
                (global.get $answer)
                (local.get $region-answer)
                (i64.extend_i32_u))))

    (global $answer (mut i64)
        (i64.const 1))

    (func $print-digit (param $x i32)
        (i32.store8
            (global.get $write-char)
            (i32.add
                (local.get $x)
                (i32.const 48)))
        (call $native-print
            (global.get $write-char)
            (i32.const 1)))

    (func $print-int (param $x i64)
        (local $p i64)
        (local.set $p
            (i64.const 1))
        (loop $loop
            (if
                (i64.ne
                    (i64.div_u
                        (local.get $x)
                        (i64.mul
                            (local.get $p)
                            (i64.const 10)))
                    (i64.const 0))
                (then
                    (local.set $p
                        (i64.mul
                            (local.get $p)
                            (i64.const 10)))
                    br $loop)))
        (loop $loop
            (i64.div_u
                (local.get $x)
                (local.get $p))
            (i32.wrap_i64)
            (call $print-digit)
            (local.set $x
                (i64.rem_u
                    (local.get $x)
                    (local.get $p)))
            (local.set $p
                (i64.div_u
                    (local.get $p)
                    (i64.const 10)))
            (i64.ne
                (local.get $p)
                (i64.const 0))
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
