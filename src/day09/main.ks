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

let mut number_of_dots = 0;
for row in 0..map_rows do (
    for col in 0..map_cols do (
        if map.[row].[col] == '.' then (
            number_of_dots += 1;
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
        number_of_dots += 1;
        let action = &mut actions
            |> ArrayList.pop_back()
            |> Option.unwrap;
        map.mut[action.pos.0].mut[action.pos.1] = '.';
    );
);

let perform = (action :: Action) => (
    -- debug.println(action);
    map.mut[action.pos.0].mut[action.pos.1] = action.char;
    number_of_dots -= 1;
    -- print_map();
    -- debug.println(number_of_dots);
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

const LineEnd = newtype {
    .pos :: Vec2,
    .direction :: Direction,
};

let opposite_end :: ArrayList[ArrayList[Option[LineEnd]]] = (0..map_rows)
    |> std.iter.map(_ => (
        (0..map_cols)
            |> std.iter.map(_ -> Option[_] => :None)
            |> ArrayList.from_iter
    ))
    |> ArrayList.from_iter;

let find_other_end = (start :: LineEnd) -> LineEnd => (
    let { .pos = mut prev_pos, .direction = mut direction } :: LineEnd = start;
    let mut pos = Vec2.add(prev_pos, Direction.to_vec(direction));
    while char_at(pos) != '.' do (
        if opposite_end.[pos.0].[pos.1] is :Some next_end then (
            direction = next_end.direction;
            pos = next_end.pos;
            prev_pos = Vec2.sub(pos, Direction.to_vec(direction));
        ) else unwindable find_next (
            for next_direction in Direction.all() do (
                if not is_connected(char_at(pos), next_direction) then continue;
                let next_pos = Vec2.add(pos, Direction.to_vec(next_direction));
                if next_pos.0 == prev_pos.0 and next_pos.1 == prev_pos.1 then continue;
                direction = next_direction;
                prev_pos = pos;
                pos = next_pos;
                unwind find_next ();
            );
            panic("failed to find next pos")
        );
    );
    let end :: LineEnd = { .pos, .direction };
    -- TODO caching is bugged but could help performance
    -- opposite_end.[start.pos.0].[start.pos.1] = :Some end;
    @comment_out (
        print("other end of ");
        debug.print(start);
        print(" is ");
        debug.println(end);
    );
    end
);

let deduce_cell = (pos :: Vec2) => with_return (
    if char_at(pos) != '.' then return;
    let mut cant_connect_to :: Option[Vec2] = :None;
    if part is :Part2 then (
        for direction in Direction.all() do (
            let c = char_at(Vec2.add(pos, Direction.to_vec(direction)));
            if c != '.' and is_connected(c, Direction.opposite(direction)) then (
                let other_end = find_other_end({ .pos, .direction });
                cant_connect_to = :Some other_end.pos;
                break;
            );
        );
    );
    let check = (consider_dots) => (
        let mut connection_mask = Mask.empty();
        for direction in Direction.all() do (
            let npos = Vec2.add(pos, Direction.to_vec(direction));
            let c = char_at(npos);
            let can_connect = match cant_connect_to with (
                | :None => true
                | :Some pos => npos.0 != pos.0 or npos.1 != pos.1
            );
            @comment_out (
                print("can connect to ");
                debug.print(direction);
                print(" = ");
                debug.println(can_connect);
            );
            if (
                (can_connect or number_of_dots == 2)
                and (c != '.' or consider_dots)
                and is_connected(c, Direction.opposite(direction))
            ) then (
                &mut connection_mask |> Mask.add(direction);
            );
        );
        @comment_out (
            print("connections at ");
            debug.print(pos);
            print(", consider dots = ");
            debug.print(consider_dots);
            print(" = ");
            for direction in Direction.all() do (
                if Mask.contains(&connection_mask, direction) then (
                    debug.print(direction);
                    print(", ");
                );
            );
            println("");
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
                -- todo deduce ends of merged line
            );
        );
    );
    check(true);
    if char_at(pos) == '.' then check(false);
);

let deduce = () => (
    for i in 0..map_rows do (
        print("deduce ");
        debug.println(i);
        for j in 0..map_cols do (
            deduce_cell({ i, j });
        );
    );
);

deduce();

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
