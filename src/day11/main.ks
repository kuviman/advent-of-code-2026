include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

const Operation = newtype oneof (
    | :Add Int
    | :SubFrom Int
);

impl Operation as module (
    const apply = (self :: Operation, acc :: Int) -> Int => (
        match self with (
            | :Add x => acc + x
            | :SubFrom x => x - acc
        )
    );
    const apply_reverse = (self :: Operation, result :: Int) -> Int => (
        match self with (
            | :Add x => result - x
            | :SubFrom x => x - result
        )
    );
);

const Condition = newtype oneof (
    | :LessThan Int
    | :GreaterThan Int
);

impl Condition as module (
    const satisfies = (self :: Condition, acc :: Int) -> Bool => (
        match self with (
            | :LessThan x => acc < x
            | :GreaterThan x => acc > x
        )
    );
);

const Instruction = newtype {
    .operation :: Operation,
    .condition :: Option[Condition],
};

impl Instruction as module (
    const apply = (self :: Instruction, acc :: Int) -> Int => with_return (
        if self.condition is :Some condition then (
            if not Condition.satisfies(condition, acc) then (
                return acc;
            );
        );
        self.operation |> Operation.apply(acc)
    );
    const PrevValues = ArrayList[Int];
    const apply_reverse = (self :: Instruction, result :: Int) -> PrevValues => (
        let mut prev = ArrayList.new();
        let check = (condition_was_true :: Bool) => with_return (
            let prev_value = if condition_was_true then (
                self.operation |> Operation.apply_reverse(result)
            ) else (
                result
            );
            const bool_eq = (a :: Bool, b :: Bool) -> Bool => (
                if a then b else not b
            );
            if self.condition is :Some condition then (
                if not bool_eq(
                    condition |> Condition.satisfies(prev_value),
                    condition_was_true
                ) then (
                    return;
                );
            );
            &mut prev |> ArrayList.push_back(prev_value);
        );
        check(true);
        if self.condition is :Some _ then (
            check(false);
        );
        prev
    );
);

let mut instructions = ArrayList.new[Instruction]();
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
    &mut instructions |> ArrayList.push_back(instruction);
);

match part with (
    | :Part1 => (
        let mut acc = 2026;
        for instruction in instructions |> ArrayList.into_iter do (
            acc = instruction |> Instruction.apply(acc);
        );
        debug.println(acc);
    )
    | :Part2 => (
        let mut states = ArrayList.new();
        let dedup = () => (
            &mut states |> ArrayList.sort;
            &mut states |> ArrayList.dedup;
        );
        &mut states |> ArrayList.push_back(2026);
        for i in std.range.reverse_range(0, ArrayList.length(&instructions)) do (
            print(to_string(&i));
            print(": ");
            println(to_string(&ArrayList.length(&states)));
            let instruction = instructions.[i];
            let mut prev_states = ArrayList.new();
            for state in states |> ArrayList.into_iter do (
                &mut prev_states |> ArrayList.extend(
                    instruction
                        |> Instruction.apply_reverse(state)
                        |> ArrayList.into_iter
                );
            );
            states = prev_states;
            dedup();
        );
        debug.print(states);
    )
);
