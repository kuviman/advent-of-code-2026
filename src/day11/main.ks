include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

const Operation = newtype oneof (
    | :Add Int
    | :SubFrom Int
);

const Condition = newtype oneof (
    | :LessThan Int
    | :GreaterThan Int
);

const Instruction = newtype {
    .operation :: Operation,
    .condition :: Option[Condition],
};

impl Instruction as module (
    const apply = (self :: Instruction, acc :: Int) -> Int => with_return (
        if self.condition is :Some condition then (
            let b = match condition with (
                | :LessThan x => acc < x
                | :GreaterThan x => acc > x
            );
            if not b then return acc;
        );
        match self.operation with (
            | :Add x => acc + x
            | :SubFrom x => x - acc
        )
    );
);

let mut acc = 2026;

for mut line in input |> String.lines do (
    line = line |> String.trim;
    line = match line |> String.strip_prefix("acc = ") with (
        | :Some line => line
        | :None => continue
    );
    let instruction :: Instruction = (
        let { operation_str, condition_str } :: { String, Option[String] } = match line
            |> String.split_once_str(" if ") with (
            | :Some { a, b } => { a, :Some b }
            | :None => { line, :None }
        );
        let operation :: Operation = match operation_str
            |> String.split_once_str(" + ") with (
            | :Some { _, x } => :Add parse(x)
            | :None => (
                let { x, _ } :: { _, _ } = operation_str
                    |> String.split_once_str(" - ")
                    |> Option.unwrap;
                :SubFrom parse(x)
            )
        );
        let condition = condition_str |> Option.map(s => with_return (
            if s |> String.strip_prefix("acc < ") is :Some x then (
                return :LessThan parse(x);
            );
            if s |> String.strip_prefix("acc > ") is :Some x then (
                return :GreaterThan parse(x);
            );
            panic("failed to parse condition")
        ));
        { .operation, .condition }
    );
    acc = instruction |> Instruction.apply(acc);
);

debug.println(acc);
