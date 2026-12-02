import Common
import Std

open Std (TreeMap)

def solve (part : PartArg) (input : String) : IO String := do
  let lines := String.split input "\n"
  let ids := lines
    |> Std.Iter.filterMap (String.Slice.toInt?)
    |> Std.Iter.toList
  IO.eprintln ids
  let id_occurences : TreeMap Int Int := ids
    |> List.foldl (fun acc x => TreeMap.alter acc x
      (fun value => match value with
      | .some x => .some (x + 1)
      | .none => .some 1))
      TreeMap.empty
  IO.eprintln (id_occurences |> TreeMap.toList)
  let ids_of_interest : List Int  := id_occurences
    |> TreeMap.toList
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

def main (args : List String) : IO Unit := do
  common_main "day01" args solve
