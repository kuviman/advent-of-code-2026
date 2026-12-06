include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

# debug.println(input);
let mut ids = ArrayList.new[Int]();
for line in input |> String.lines do (
    if line == "" then continue;
    let id :: Int = parse(line);
    &mut ids |> ArrayList.push_back[Int](id);
);
debug.println(&ids);
const OccurencePair = type {
    .occurences :: Int,
    .id :: Int,
};
let mut occurences = ArrayList.new[OccurencePair]();
for &id in &ids |> ArrayList.iter_todo_rename[Int] do (
    while id >= &occurences |> ArrayList.length[OccurencePair] do (
        &mut occurences |> ArrayList.push_back[OccurencePair]({
            .occurences = 0,
            .id = &occurences |> ArrayList.length[OccurencePair],
        });
    );
    let pair = &mut occurences |> ArrayList.at_mut[OccurencePair](id);
    pair^.occurences += 1;
);
# debug.println(&occurences);
&mut occurences |> ArrayList.sort_with[OccurencePair](
    if part is :Part1 then (
        (a, b) => a^.occurences > b^.occurences
    ) else (
        (a, b) => a^.occurences < b^.occurences
    )
);
let mut result = 1;
for pair in (
    occurences
        |> ArrayList.into_iter[OccurencePair]
        |> std.iter.filter[OccurencePair](pair => pair^.occurences != 0)
        |> std.iter.limit[OccurencePair](3)
) do (
    debug.println(pair);
    result *= pair.id;
);
debug.println(result);
