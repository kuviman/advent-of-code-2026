import Common

def map_pattern : String := "roygbv"
def map_pattern_length := String.length map_pattern

def color_index (c : Char) : Nat :=
  (String.find map_pattern c).offset.byteIdx

def move_distance (pos : Int) (c : Char) : Int :=
  let color_index := color_index c
  -- (pos + move) % 6 = color_index
  let move := (color_index - pos) % map_pattern_length
  if move = 0 then (
    map_pattern_length |> Int.ofNat
  ) else move

def solve_line
  (part : PartArg)
  (input : String.Slice)
    : IO String := do
  IO.eprintln "solving..."
  let mut program : List Char := String.Slice.trimAscii input
    |> String.Slice.chars
    |> Std.Iter.toList
  match part with
    | .part1 => pure ()
    | .part2 => do
      program := program.mergeSort (
        fun a b => move_distance 0 a ≥ move_distance 0 b
      )
  let mut pos : Int := 0
  for c in program do do do do
    let move := move_distance pos c
    pos := pos + move
    IO.eprintln s!"moved {move} steps after {c} - to {pos}"
  IO.eprintln s!"answer = {pos}"
  pure (pos |> Int.repr)

def solve
  (part : PartArg)
  (input : String)
    : IO String := do
  let answers <- input
    |> String.Slice.lines
    |> Std.Iter.filter (fun line => not line.isEmpty)
    |> Std.Iter.mapM (solve_line part)
    |> Std.IterM.toList
  answers
    |> String.intercalate "\n"
    |> pure

def main (args : List String) : IO Unit := do
  common_main "day02" args solve
