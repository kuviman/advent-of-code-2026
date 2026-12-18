include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

const range_step = (
    start :: Int,
    end :: Int,
    .step :: Int,
) -> std.iter.Iterable[Int] => {
    .iter = @move consumer => (
        let mut i = start;
        while i < end do (
            consumer(i);
            i += step;
        );
    ),
};

const solve = (pattern :: String) -> Int => with_return (
    @comment_out (
        print("solving ");
        debug.println(pattern);
    );
    for program_length in 1..(String.length(pattern) + 1) do (
        @comment_out (
            print("trying program length = ");
            debug.println(program_length);
        );
        unwindable try_next_program_length (
            for i in 0..program_length do (
                let mut c = '?';
                for pos in range_step(
                    i,
                    String.length(pattern),
                    .step = program_length,
                ) do (
                    let pattern_c = pattern |> String.at(pos);
                    if c == '?' then (
                        c = pattern_c;
                    ) else if pattern_c != '?' and c != pattern_c then (
                        @comment_out (
                            print("at ");
                            debug.print(pos);
                            print(" ");
                            debug.print(c);
                            print(" != ");
                            debug.println(pattern_c);
                        );
                        unwind try_next_program_length ();
                    );
                );
            );
            return program_length;
        );
    );
    std.panic.panic("failed to find solution");
    0
);

let mut answer = 0;
if part is :Part1 then (
    for line in input |> String.lines do (
        if line == "" then continue;
        let line_answer = solve(line);
        print("answer for ");
        debug.print(line);
        print(" = ");
        debug.println(line_answer);
        answer += line_answer;
    );
) else (
    let mut full = "";
    for line in input |> String.lines do (
        full = String.concat(full, line);
    );
    answer += solve(full);
);
print("answer = ");
debug.println(answer);

stdout.println(to_string(&answer));
