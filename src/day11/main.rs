enum Part {
    Part1,
    Part2,
}

use Part::*;

enum Operation {
    Add(i64),
    SubFrom(i64),
}

impl Operation {
    fn apply(&self, acc: i64) -> i64 {
        match *self {
            Self::Add(x) => acc + x,
            Self::SubFrom(x) => x - acc,
        }
    }
    fn apply_rev(&self, result: i64) -> i64 {
        match *self {
            Self::Add(x) => result - x,
            Self::SubFrom(x) => x - result,
        }
    }
}

enum Condition {
    LessThan(i64),
    GreaterThan(i64),
}

impl Condition {
    fn satisfies(&self, value: i64) -> bool {
        match *self {
            Self::LessThan(x) => value < x,
            Self::GreaterThan(x) => value > x,
        }
    }
}

struct Instruction {
    operation: Operation,
    condition: Option<Condition>,
}

impl Instruction {
    fn apply(&self, acc: i64) -> i64 {
        if let Some(condition) = &self.condition {
            if !condition.satisfies(acc) {
                return acc;
            }
        }
        self.operation.apply(acc)
    }
    fn apply_rev(&self, result: i64) -> Vec<i64> {
        let mut prev = Vec::new();
        let mut check = |cond_was_true| {
            let prev_value = if cond_was_true {
                self.operation.apply_rev(result)
            } else {
                result
            };
            if let Some(condition) = &self.condition {
                if condition.satisfies(prev_value) != cond_was_true {
                    return;
                }
            }
            prev.push(prev_value);
        };
        check(true);
        if self.condition.is_some() {
            check(false);
        }
        prev
    }
}

fn main() {
    let mut input_path = "example.txt".to_owned();
    let mut part = Part1;
    for arg in std::env::args().skip(1) {
        if arg == "--part2" {
            part = Part2;
        } else {
            input_path = format!("{arg}.txt");
        }
    }
    let input = std::fs::read_to_string(input_path).unwrap();
    let mut instructions = Vec::new();
    for line in input.lines() {
        let Some(line) = line.strip_prefix("acc = ") else {
            continue;
        };
        let instruction = {
            let (op, cond) = match line.split_once(" if ") {
                Some((a, b)) => (a, Some(b)),
                None => (line, None),
            };
            Instruction {
                operation: 'op: {
                    if let Some((_acc, x)) = op.split_once(" + ") {
                        break 'op Operation::Add(x.parse().unwrap());
                    }
                    if let Some((x, _acc)) = op.split_once(" - ") {
                        break 'op Operation::SubFrom(x.parse().unwrap());
                    }
                    unreachable!();
                },
                condition: cond.map(|s| {
                    if let Some((_acc, x)) = s.split_once(" < ") {
                        return Condition::LessThan(x.parse().unwrap());
                    }
                    if let Some((_acc, x)) = s.split_once(" > ") {
                        return Condition::GreaterThan(x.parse().unwrap());
                    }
                    unreachable!();
                }),
            }
        };
        instructions.push(instruction);
    }
    match part {
        Part1 => {
            let mut acc = 2026;
            for instruction in instructions {
                acc = instruction.apply(acc);
            }
            println!("{acc}");
        }
        Part2 => {
            let mut states = vec![2026];
            for (i, instruction) in instructions.into_iter().enumerate().rev() {
                println!("iter {i}: {}", states.len());
                let mut prev_states = Vec::new();
                for state in states {
                    prev_states.extend(instruction.apply_rev(state));
                }
                states = prev_states;
                states.sort();
                states.dedup();
            }
            println!("{states:?}");
        }
    }
}
