include "../common.ks";
let { .part1, .input } :: Input = read_input(__FILE__);

const map_pattern :: String = "roygbv";
const map_pattern_length = StringMod.length(map_pattern);

const color_index = (c :: Char) -> Int => (
    StringMod.index_of(map_pattern, c)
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
        |> StringMod.iter_todo_rename
        |> ArrayList.from_iter[Char];
    if not part1 then (
        ArrayList.sort_with[Char](&mut program, (&a, &b) => (
            move_distance(0, a) > move_distance(0, b)
        ));
    );
    let mut pos = 0;
    for &c in &program |> ArrayList.iter_todo_rename[Char] do (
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
);

for line in input |> StringMod.lines do (
    if line == "" then continue;
    solve_line(line);
);
