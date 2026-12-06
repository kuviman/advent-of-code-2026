include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

for case in (
    input
        |> String.split_str("\n\n")
        |> std.iter.filter[String](case => case^ != "")
) do (
    let lines = case
        |> String.lines
        |> std.iter.filter[String](line => line^ != "")
        |> ArrayList.from_iter[String];
    debug.println(lines);
    let n = &lines |> ArrayList.length[String];
    let m = (&lines |> ArrayList.at[String](0))^ |> String.length;
    let max_dj = if part is :Part1 then 1 else n;
    let mut answer = 0;
    const Pos = type {
        .i :: Int,
        .j :: Int,
    };
    let mut trees = ArrayList.new[Pos]();
    for { i, &line } in (
        &lines
            |> ArrayList.iter_todo_rename[String]
            |> std.iter.enumerate[type (&String)]
    ) do (
        for { j, c } in (
            line
                |> String.iter_todo_rename
                |> std.iter.enumerate[Char]
        ) do (
            if c != '#' then continue;
            &mut trees |> ArrayList.push_back[Pos]({ .i, .j });
        );
    );
    for { tree_a_index, &tree_a } in (
        &trees
            |> ArrayList.iter_todo_rename[Pos]
            |> std.iter.enumerate[type (&Pos)]
    ) do (
        for tree_b_index in 0..tree_a_index do (
            let (&tree_b) = &trees |> ArrayList.at[Pos](tree_b_index);
            let { .i, .j } :: Pos = tree_b;
            let di = tree_a.i - i;
            let dj = tree_a.j - j;
            if di < 1 then continue;
            if dj < 0 then continue;
            if part is :Part1 then (
                if dj != 0 then continue;
            );
            let at = (ci :: Int, cj :: Int) -> Bool => with_return (
                let i = i + di * ci + dj * cj;
                let j = j + dj * ci - di * cj;
                if j < 0 or i >= n or j >= m then (
                    return false;
                );
                (&lines |> ArrayList.at[String](i))^
                    |> String.at(j) == '#'
            );
            if at(0, 1) and at(1, 1) then (
                answer += 1;
            );
        );
    );
    print("answer = ");
    debug.println(answer);
);
