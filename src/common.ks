const Args = type {
    # TODO enum
    .part1 :: Bool,
    .input_file :: String,
};

const parse_args = () -> Args => (
    let mut part1 = true;
    let mut input_file = "example.txt";
    # debug.println(std.sys.argv());
    for arg in (
        std.sys.argv()
            |> ArrayList.into_iter[String]
            |> std.iter.skip[String](1)
    ) do (
        if arg == "--part1" then (
            part1 = true;
            continue;
        );
        if arg == "--part2" then (
            part1 = false;
            continue;
        );
        input_file = StringMod.concat(arg, ".txt");
    );
    { .part1, .input_file }
);

const Input = type {
    .part1 :: Bool,
    .input :: String,
};
const read_input = (file :: String) -> Input => (
    let { .part1, .input_file } :: Args = parse_args();
    let input = std.fs.read_file(
        std.path.join(
            std.path.dirname(file),
            input_file,
        )
    );
    { .part1, .input }
);
