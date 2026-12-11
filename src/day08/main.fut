def split_once_impl 'a [n] [m]
                    (predicate: a -> bool)
                    (as: [n]a)
                    (acc: [m]a) : ([]a, []a) =
  if null as
  then ([], [])
  else if predicate as[0]
  then (acc, as[1:])
  else split_once_impl predicate as[1:] (acc ++ [as[0]])

def split_once 'a (predicate: a -> bool) (as: []a) : ([]a, []a) =
  split_once_impl predicate as []

def strip_prefix (s: []u8) (prefix: []u8) : []u8 =
  s[length prefix:]

def parse_int [n] (s: [n]u8) : i64 =
  if null s
  then 0
  else let last_digit = i64.u8 (s[length s - 1] - '0')
       in (parse_int s[:length s - 1]) * 10 + last_digit

def int_to_string_impl (x: i64) : ?[n].[n]u8 =
  if x == 0
  then []
  else int_to_string_impl (x / 10) ++ [u8.i64 (x % 10 + '0')]

def int_to_string (x: i64) : ?[n].[n]u8 =
  let result = int_to_string_impl x
  in if null result then "0" else result

def abs (x: i64) = if x < 0 then -x else x

def binary_search (f_is_true: i64) (f_is_false: i64) (f: i64 -> bool) : i64 =
  if abs (f_is_false - f_is_true) <= 1
  then f_is_true
  else let mid = (f_is_true + f_is_false) / 2
       in if f mid
          then binary_search mid f_is_false f
          else binary_search f_is_true mid f

def find_char (seed: []u8) (pos: i64) : u8 =
  if pos < length seed
  then seed[pos]
  else let length_after_iteration iteration =
         length seed
         + (1 + iteration) * iteration / 2
       let iteration =
         binary_search 100000000
                       0
                       (\iteration ->
                          pos < length_after_iteration iteration)
       let relative_pos = pos - length_after_iteration (iteration - 1)
       let prev_pos = iteration - 1 + (iteration - relative_pos - 1)
       in find_char seed prev_pos

def solve (part: u8) (input: []u8) : []u8 =
  let (line_1, rest_of_input) = split_once (== '\n') input
  let seed = strip_prefix line_1 "Seed: "
  let (line_2, rest_of_input) = split_once (== '\n') rest_of_input
  let password_start =
    strip_prefix line_2 "Password start: "
    |> parse_int
  let password_start = password_start - 1
  let password_start =
    if part == 1
    then password_start
    else password_start + 100000000000000
  let (line_3, _) = split_once (== '\n') rest_of_input
  let password_length =
    strip_prefix line_3 "Password length: "
    |> parse_int
  let positions = password_start..<password_start + password_length
  in map (find_char seed) positions

-- > :string solve 1 (io.loadbytes "example.txt")
-- > :string solve 2 (io.loadbytes "example.txt")
-- > :string solve 1 (io.loadbytes "input.txt")
-- > :string solve 2 (io.loadbytes "input.txt")
