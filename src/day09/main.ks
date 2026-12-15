include "../common.ks";
include "../linear_algebra/_lib.ks";
let { .part, .input } :: Input = read_input(__FILE__);

module:

let mut map = input
    |> String.lines
    |> std.iter.filter(line => line^ != "")
    |> std.iter.map(line => line |> String.iter_todo_rename |> ArrayList.from_iter)
    |> ArrayList.from_iter;

let map_rows = &map |> ArrayList.length;
let map_cols = &map.[0] |> ArrayList.length;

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
    debug.println(action);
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

const Mask = ArrayList[Direction];
impl Mask as module (
    const empty = () -> Mask => ArrayList.new();
    const single = (direction :: Direction) -> Mask => (
        let mut mask = ArrayList.new();
        &mut mask |> ArrayList.push_back(direction);
        mask
    );
    const double = (a :: Direction, b :: Direction) -> Mask => (
        let mut mask = ArrayList.new();
        &mut mask |> ArrayList.push_back(a);
        &mut mask |> ArrayList.push_back(b);
        mask
    );
    const all = () -> Mask => (
        let mut mask = ArrayList.new[Direction]();
        &mut mask |> ArrayList.push_back(:Up);
        &mut mask |> ArrayList.push_back(:Right);
        &mut mask |> ArrayList.push_back(:Down);
        &mut mask |> ArrayList.push_back(:Left);
        mask
    );
    const add = (self :: &mut Mask, direction :: Direction) => (
        self |> ArrayList.push_back(direction);
    );
    const contains = (self :: &Mask, direction :: Direction) -> Bool => with_return (
        let direction = Direction.index(direction);
        for &d in self |> ArrayList.iter_todo_rename do (
            if Direction.index(d) == direction then return true;
        );
        false
    );
    const to_bitmask = (self :: &Mask) -> Int => (
        let mut result = 0;
        for &d in self |> ArrayList.iter_todo_rename do (
            let mut p = 1;
            for _ in 0..Direction.index(d) do (
                p *= 2;
            );
            result += p;
        );
        result
    );
    const is_same = (a :: &Mask, b :: &Mask) -> Bool => (
        to_bitmask(a) == to_bitmask(b)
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

const directions :: ArrayList[Vec2] = (
    let mut list = ArrayList.new[Vec2]();
    &mut list |> ArrayList.push_back({ -1, 0 });
    &mut list |> ArrayList.push_back({ 0, 1 });
    &mut list |> ArrayList.push_back({ 1, 0 });
    &mut list |> ArrayList.push_back({ 0, -1 });
    list
);

let deduce_cell = (pos :: Vec2) => with_return (
    if char_at(pos) != '.' then return;
    let check = (consider_dots) => (
        let mut connection_mask = Mask.empty();
        for ({ i, &direction } :: { _, _ }) in (
            &directions
                |> ArrayList.iter_todo_rename
                |> std.iter.enumerate
        ) do (
            let c = char_at(Vec2.add(pos, direction));
            if (
                (c != '.' or consider_dots)
                and is_connected(c, Direction.from_index((i + 2) % 4))
            ) then (
                &mut connection_mask |> Mask.add(Direction.from_index(i));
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
                for &direction in &directions |> ArrayList.iter_todo_rename do (
                    deduce_cell(Vec2.add(pos, direction));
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
        for j in 0..map_cols do (
            deduce_cell({ i, j });
        );
    );
);

stupid_deduce();

let print_map = () => (
    for row in &map |> ArrayList.iter_todo_rename do (
        for char in row |> ArrayList.iter_todo_rename do (
            print(to_string(char));
        );
        println("");
    );
);

print_map();
