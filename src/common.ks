const print = std.io.stderr.print;
const println = std.io.stderr.println;
const stdout = std.io.stdout;

const PartArg = type oneof (
    | :Part1
    | :Part2
);

const Args = type {
    .part :: PartArg,
    .input_file :: String,
};

const parse_args = () -> Args => (
    let mut part :: PartArg = :Part1;
    let mut input_file = "example.txt";
    # debug.println(std.sys.argv());
    for arg in (
        std.sys.argv()
            |> ArrayList.into_iter
            |> std.iter.skip(1)
    ) do (
        if arg == "--part1" then (
            part = :Part1;
            continue;
        );
        if arg == "--part2" then (
            part = :Part2;
            continue;
        );
        input_file = String.concat(arg, ".txt");
    );
    { .part, .input_file }
);

const Input = type {
    .part :: PartArg,
    .input :: String,
};
const read_input = (file :: String) -> Input => (
    let { .part, .input_file } :: Args = parse_args();
    let input = std.fs.read_file(
        std.path.join(
            std.path.dirname(file),
            input_file,
        )
    );
    { .part, .input }
);
