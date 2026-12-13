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

let mut instructions :: ArrayList[Instruction] = ArrayList.new[Instruction]();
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
        const Segment = newtype {
            # inclusive
            .start :: Option[Int],
            # inclusive
            .end :: Option[Int],
            .equations :: Int,
        };
        impl Segment as module (
            const apply_operation = (self :: Segment, op :: Operation) -> Segment => (
                match op with (
                    | :Add x => {
                        .start = self.start |> Option.map(start => start + x),
                        .end = self.end |> Option.map(end => end + x),
                        .equations = self.equations,
                    }
                    | :SubFrom x => {
                        .end = self.start |> Option.map(start => x - start),
                        .start = self.end |> Option.map(end => x - end),
                        .equations = self.equations,
                    }
                )
            );
            const intersect = (
                self :: Segment,
                start :: Option[Int],
                end :: Option[Int],
            ) -> Option[Segment] => with_return (
                let new_start = Option.union_with(
                    self.start,
                    start,
                    max[Int],
                );
                let new_end = Option.union_with(
                    self.end,
                    end,
                    min[Int],
                );
                if new_start is :Some start then (
                    if new_end is :Some end then (
                        if end < start then (
                            return :None;
                        );
                    )
                );
                :Some {
                    .start = new_start,
                    .end = new_end,
                    .equations = self.equations,
                }
            );
            const split = (
                self :: Segment,
                condition :: Condition,
                cond_is_true :: Bool,
            ) -> Option[Segment] => (
                match condition with (
                    | :LessThan x => (
                        if cond_is_true then (
                            intersect(self, :None, :Some (x - 1))
                        ) else (
                            intersect(self, :Some x, :None)
                        )
                    )
                    | :GreaterThan x => (
                        if cond_is_true then (
                            intersect(self, :Some (x + 1), :None)
                        ) else (
                            intersect(self, :None, :Some x)
                        )
                    )
                )
            );
        );
        const merge = (segments :: ArrayList[Segment]) -> ArrayList[Segment] => (
            # debug.println(segments);
            let mut splits = ArrayList.new();
            for segment in &segments |> ArrayList.iter_todo_rename do (
                if segment^.start is :Some start then (
                    &mut splits |> ArrayList.push_back(start);
                );
                if segment^.end is :Some end then (
                    &mut splits |> ArrayList.push_back(end + 1);
                );
            );
            &mut splits |> ArrayList.sort;
            &mut splits |> ArrayList.dedup;
            # debug.println(splits);
            let mut result = ArrayList.new[Segment]();
            let add_split = (start :: Option[Int], end :: Option[Int]) => (
                let mut equations = 0;
                for &segment in &segments |> ArrayList.iter_todo_rename do (
                    if Segment.intersect(segment, start, end) is :Some _ then (
                        equations += segment.equations;
                    );
                );
                &mut result |> ArrayList.push_back({
                    .start,
                    .end,
                    .equations,
                });
            );
            if not ArrayList.is_empty(&splits) then (
                add_split(:None, :Some (splits.[0] - 1));
            ) else (
                add_split(:None, :None);
            );
            for i in 0..ArrayList.length(&splits) - 1 do (
                add_split(:Some splits.[i], :Some (splits.[i + 1] - 1));
            );
            if not ArrayList.is_empty(&splits) then (
                let point = splits.[ArrayList.length(&splits) - 1];
                add_split(:Some point, :None);
            );
            # debug.println(result);
            result
        );
        let mut segments = ArrayList.new[Segment]();
        &mut segments |> ArrayList.push_back({
            .start = :None,
            .end = :None,
            .equations = 1,
        });
        for ({ i, instruction } :: { _, Instruction }) in (
            instructions
                |> ArrayList.into_iter
                |> std.iter.enumerate
        ) do (
            print(to_string(&i));
            print(". ");
            println(to_string(&ArrayList.length(&segments)));
            # debug.println(segments);
            let mut new_segments = ArrayList.new();
            for segment in segments |> ArrayList.into_iter do (
                if instruction.condition is :Some condition then (
                    if segment |> Segment.split(condition, true) is :Some segment then (
                        let segment = segment
                            |> Segment.apply_operation(instruction.operation);
                        &mut new_segments |> ArrayList.push_back(segment);
                    );
                    if segment |> Segment.split(condition, false) is :Some segment then (
                        &mut new_segments |> ArrayList.push_back(segment);
                    );
                ) else (
                    let segment = segment
                        |> Segment.apply_operation(instruction.operation);
                    &mut new_segments |> ArrayList.push_back(segment);
                );
            );
            segments = merge(new_segments);
        );
        # debug.println(segments);
        let final_state = 2026;
        for segment in segments |> ArrayList.into_iter do (
            if segment.start is :Some start then (
                if final_state < start then continue;
            );
            if segment.end is :Some end then (
                if final_state > end then continue;
            );
            let answer = segment.equations;
            debug.println(answer);
        );
    )
);
