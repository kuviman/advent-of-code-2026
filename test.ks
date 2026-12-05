const AOC_DIR = std.path.dirname(__FILE__);
# debug.println(AOC_DIR);
std.sys.chdir(AOC_DIR);

const test = (
    .day :: Int,
    .part1 :: Bool,
    .input :: String,
) => (
    print("Testing day ");
    print(to_string(&day));
    print(" ");
    print(if part1 then "part 1" else "part 2");
    print(", input = ");
    println(input);

    let dir = StringMod.concat("src/day0", to_string(&day));
    let mut cmd = StringMod.concat("kast run ", std.path.join(dir, "main.ks"));
    cmd = StringMod.concat(
        cmd,
        if part1 then " --part1" else " --part2",
    );
    cmd = StringMod.concat(cmd, StringMod.concat(" ", input));
    let expected_answer = std.fs.read_file(std.path.join(
        dir,
        input
            |> StringMod.concat(".answer")
            |> StringMod.concat(if part1 then ".part1" else ".part2")
            |> StringMod.concat(".txt"),
    ))
        |> StringMod.trim;
    let result = std.sys.exec_and_capture_output(cmd);
    print("exec result = ");
    debug.println(result);
    if result.exit_code != 0 then (
        panic("Failed to run");
    );
    let answer = result.stdout |> StringMod.trim;
    if answer != expected_answer then (
        print("expected: ");
        debug.println(expected_answer);
        print("got: ");
        debug.println(answer);
        panic("Failure");
    );
);

const test_all = () => (
    test(.day = 3, .part1 = true, .input = "example");
    test(.day = 3, .part1 = false, .input = "example.part2");
    test(.day = 3, .part1 = true, .input = "input");
    test(.day = 3, .part1 = false, .input = "input");

    test(.day = 4, .part1 = true, .input = "example");
    test(.day = 4, .part1 = false, .input = "example.part2");
    test(.day = 4, .part1 = true, .input = "input");
    test(.day = 4, .part1 = false, .input = "input");
);

test_all();
