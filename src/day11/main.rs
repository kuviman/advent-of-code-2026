enum Part {
    Part1,
    Part2,
}

use std::collections::{HashMap, HashSet, VecDeque};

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
            #[derive(Copy, Clone, Ord, PartialOrd, Eq, PartialEq, Hash)]
            struct Equation {
                a: i64,
                b: i64,
            }
            struct Segment {
                start: Option<i64>,
                end: Option<i64>,
                // equations: HashSet<Equation>,
                equations: usize,
            }
            fn union_opt<T>(a: Option<T>, b: Option<T>, f: impl FnOnce(T, T) -> T) -> Option<T> {
                match a {
                    None => b,
                    Some(a) => match b {
                        None => Some(a),
                        Some(b) => Some(f(a, b)),
                    },
                }
            }
            impl Segment {
                fn intersect(&self, start: Option<i64>, end: Option<i64>) -> Option<Self> {
                    let start = union_opt(self.start, start, std::cmp::max);
                    let end = union_opt(self.end, end, std::cmp::min);
                    if let Some(a) = start {
                        if let Some(b) = end {
                            if b < a {
                                return None;
                            }
                        }
                    }
                    Some(Self {
                        start,
                        end,
                        equations: self.equations.clone(),
                    })
                }
                fn split(&self, condition: &Condition, cond_is_true: bool) -> Option<Self> {
                    match (condition, cond_is_true) {
                        (&Condition::LessThan(x), true) => self.intersect(None, Some(x - 1)),
                        (&Condition::LessThan(x), false) => self.intersect(Some(x), None),
                        (&Condition::GreaterThan(x), true) => self.intersect(Some(x + 1), None),
                        (&Condition::GreaterThan(x), false) => self.intersect(None, Some(x)),
                    }
                }
                fn apply(self, operation: &Operation) -> Self {
                    match *operation {
                        Operation::Add(x) => Self {
                            start: self.start.map(|start| start + x),
                            end: self.end.map(|end| end + x),
                            equations: self.equations,
                            // equations: self
                            //     .equations
                            //     .iter()
                            //     .map(|equation| Equation {
                            //         a: equation.a,
                            //         b: equation.b - equation.a * x,
                            //     })
                            //     .collect(),
                        },
                        Operation::SubFrom(x) => Self {
                            end: self.start.map(|start| x - start),
                            start: self.end.map(|end| x - end),
                            equations: self.equations,
                            // equations: self
                            //     .equations
                            //     .iter()
                            //     .map(|equation| Equation {
                            //         a: -equation.a,
                            //         b: equation.b + equation.a * x,
                            //     })
                            //     .collect(),
                        },
                    }
                }
            }
            fn unite(segments: Vec<Segment>) -> Vec<Segment> {
                let mut splits = Vec::new();
                for segment in &segments {
                    if let Some(start) = segment.start {
                        splits.push(start);
                    }
                    if let Some(end) = segment.end {
                        splits.push(end + 1);
                    }
                }
                splits.sort();
                splits.dedup();
                // let mut result = HashMap::<(Option<i64>, Option<i64>), HashSet<Equation>>::new();
                let mut result = HashMap::<(Option<i64>, Option<i64>), usize>::new();
                for segment in segments {
                    let first_split = match segment.start {
                        None => 0,
                        Some(start) => match splits.binary_search(&(start + 1)) {
                            Ok(i) => i,
                            Err(i) => i + 1,
                        },
                    };
                    let mut start = segment.start;
                    for &split in &splits[first_split.min(splits.len())..] {
                        if let Some(end) = segment.end {
                            if split > end {
                                break;
                            }
                        }
                        // result
                        //     .entry((start, Some(split - 1)))
                        //     .or_default()
                        //     .extend(segment.equations.iter().copied());
                        *result.entry((start, Some(split - 1))).or_default() += segment.equations;
                        start = Some(split);
                    }
                    *result.entry((start, segment.end)).or_default() += segment.equations;
                    // result
                    //     .entry((start, segment.end))
                    //     .or_default()
                    //     .extend(segment.equations);
                }
                result
                    .into_iter()
                    .map(|((start, end), equations)| Segment {
                        start,
                        end,
                        equations,
                    })
                    .collect()
            }
            let mut segments = vec![Segment {
                start: None,
                end: None,
                equations: 1, // HashSet::from_iter([Equation { a: 1, b: 0 }]),
            }];
            for (i, instruction) in instructions.into_iter().enumerate() {
                println!("iter {i}: {}", segments.len());
                let mut new_segments = Vec::new();
                for segment in segments {
                    if let Some(condition) = &instruction.condition {
                        if let Some(segment) = segment.split(condition, true) {
                            new_segments.push(segment.apply(&instruction.operation));
                        }
                        if let Some(segment) = segment.split(condition, false) {
                            new_segments.push(segment);
                        }
                    } else {
                        new_segments.push(segment.apply(&instruction.operation));
                    }
                }
                segments = unite(new_segments);
            }
            let final_state = 2026;
            // let mut equations = HashSet::new();
            let mut answer = 0;
            for segment in segments {
                if let Some(start) = segment.start {
                    if final_state < start {
                        continue;
                    }
                }
                if let Some(end) = segment.end {
                    if final_state > end {
                        continue;
                    }
                }
                // equations.extend(segment.equations);
                answer += segment.equations;
            }
            // println!("{}", equations.len());
            println!("{answer}");
        }
    }
}
