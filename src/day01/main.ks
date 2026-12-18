include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

# debug.println(input);
let mut ids = ArrayList.new[Int]();
for line in input |> String.lines do (
    if line == "" then continue;
    let id :: Int = parse(line);
    &mut ids |> ArrayList.push_back(id);
);
debug.println(&ids);
const OccurencePair = type {
    .occurences :: Int,
    .id :: Int,
};
let mut occurences = ArrayList.new[OccurencePair]();
for &id in &ids |> ArrayList.iter_todo_rename do (
    while id >= &occurences |> ArrayList.length do (
        &mut occurences |> ArrayList.push_back({
            .occurences = 0,
            .id = &occurences |> ArrayList.length,
        });
    );
    occurences.mut[id].occurences += 1;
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
for (pair :: OccurencePair) in (
    occurences
        |> ArrayList.into_iter
        |> std.iter.filter((pair :: &OccurencePair) => pair^.occurences != 0)
        |> std.iter.limit(3)
) do (
    debug.println(pair);
    result *= pair.id;
);
debug.println(result);

stdout.println(to_string(&result));
