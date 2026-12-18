const print = std.io.stderr.print;
const println = std.io.stderr.println;
const stdout = std.io.stdout;

const AOC_DIR = std.path.dirname(__FILE__);
-- debug.println(AOC_DIR);
-- std.sys.chdir(AOC_DIR);

const PartArg = oneof (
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
    let dir = if AOC_DIR == "." then dir else std.path.join(AOC_DIR, dir);
    let kast_bin = if false then (
        -- todo sys.env("KAST_BIN")
        "/home/kuviman/projects/kast-lang/self-host/target/kast.exe"
    ) else (
        "kast"
    );
    let mut cmd = String.concat(
        String.concat(kast_bin, " run "),
        std.path.join(dir, "main.ks"),
    );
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
    let print_exec_result = () => (
        debug.print(cmd);
        print(" exec result = ");
        debug.println(result);
    );
    if result.exit_code != 0 then (
        print_exec_result();
        panic("Failed to run");
    );
    let answer = result.stdout |> String.trim;
    if answer != expected_answer then (
        print_exec_result();
        print("expected: ");
        debug.println(expected_answer);
        print("got: ");
        debug.println(answer);
        panic("Failure");
    );
);

let mut only_example = false;
let mut only_day :: Option[Int] = :None;
for arg in std.sys.argv() |> ArrayList.into_iter |> std.iter.skip(1) do (
    if arg == "--only-example" then (
        only_example = true;
        continue;
    );
    only_day = :Some parse(arg);
);

let mut something_tested = false;

let test_day = (
    day :: Int,
    f :: ((.part :: PartArg, .input :: String) -> ()) -> (),
) => with_return (
    if only_day is :Some only_day then (
        if day != only_day then return;
    );
    f((.part, .input) => (
        something_tested = true;
        test(.day, .part, .input);
    ));
    if not only_example then (
        test(.day, .part = :Part1, .input = "input");
        test(.day, .part = :Part2, .input = "input");
    );
);

let test_all = () => (
    test_day(1, example => (
        example(.part = :Part1, .input = "example");
        example(.part = :Part2, .input = "example");
    ));
    test_day(2, example => (
        example(.part = :Part1, .input = "example");
        example(.part = :Part2, .input = "example.part2");
    ));
    test_day(3, example => (
        example(.part = :Part1, .input = "example");
        example(.part = :Part2, .input = "example.part2");
    ));
    test_day(4, example => (
        example(.part = :Part1, .input = "example");
        example(.part = :Part2, .input = "example.part2");
    ));
);

test_all();

if not something_tested then (
    panic("no tests matched the filter");
);
