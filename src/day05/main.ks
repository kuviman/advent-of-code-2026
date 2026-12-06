include "../common.ks";
let { .part1, .input } :: Input = read_input(__FILE__);

const Queue = std.collections.Queue;

const Button = newtype oneof(
    | :Append Int
    | :Multiply Int
    | :Divide Int
    | :Replace { .from :: Int, .into :: Int }
    | :Octal
    | :Backspace
);

const press_button = (state :: Int, button :: &Button) -> Int => (
    let new = match button^ with (
        | :Append x => state * 10 + x
        | :Multiply x => state * x
        | :Divide x => state / x
        | :Replace { .from, .into } => (
            let mut result = 0;
            let mut state = state;
            let mut pow = 1;
            loop (
                let digit = state % 10;
                let replaced_digit = if digit == from then into else digit;
                result += replaced_digit * pow;
                state /= 10;
                pow *= 10;
                if state == 0 then break;
            );
            result
        )
        | :Octal => (
            let mut result = 0;
            let mut state = state;
            let mut pow = 1;
            while state > 0 do (
                result += state % 8 * pow;
                pow *= 10;
                state /= 8;
            );
            result
        )
        | :Backspace => state / 10
    );
    let result = if new >= 10000 then state else new;
    @comment_out (
        print("press ");
        debug.print(button^);
        print(": ");
        debug.print(state);
        print(" -> ");
        debug.println(result);
    );
    result
);

const parse_button = (s :: String) -> Button => with_return (
    # print("parsing button: ");
    # debug.println(s);
    let c1 = StringMod.at(s, 1);
    if c1 == '*' then (
        return :Multiply parse(StringMod.substring(s, 2, 1));
    );
    if c1 == '/' then (
        return :Divide parse(StringMod.substring(s, 2, 1));
    );
    if c1 == 'o' then (
        return :Octal;
    );
    if c1 == 'b' then (
        return :Backspace;
    );
    if StringMod.at(s, 2) == '-' then (
        return :Replace {
            .from = parse(StringMod.substring(s, 1, 1)),
            .into = parse(StringMod.substring(s, 4, 1)),
        };
    );
    :Append parse(StringMod.substring(s, 1, 1))
);

let buttons = input
    |> StringMod.trim
    |> StringMod.split(' ')
    |> std.iter.map(parse_button)
    |> ArrayList.from_iter;

print("parsed buttons: ");
debug.println(&buttons);

let mut queue = Queue.new();
let mut distances = ArrayList.new();
let visit = (state :: Int, distance :: Int) => (
    while state >= &distances |> ArrayList.length do (
        &mut distances |> ArrayList.push_back(-1);
    );
    let state_distance = &mut distances |> ArrayList.at_mut(state);
    if state_distance^ == -1 then (
        state_distance^ = distance;
        &mut queue |> Queue.push(state);
    );
);

visit(0, 0);
let mut answer = 0;
let mut visited_count = 0;
while &mut queue |> Queue.pop is :Some state do (
    visited_count += 1;
    print("visited count = ");
    debug.println(visited_count);
    @comment_out (
        print("visited ");
        debug.println(state);
    );
    answer += state;
    let distance = distances.[state];
    if not part1 or distance < 3 then (
        for button in &buttons |> ArrayList.iter_todo_rename do (
            visit(press_button(state, button), distance + 1);
        );
    );
);

print("answer = ");
debug.println(answer);
