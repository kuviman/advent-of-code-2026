inductive PartArg where
  | part1
  | part2

structure Args where
  part : PartArg
  input_path : String

def parse_args (day : String) (args : List String) : Args :=
  let rec go args : Args := match args with
  | [] => { part := .part1, input_path := "example" }
  | "--part1" :: rest => {
    (go rest) with part := .part1
  }
  | "--part2" :: rest => {
    (go rest) with part := .part2
  }
  | arg :: rest => {
    (go rest) with input_path := arg
  }
  let { part, input_path } := go args
  let input_path := s!"src/{day}/{input_path}.txt"
  { part, input_path }

def common_main
  (day : String)
  (args : List String)
  (solve : PartArg -> String -> IO String)
  : IO Unit := do
  let args := parse_args day args
  let input <- IO.FS.readFile args.input_path
  let answer <- solve args.part input
  IO.println answer
