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

    (global $part2 i32
        (i32.const 1))
    (global $input (mut i32)
        (i32.const 999))
    (global $newlines (mut i32)
        (i32.const 999))
    (data $newlines_data "\n\n\n\n\n\n\n\n\n\n")
    (global $newlines_data_len i32
        (i32.const 10))

    (global $symbols (mut i32)
        (i32.const 999))
    (global $symbols_data_len i32
        (i32.const 5))
    (data $symbols_data "(), -")
    (global $symbol_open i32
        (i32.const 0))
    (global $symbol_close i32
        (i32.const 1))
    (global $symbol_comma i32
        (i32.const 2))
    (global $symbol_space i32
        (i32.const 3))
    (global $symbol_minus i32
        (i32.const 4))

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
            i32.const 0) func $solve_region $is_shelter $not_wall)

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

    (type $pos
        (struct
            (field $row i32)
            (field $col i32)))
    (type $state (array (mut (ref $pos))))
    (type $array_state (array (mut (ref null $state))))
    (type $queue
        (struct
            (field $offset (mut i32))
            (field $len (mut i32))
            (field $capacity i32)
            (field $data (ref $array_state))))
    (type $row (array (mut i32)))
    (type $grid (array (mut (ref $row))))
    (type $check_pos
        (func (param (ref $grid)) (param $pos (ref $pos)) (result i32)))
    ;; queue repr: idx, len, cap, ...data
    (func $queue_new (param $capacity i32) (result (ref $queue))
        (struct.new $queue
            (i32.const 0)
            (i32.const 0)
            (local.get $capacity)
            (array.new_default $array_state
                (local.get $capacity))))
    (func $queue_push (param $q (ref $queue)) (param $value (ref $state))
        (if
            (i32.eq
                (struct.get $queue $len
                    (local.get $q))
                (struct.get $queue $capacity
                    (local.get $q)))
            (then
                (unreachable)))
        (array.set $array_state
            (struct.get $queue $data
                (local.get $q))
            (i32.rem_u
                (i32.add
                    (struct.get $queue $offset
                        (local.get $q))
                    (struct.get $queue $len
                        (local.get $q)))
                (struct.get $queue $capacity
                    (local.get $q)))
            (local.get $value))
        (struct.set $queue $len
            (local.get $q)
            (i32.add
                (i32.const 1)
                (struct.get $queue $len
                    (local.get $q)))))

    (func $queue_pop (param $q (ref $queue)) (result (ref null $state))
        (if
            (i32.eq
                (struct.get $queue $len
                    (local.get $q))
                (i32.const 0))
            (then
                (return
                    (ref.null $state))))
        (array.get $array_state
            (struct.get $queue $data
                (local.get $q))
            (struct.get $queue $offset
                (local.get $q)))
        (struct.set $queue $len
            (local.get $q)
            (i32.sub
                (struct.get $queue $len
                    (local.get $q))
                (i32.const 1)))
        (struct.set $queue $offset
            (local.get $q)
            (i32.rem_u
                (i32.add
                    (i32.const 1)
                    (struct.get $queue $offset
                        (local.get $q)))
                (struct.get $queue $capacity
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

    (func $state_append
        (param $state (ref $state)) (param $pos (ref $pos)) (result (ref $state))
        (local $result (ref $state))
        (local.set $result
            (array.new $state
                (local.get $pos)
                (i32.add
                    (array.len
                        (local.get $state))
                    (i32.const 1))))
        (array.copy $state $state
            (local.get $result)
            (i32.const 0)
            (local.get $state)
            (i32.const 0)
            (array.len
                (local.get $state)))
        (local.get $result))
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
                    (call $grid_append
                        (local.get $grid)
                        (local.get $row))
                    (return)))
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

    (rec
        (type $map_next (array (mut (ref null $map))))
        (type $map
            (struct
                (field $value (mut i32))
                (field $next (ref $map_next)))))

    (func $map_new (result (ref $map))
        (struct.new $map
            (i32.const 0)
            (array.new $map_next
                (ref.null $map)
                (i32.const 100))))

    (func $map_next_get
        (param $map (ref $map)) (param $c i32) (result (ref null $map))
        (array.get $map_next
            (struct.get $map $next
                (local.get $map))
            (local.get $c)))

    (func $map_next_force
        (param $map (ref $map)) (param $c i32) (result (ref $map))
        (call $map_next_get
            (local.get $map)
            (local.get $c))
        (if
            (ref.is_null)
            (then
                (array.set $map_next
                    (struct.get $map $next
                        (local.get $map))
                    (local.get $c)
                    (call $map_new))))
        (call $map_next_get
            (local.get $map)
            (local.get $c))
        (ref.as_non_null))

    (func $map_set
        (param $map (ref $map)) (param $state (ref $state)) (param $value i32)
        (local $i i32)
        (local $pos (ref $pos))
        (loop $loop
            (if
                (i32.lt_u
                    (local.get $i)
                    (array.len
                        (local.get $state)))
                (then
                    (local.set $pos
                        (array.get $state
                            (local.get $state)
                            (local.get $i)))
                    (local.set $map
                        (call $map_next_force
                            (local.get $map)
                            (struct.get $pos $row
                                (local.get $pos))))
                    (local.set $map
                        (call $map_next_force
                            (local.get $map)
                            (struct.get $pos $col
                                (local.get $pos))))
                    (local.set $i
                        (i32.add
                            (local.get $i)
                            (i32.const 1)))
                    (br $loop))))
        (struct.set $map $value
            (local.get $map)
            (local.get $value)))

    ;; 0 if not found
    (func $map_get
        (param $map (ref $map)) (param $state (ref $state)) (result i32)
        (local $i i32)
        (local $pos (ref $pos))
        (local $next (ref null $map))
        (loop $loop
            (if
                (i32.lt_u
                    (local.get $i)
                    (array.len
                        (local.get $state)))
                (then
                    (local.set $pos
                        (array.get $state
                            (local.get $state)
                            (local.get $i)))
                    (local.set $next
                        (call $map_next_get
                            (local.get $map)
                            (struct.get $pos $row
                                (local.get $pos))))
                    (if
                        (ref.is_null
                            (local.get $next))
                        (then
                            (return
                                (i32.const 0))))
                    (local.set $map
                        (ref.as_non_null
                            (local.get $next)))
                    ;; copypasta for col
                    (local.set $next
                        (call $map_next_get
                            (local.get $map)
                            (struct.get $pos $col
                                (local.get $pos))))
                    (if
                        (ref.is_null
                            (local.get $next))
                        (then
                            (return
                                (i32.const 0))))
                    (local.set $map
                        (ref.as_non_null
                            (local.get $next)))
                    (local.set $i
                        (i32.add
                            (local.get $i)
                            (i32.const 1)))
                    (br $loop))))
        (struct.get $map $value
            (local.get $map)))

    (func $char_at
        (param $grid (ref $grid)) (param $pos (ref $pos)) (result i32)
        (array.get $grid
            (local.get $grid)
            (struct.get $pos $row
                (local.get $pos)))
        (array.get $row
            (struct.get $pos $col
                (local.get $pos))))

    (func $is_shelter
        (param $grid (ref $grid)) (param $pos (ref $pos)) (result i32)
        (call $char_at
            (local.get $grid)
            (local.get $pos))
        (i32.eq
            (i32.const 83)))

    (func $not_wall
        (param $grid (ref $grid)) (param $pos (ref $pos)) (result i32)
        (call $char_at
            (local.get $grid)
            (local.get $pos))
        (i32.ne
            (i32.const 35)))

    (func $is_final
        (param $grid (ref $grid)) (param $state (ref $state)) (result i32)
        (call $check_state
            (local.get $grid)
            (local.get $state)
            (ref.func $is_shelter)))

    (func $is_valid
        (param $grid (ref $grid)) (param $state (ref $state)) (result i32)
        (call $check_state
            (local.get $grid)
            (local.get $state)
            (ref.func $not_wall)))

    (func $check_state
        (param $grid (ref $grid)) (param $state (ref $state)) (param $f funcref) (result i32)
        (local $i i32)
        (loop $loop
            (if
                (i32.lt_u
                    (local.get $i)
                    (array.len
                        (local.get $state)))
                (then
                    (local.get $grid)
                    (array.get $state
                        (local.get $state)
                        (local.get $i))
                    (table.set
                        (i32.const 0)
                        (local.get $f))
                    (i32.const 0)
                    (call_indirect (type $check_pos))
                    (if
                        (i32.eq
                            (i32.const 0))
                        (then
                            (return
                                (i32.const 0))))
                    (local.set $i
                        (i32.add
                            (local.get $i)
                            (i32.const 1)))
                    br $loop)))
        (i32.const 1))

    (func $move
        (param $grid (ref $grid)) (param $state (ref $state)) (param $di i32) (param $dj i32) (result (ref $state))
        (local $res (ref $state))
        (local $pos (ref $pos))
        (local $new_pos (ref $pos))
        (local $i i32)
        (local.set $res
            (array.new $state
                (struct.new $pos
                    (i32.const -1)
                    (i32.const -1))
                (array.len
                    (local.get $state))))
        (loop $loop
            (if
                (i32.lt_u
                    (local.get $i)
                    (array.len
                        (local.get $state)))
                (then
                    (local.set $pos
                        (array.get $state
                            (local.get $state)
                            (local.get $i)))
                    (local.set $new_pos
                        (struct.new $pos
                            (i32.add
                                (struct.get $pos $row
                                    (local.get $pos))
                                (local.get $di))
                            (i32.add
                                (struct.get $pos $col
                                    (local.get $pos))
                                (local.get $dj))))
                    (array.set $state
                        (local.get $res)
                        (local.get $i)
                        (if (result (ref $pos))
                            (call $not_wall
                                (local.get $grid)
                                (local.get $new_pos))
                            (then
                                (local.get $new_pos))
                            (else
                                (local.get $pos))))
                    (local.set $i
                        (i32.add
                            (local.get $i)
                            (i32.const 1)))
                    br $loop)))
        (local.get $res))

    (func $print-newline
        (call $native-print
            (global.get $newlines)
            (i32.const 1)))
    (func $print-symbol (param $i i32)
        (call $native-print
            (i32.add
                (global.get $symbols)
                (local.get $i))
            (i32.const 1)))
    (func $print-comma
        (call $print-symbol
            (global.get $symbol_comma)))
    (func $print-minus
        (call $print-symbol
            (global.get $symbol_minus)))
    (func $print-open
        (call $print-symbol
            (global.get $symbol_open)))
    (func $print-close
        (call $print-symbol
            (global.get $symbol_close)))
    (func $print-space
        (call $print-symbol
            (global.get $symbol_space)))

    (func $print-pos (param $pos (ref $pos))
        (call $print-open)
        (call $print-int
            (struct.get $pos $row
                (local.get $pos))
            (i64.extend_i32_u))
        (call $print-space)
        (call $print-int
            (struct.get $pos $col
                (local.get $pos))
            (i64.extend_i32_u))
        (call $print-close))
    (func $print-state (param $state (ref $state))
        (local $i i32)
        (loop $loop
            (if
                (i32.lt_u
                    (local.get $i)
                    (array.len
                        (local.get $state)))
                (then
                    (if
                        (i32.ne
                            (local.get $i)
                            (i32.const 0))
                        (then
                            (call $print-comma)))
                    (array.get $state
                        (local.get $state)
                        (local.get $i))
                    (call $print-pos)
                    (local.set $i
                        (i32.add
                            (local.get $i)
                            (i32.const 1)))
                    br $loop))))

    (func $abs_i32 (param $x i32) (result i32)
        (if (result i32)
            (i32.gt_s
                (local.get $x)
                (i32.const 0))
            (then
                (local.get $x))
            (else
                (i32.sub
                    (i32.const 0)
                    (local.get $x)))))

    (func $bfs
        (param $grid (ref $grid)) (param $state (ref $state)) (param $final_state (ref $state)) (result i32)
        (local $q (ref $queue))
        (local $distances (ref $map))
        (local $cur_distance i32)
        (local $dir i32)
        (local $dir_di i32)
        (local $dir_dj i32)
        (local $new_state (ref $state))
        (local $new_dist i32)
        (local.set $distances
            (call $map_new))
        (local.set $q
            (call $queue_new
                (i32.const 1000000)))
        (call $queue_push
            (local.get $q)
            (local.get $state))
        (call $map_set
            (local.get $distances)
            (local.get $state)
            (i32.const 1))
        (call $queue_push
            (local.get $q)
            (local.get $final_state))
        (call $map_set
            (local.get $distances)
            (local.get $final_state)
            (i32.const -1))
        (loop $bfs_loop (result i32)
            (local.set $state
                (ref.as_non_null
                    (call $queue_pop
                        (local.get $q))))
            (local.set $cur_distance
                (call $map_get
                    (local.get $distances)
                    (local.get $state)))
            (;(call $print-state
                (local.get $state))
            (call $print-space)
            (call $print-int
                (local.get $cur_distance)
                (i64.extend_i32_s))
            (call $print-newline);)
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
                        (local.set $new_state
                            (call $move
                                (local.get $grid)
                                (local.get $state)
                                (local.get $dir_di)
                                (local.get $dir_dj)))
                        (local.set $new_dist
                            (call $map_get
                                (local.get $distances)
                                (local.get $new_state)))
                        (if
                            (i32.eq
                                (local.get $new_dist)
                                (i32.const 0))
                            (then
                                (call $map_set
                                    (local.get $distances)
                                    (local.get $new_state)
                                    (i32.add
                                        (local.get $cur_distance)
                                        (if (result i32)
                                            (i32.lt_s
                                                (local.get $cur_distance)
                                                (i32.const 0))
                                            (then
                                                (i32.const -1))
                                            (else
                                                (i32.const 1)))))
                                (call $queue_push
                                    (local.get $q)
                                    (local.get $new_state)))
                            (else
                                (if
                                    (i32.lt_s
                                        (local.get $new_dist)
                                        (i32.const 0))
                                    (i32.lt_s
                                        (local.get $cur_distance)
                                        (i32.const 0))
                                    (i32.ne)
                                    (then
                                        (call $abs_i32
                                            (local.get $new_dist))
                                        (call $abs_i32
                                            (local.get $cur_distance))
                                        (i32.add)
                                        (i32.sub
                                            (i32.const 1))
                                        (return)))))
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
        (local $start_state (ref $state))
        (local $final_state (ref $state))
        (local $row (ref $row))
        (local $result i32)
        (local $pos (ref $pos))
        (local.set $i
            (i32.const 0))
        (local.set $result
            (i32.const 0))
        (local.set $start_state
            (array.new_fixed $state 0))
        (local.set $final_state
            (array.new_fixed $state 0))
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
                                        (i32.const 83))
                                    (then
                                        (local.set $pos
                                            (struct.new $pos
                                                (local.get $i)
                                                (local.get $j)))
                                        (local.set $final_state
                                            (call $state_append
                                                (local.get $final_state)
                                                (local.get $pos)))))
                                (if
                                    (i32.eq
                                        (array.get $row
                                            (local.get $row)
                                            (local.get $j))
                                        (i32.const 64))
                                    (then
                                        (local.set $pos
                                            (struct.new $pos
                                                (local.get $i)
                                                (local.get $j)))
                                        (local.set $start_state
                                            (call $state_append
                                                (local.get $start_state)
                                                (local.get $pos)))))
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
        (if (result i32)
            (global.get $part2)
            (then
                (call $bfs
                    (local.get $grid)
                    (local.get $start_state)
                    (local.get $final_state)))
            (else
                (local.get $result))))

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
        (if
            (i64.lt_s
                (local.get $x)
                (i64.const 0))
            (then
                (call $print-minus)
                (local.set $x
                    (i64.sub
                        (i64.const 0)
                        (local.get $x)))))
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

        (global.set $symbols
            (call $allocate
                (global.get $symbols_data_len)))
        (memory.init $symbols_data
            (global.get $symbols)
            (i32.const 0)
            (global.get $symbols_data_len))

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
