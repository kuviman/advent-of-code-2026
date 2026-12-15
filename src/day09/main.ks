include "../common.ks";
include "../linear_algebra/_lib.ks";
let { .part, .input } :: Input = read_input(__FILE__);

module:

let mut map = input
    |> String.lines
    |> std.iter.filter(line => line^ != "")
    |> std.iter.map(line => line |> String.iter_todo_rename |> ArrayList.from_iter)
    |> ArrayList.from_iter[_];
let map_rows = &map |> ArrayList.length;
let map_cols = &map.[0] |> ArrayList.length;

for row in 0..map_rows do (
    for col in 0..map_cols do (
        let mut char = map.[row].[col];
        if char == '·' then (char = '.');
        if char == '█' then (char = '#');
        if char == '┃' then (char = '|');
        if char == '━' then (char = '-');
        if char == '┗' then (char = 'L');
        if char == '┛' then (char = 'J');
        if char == '┏' then (char = 'F');
        if char == '┓' then (char = '7');
        map.mut[row].mut[col] = char;
    );
);

let print_map = () => (
    for row in &map |> ArrayList.iter_todo_rename do (
        for &char in row |> ArrayList.iter_todo_rename do (
            if char == '.' then print("·");
            if char == '#' then print("█");
            if char == '|' then print("┃");
            if char == '-' then print("━");
            if char == 'L' then print("┗");
            if char == 'J' then print("┛");
            if char == 'F' then print("┏");
            if char == '7' then print("┓");
        );
        println("");
    );
);
print_map();

let mut number_of_walls = 0;
for row in 0..map_rows do (
    for col in 0..map_cols do (
        if map.[row].[col] == '#' then (
            number_of_walls += 1;
        );
    );
);

const Action = newtype {
    .pos :: Vec2,
    .char :: Char,
};
let mut actions = ArrayList.new();

const Savepoint = Int;

let save = () -> Savepoint => (
    &actions |> ArrayList.length
);

let revert = (savepoint :: Savepoint) => (
    while &actions |> ArrayList.length > savepoint do (
        let action = &mut actions
            |> ArrayList.pop_back()
            |> Option.unwrap;
        map.mut[action.pos.0].mut[action.pos.1] = '.';
    );
);

let perform = (action :: Action) => (
    # debug.println(action);
    map.mut[action.pos.0].mut[action.pos.1] = action.char;
    &mut actions |> ArrayList.push_back(action);
);

let char_at = ({ row, col } :: Vec2) -> Char => (
    if row < 0 or col < 0 or row >= map_rows or col >= map_cols then (
        '#'
    ) else (
        map.[row].[col]
    )
);

const Direction = newtype oneof (
    | :Up
    | :Right
    | :Down
    | :Left
);
impl Direction as module (
    const all = () -> std.iter.Iterable[Direction] => {
        .iter = f => (
            f(:Up);
            f(:Right);
            f(:Down);
            f(:Left);
        ),
    };
    const to_vec = (self :: Direction) -> Vec2 => (
        match self with (
            | :Up => { -1, 0 }
            | :Right => { 0, 1 }
            | :Down => { 1, 0 }
            | :Left => { 0, -1 }
        )
    );
    const opposite = (self :: Direction) -> Direction => (
        match self with (
            | :Up => :Down
            | :Right => :Left
            | :Down => :Up
            | :Left => :Right
        )
    );
    const index = (self :: Direction) -> Int => (
        match self with (
            | :Up => 0
            | :Right => 1
            | :Down => 2
            | :Left => 3
        )
    );
    const from_index = (index :: Int) -> Direction => with_return (
        if index == 0 then return :Up;
        if index == 1 then return :Right;
        if index == 2 then return :Down;
        if index == 3 then return :Left;
        panic("unreachable")
    );
);

const Mask = newtype { .bitmask :: Int };
impl Mask as module (
    const empty = () -> Mask => { .bitmask = 0 };
    const single = (direction :: Direction) -> Mask => (
        { .bitmask = std.op.bit_shift_left(1, Direction.index(direction)) }
    );
    const union = (a :: Mask, b :: Mask) -> Mask => {
        .bitmask = std.op.bit_or(a.bitmask, b.bitmask),
    };
    const double = (a :: Direction, b :: Direction) -> Mask => (
        union(single(a), single(b))
    );
    const all = () -> Mask => {
        .bitmask = 15,
    };
    const add = (self :: &mut Mask, direction :: Direction) => (
        self^ = union(self^, single(direction));
    );
    const contains = (self :: &Mask, direction :: Direction) -> Bool => with_return (
        std.op.bit_and(self^.bitmask, single(direction).bitmask) != 0
    );
    const is_same = (a :: &Mask, b :: &Mask) -> Bool => (
        a^.bitmask == b^.bitmask
    );
);

const Symbol = newtype {
    .connection_mask :: Mask,
    .char :: Char,
};

const symbols = (
    let mut list = ArrayList.new[Symbol]();
    &mut list |> ArrayList.push_back({
        .char = '.',
        .connection_mask = Mask.all()
    });
    &mut list |> ArrayList.push_back({
        .char = '#',
        .connection_mask = Mask.empty(),
    });
    &mut list |> ArrayList.push_back({
        .char = '-',
        .connection_mask = Mask.double(:Left, :Right),
    });
    &mut list |> ArrayList.push_back({
        .char = '|',
        .connection_mask = Mask.double(:Up, :Down),
    });
    &mut list |> ArrayList.push_back({
        .char = 'F',
        .connection_mask = Mask.double(:Right, :Down),
    });
    &mut list |> ArrayList.push_back({
        .char = 'J',
        .connection_mask = Mask.double(:Left, :Up),
    });
    &mut list |> ArrayList.push_back({
        .char = 'L',
        .connection_mask = Mask.double(:Up, :Right),
    });
    &mut list |> ArrayList.push_back({
        .char = '7',
        .connection_mask = Mask.double(:Left, :Down),
    });
    list
);

const is_connected = (char :: Char, direction :: Direction) -> Bool => (
    let symbol :: &Symbol = with_return (
        for symbol in &symbols |> ArrayList.iter_todo_rename do (
            if symbol^.char == char then return symbol;
        );
        panic("unreachable")
    );
    Mask.contains(&symbol^.connection_mask, direction)
);

let deduce_cell = (pos :: Vec2) => with_return (
    if char_at(pos) != '.' then return;
    let check = (consider_dots) => (
        let mut connection_mask = Mask.empty();
        for direction in Direction.all() do (
            let c = char_at(Vec2.add(pos, Direction.to_vec(direction)));
            if (
                (c != '.' or consider_dots)
                and is_connected(c, Direction.opposite(direction))
            ) then (
                &mut connection_mask |> Mask.add(direction);
            );
        );
        for symbol in &symbols |> ArrayList.iter_todo_rename do (
            if symbol^.char == '.' then continue;
            if symbol^.char == '#' then continue;
            if Mask.is_same(&symbol^.connection_mask, &connection_mask) then (
                perform({
                    .pos,
                    .char = symbol^.char,
                });
                for direction in Direction.all() do (
                    deduce_cell(Vec2.add(pos, Direction.to_vec(direction)));
                );
            );
        );
    );
    check(true);
    check(false);
);

-- literally part1
let stupid_deduce = () => (
    for i in 0..map_rows do (
        print("stupid ");
        debug.println(i);
        for j in 0..map_cols do (
            deduce_cell({ i, j });
        );
    );
);

let check_single_loop = () => with_return (
    let mut pos :: Vec2 = { 0, 0 };
    let mut prev_pos :: Vec2 = { 0, 0 };
    let mut visited_count = 0;
    loop (
        visited_count += 1;
        let next_pos = unwindable find_next (
            for direction in Direction.all() do (
                if not is_connected(char_at(pos), direction) then continue;
                let next_pos = Vec2.add(pos, Direction.to_vec(direction));
                if next_pos.0 == prev_pos.0 and next_pos.1 == prev_pos.1 then continue;
                unwind find_next next_pos;
            );
            panic("failed to find next pos")
        );
        prev_pos = pos;
        pos = next_pos;
        if pos.0 == 0 and pos.1 == 0 then (
            return visited_count == map_rows * map_cols - number_of_walls;
        );
    )
);

unwindable answer (
    module:

    let brute = () => unwindable undo (
        let pos = with_return (
            for i in 0..map_rows do (
                for j in 0..map_cols do (
                    let pos :: Vec2 = { i, j };
                    if char_at(pos) != '.' then continue;
                    return pos;
                )
            );
            -- no remaining dots
            if check_single_loop() then (
                unwind answer ();
            );
            unwind undo ()
        );
        print_map();
        print("bruting at ");
        debug.println(pos);
        for symbol in &symbols |> ArrayList.iter_todo_rename do unwindable symbol_loop (
            if symbol^.char == '.' then continue;
            if symbol^.char == '#' then continue;
            for direction in Direction.all() do (
                let neighbor = char_at(Vec2.add(pos, Direction.to_vec(direction)));
                if neighbor == '.' then (
                    continue;
                );
                let a = is_connected(symbol^.char, direction);
                let b = is_connected(neighbor, Direction.opposite(direction));
                # debug.println({ symbol^.char, direction, a, b } :: { _, _, _, _ });
                if a != b then unwind symbol_loop ();
            );
            print("trying at ");
            debug.print(pos);
            print(" symbol ");
            debug.println(symbol^.char);
            let saved = save();
            perform({ .pos, .char = symbol^.char });
            stupid_deduce();
            brute();
            revert(saved);
        );
    );

    println("123");
    stupid_deduce();
    if part is :Part2 then (
        brute();
    );
);

print_map();

let mut answer = 0;
for row in 0..map_rows do (
    for col in 0..map_cols do (
        let factor = 1 + row + col * 1000;
        let char = char_at({ row, col });
        let char_cost = with_return (
            if char == '.' then continue;
            if char == '#' then continue;
            if char == '#' then continue;
            if char == '|' then return 2;
            if char == '-' then return 3;
            if char == 'F' then return 5;
            if char == '7' then return 7;
            if char == 'L' then return 11;
            if char == 'J' then return 13;
            panic("unknown char")
        );
        answer += char_cost * factor;
    );
);
print("answer = ");
debug.println(answer);
