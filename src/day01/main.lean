import Std

inductive PartArg where
  | part1 : PartArg
  | part2 : PartArg

def solve (part : PartArg) (input : String) : IO String := do
  let lines := String.split input "\n"
  let ids := lines
    |> Std.Iter.filterMap (String.Slice.toInt?)
    |> Std.Iter.toList
  IO.eprintln ids
  let id_occurences : Std.TreeMap Int Int := ids
    |> List.foldl (fun acc x => Std.TreeMap.alter acc x
      (fun value => match value with
      | .some x => .some (x + 1)
      | .none => .some 1))
      Std.TreeMap.empty
  IO.eprintln (id_occurences |> Std.TreeMap.toList)
  let ids_of_interest : List Int  := id_occurences
    |> Std.TreeMap.toList
    |> (fun list => List.mergeSort list (by exact fun (_, a) (_, b) => (
      match part with
        | .part1 => a >= b
        | .part2 => a <= b
    )))
    |> List.take 3
    |> List.map (fun (id, occ) => id)
  IO.eprintln ids_of_interest
  let answer := ids_of_interest |> List.foldl Int.mul 1
  pure (Int.repr answer)

structure Args where
  part : PartArg
  input_path : String

def parse_args (args : List String) : Args :=
  let rec go args : Args := match args with
  | [] => { part := .part1, input_path := "example" }
  | "--part1" :: rest => {
    (parse_args rest) with part := .part1
  }
  | "--part2" :: rest => {
    (parse_args rest) with part := .part2
  }
  | arg :: rest => {
    (parse_args rest) with input_path := arg
  }
  let { part, input_path } := go args
  let input_path := s!"src/day01/{input_path}.txt"
  { part, input_path }

def main (args : List String) : IO Unit := do
  let args := parse_args args
  let input <- IO.FS.readFile args.input_path
  let answer <- solve args.part input
  IO.println answer
