include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

const map_pattern :: String = "roygbv";
const map_pattern_length = String.length(map_pattern);

const color_index = (c :: Char) -> Int => (
    String.index_of(map_pattern, c)
        |> Option.unwrap
);

const move_distance = (pos :: Int, c :: Char) -> Int => (
    let color_index = color_index(c);
    # (pos + move) % 6 = color_index
    let mut move = (color_index - pos) % map_pattern_length;
    if move <= 0 then (
        move += map_pattern_length;
    );
    move
);

let solve_line = (input :: String) => (
    println("solving...");
    let mut program = input
        |> String.iter_todo_rename
        |> ArrayList.from_iter;
    if part is :Part2 then (
        ArrayList.sort_with(&mut program, (&a, &b) => (
            move_distance(0, a) > move_distance(0, b)
        ));
    );
    let mut pos = 0;
    for &c in &program |> ArrayList.iter_todo_rename do (
        let move = move_distance(pos, c);
        pos += move;
        print("moved ");
        debug.print(move);
        print(" steps after ");
        debug.print(c);
        print(" - to ");
        debug.println(pos);
    );
    print("answer = ");
    debug.println(pos);
    stdout.println(to_string(&pos));
);

for line in input |> String.lines do (
    if line == "" then continue;
    solve_line(line);
);
