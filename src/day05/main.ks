include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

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
    let c1 = String.at(s, 1);
    if c1 == '*' then (
        return :Multiply parse(String.substring(s, 2, 1));
    );
    if c1 == '/' then (
        return :Divide parse(String.substring(s, 2, 1));
    );
    if c1 == 'o' then (
        return :Octal;
    );
    if c1 == 'b' then (
        return :Backspace;
    );
    if String.at(s, 2) == '-' then (
        return :Replace {
            .from = parse(String.substring(s, 1, 1)),
            .into = parse(String.substring(s, 4, 1)),
        };
    );
    :Append parse(String.substring(s, 1, 1))
);

let buttons = input
    |> String.trim
    |> String.split(' ')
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
    if (match part with ( :Part1 => distance < 3 | :Part2 => true )) then (
        for button in &buttons |> ArrayList.iter_todo_rename do (
            visit(press_button(state, button), distance + 1);
        );
    );
);

print("answer = ");
debug.println(answer);
