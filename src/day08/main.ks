include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

let {
    seed,
    password_start,
    password_length,
} :: { String, Int, Int } = (
    let mut seed :: Option[String] = :None;
    let mut password_start :: Option[Int] = :None;
    let mut password_length :: Option[Int] = :None;

    for line in String.lines(input) do (
        if line |> String.strip_prefix("Seed: ") is :Some s then (
            seed = :Some s;
            continue;
        );
        if line |> String.strip_prefix("Password start: ") is :Some s then (
            password_start = :Some parse(s);
            continue;
        );
        if line |> String.strip_prefix("Password length: ") is :Some s then (
            password_length = :Some parse(s);
            continue;
        );
    );
    {
        seed |> Option.unwrap[String],
        (password_start |> Option.unwrap[Int]) - 1 + (match part with (
            | :Part1 => 0
            | :Part2 => 100000000000000
        )),
        password_length |> Option.unwrap[Int],
    }
);

let length_after_iteration = (iteration :: Int) -> Int => (
    String.length(seed)
    + (1 + iteration) * iteration / 2
);

module:
let find_char = (position :: Int) -> Char => with_return (
    if position < String.length(seed) then (
        return String.at(seed, position);
    );
    # seed + (1 + 2 + ... + iteration) > position
    let iteration = (
        let mut surely_not_enough = 0;
        let mut surely_enough = 100000000;
        while surely_enough - surely_not_enough > 1 do (
            let mid = (surely_enough + surely_not_enough) / 2;
            let length_after_mid_iteration = length_after_iteration(mid);;
            if length_after_mid_iteration > position then (
                surely_enough = mid;
            ) else (
                surely_not_enough = mid;
            );
        );
        surely_enough
    );
    print("iteration for ");
    print(to_string(&position));
    print(" = ");
    debug.println(iteration);
    let relative_position = position - length_after_iteration(iteration - 1);
    find_char(iteration - 1 + (iteration - relative_position - 1))
);

let mut password = "";
for i in 0..password_length do (
    let c = find_char(password_start + i);
    password = String.concat(password, to_string(&c));
);

print("answer = ");
println(password);
