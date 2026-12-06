const AOC_DIR = std.path.dirname(__FILE__);
# debug.println(AOC_DIR);
std.sys.chdir(AOC_DIR);

const PartArg = oneof(
    | :Part1
    | :Part2
);

const test = (
    .day :: Int,
    .part :: PartArg,
    .input :: String,
) => (
    print("Testing day ");
    print(to_string(&day));
    print(" ");
    print(match part with (
        | :Part1 => "part 1"
        | :Part2 => "part 2"
    ));
    print(", input = ");
    println(input);

    let dir = String.concat("src/day0", to_string(&day));
    let mut cmd = String.concat("kast run ", std.path.join(dir, "main.ks"));
    cmd = String.concat(
        cmd,
        match part with (
            | :Part1 => " --part1"
            | :Part2 => " --part2"
        ),
    );
    cmd = String.concat(cmd, String.concat(" ", input));
    let expected_answer = std.fs.read_file(std.path.join(
        dir,
        input
            |> String.concat(".answer")
            |> String.concat(match part with (
                | :Part1 => ".part1"
                | :Part2 => ".part2"
            ))
            |> String.concat(".txt"),
    ))
        |> String.trim;
    let result = std.sys.exec_and_capture_output(cmd);
    print("exec result = ");
    debug.println(result);
    if result.exit_code != 0 then (
        panic("Failed to run");
    );
    let answer = result.stdout |> String.trim;
    if answer != expected_answer then (
        print("expected: ");
        debug.println(expected_answer);
        print("got: ");
        debug.println(answer);
        panic("Failure");
    );
);

const test_all = () => (
    test(.day = 3, .part = :Part1, .input = "example");
    test(.day = 3, .part = :Part2, .input = "example.part2");
    test(.day = 3, .part = :Part1, .input = "input");
    test(.day = 3, .part = :Part2, .input = "input");

    test(.day = 4, .part = :Part1, .input = "example");
    test(.day = 4, .part = :Part2, .input = "example.part2");
    test(.day = 4, .part = :Part1, .input = "input");
    test(.day = 4, .part = :Part2, .input = "input");
);

test_all();
