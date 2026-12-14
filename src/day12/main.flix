use Array.range

import java.lang.IndexOutOfBoundsException

use Sys.Env
use Fs.FileRead
use Abort.abort
use Debug.dprintln
use ForEach.withIndex

enum Cell with ToString {
    case Wall,
    case Path
}

type alias RoomName = Char

type alias Grid[t] = List[List[t]]

type alias Room = {
    name      = RoomName,
    recursive = Grid[RoomName],
    mundane   = Grid[Cell]
}

mod Room {}

enum PartArg with ToString {
    case Part1,
    case Part2
}

mod Args {
    struct Args[r] {
        mut input_path: String,
        mut part:       PartArg
    }

    pub def get_part(args: Args[r]): PartArg \ r =
        args->part

    pub def set_part(args: Args[r], new_value: PartArg): Unit \ r =
        args->part = new_value

    pub def get_input_path(args: Args[r]): String \ r =
        args->input_path

    pub def set_input_path(args: Args[r], new_value: String): Unit \ r =
        args->input_path = new_value
}

enum Direction with ToString {
    case Left,
    case Right,
    case Up,
    case Down
}

type alias Pos = (Int64, Int64)

type alias State = {
    rows      = Int64,
    cols      = Int64,
    exits     = List[(Pos, Direction)],
    adjacency = List[List[Option[Int64]]]
}

def find_exit(
    room: Room,
    pos: (Int32, Int32),
    delta: (Int32, Int32)
): Pos =
    let (row, col) = pos;
    match room#mundane
        |> List.get(row)
        |> List.get(col) {
        case Cell.Path => (Int32.toInt64(row), Int32.toInt64(col))
        case Cell.Wall =>
            let (delta_row, delta_col) = delta;
            find_exit(room, (row + delta_row, col + delta_col), delta)
    }

eff Break {
    def break(): Void
}

def loop(f: Unit -> Unit \ { Break, e }): Unit \ e =
    let should_continue = run {
        f();
        true
    } with handler Break {
        def break(_resume) = false
    };
    if (should_continue) {
        loop(f)
    }

def mundane_bfs(room: Room, start: Pos): Map[Pos, Int64] \ Abort =
    region r {
        let reachable = MutMap.empty(r);
        let q = MutDeque.empty(r);
        reachable |> MutMap.put(start, 0i64);
        q |> MutDeque.pushBack(start);
        // dprintln("starting bfs");
        loop(
            () ->
                let pos = match MutDeque.popFront(q) {
                    case Some(pos) => pos,
                    case None      => Break.break()
                };
                let currentDistance = reachable
                    |> MutMap.get(pos)
                    |> Option.getOrAbort;
                let (row, col) = pos;
                // dprintln("visiting ${row} ${col}");
                let go = (new_pos: Pos) -> {
                    let (new_row, new_col) = new_pos;
                    try match room#mundane |> List.get(Int64.clampToInt32({min = -10}, {max = 10000}, new_row))
                        |> List.get(Int64.clampToInt32({min = -10}, {max = 10000}, new_col)) {
                        case Cell.Path => match MutMap.get(new_pos, reachable) {
                            case Some(_) => ()
                            case None =>
                                reachable |> MutMap.put(new_pos, currentDistance + 1i64);
                                q |> MutDeque.pushBack(new_pos)
                        }
                        case Cell.Wall => ()
                    } catch {
                        case _: IndexOutOfBoundsException => ()
                    }
                };
                go((row + 1i64, col));
                go((row, col + 1i64));
                go((row - 1i64, col));
                go((row, col - 1i64))
        );
        // dprintln("ended bfs");
        reachable |> MutMap.toMap
    }

def mundane_state(room: Room): State \ Abort =
    let rows = room#mundane |> List.length;
    let cols = room#mundane
        |> List.head
        |> Option.getOrAbort
        |> List.length;
    let bottom_right = (
        rows - 1,
        cols - 1
    );
    let exits = (find_exit(room, (0, 0), (0, 1)), Direction.Up)
        :: (find_exit(room, (0, 0), (1, 0)), Direction.Left)
        :: (find_exit(room, bottom_right, (0, -1)), Direction.Down)
        :: (find_exit(room, bottom_right, (-1, 0)), Direction.Right)
        :: Nil;
    {
        rows  = Int32.toInt64(rows),
        cols  = Int32.toInt64(cols),
        exits = exits,
        adjacency = List.map(
            exit -> {
                let (pos, _) = exit;
                let reachable: Map[Pos, Int64] = mundane_bfs(room, pos);
                List.map(
                    other_exit -> {
                        let (other_pos, _) = other_exit;
                        Map.get(other_pos, reachable)
                    },
                    exits
                )
            },
            exits
        )
    }

type alias Graph = Map[Pos, Map[Pos, Int64]]

enum QueueEntry(Pos, Int64)

instance Eq[QueueEntry] {
    pub def eq(a: QueueEntry, b: QueueEntry): Bool =
        let QueueEntry.QueueEntry(_, a_d) = a;
        let QueueEntry.QueueEntry(_, b_d) = b;
        a_d == b_d
}
instance Order[QueueEntry] {
    pub def compare(a: QueueEntry, b: QueueEntry): Comparison =
        let QueueEntry.QueueEntry(_, a_d) = a;
        let QueueEntry.QueueEntry(_, b_d) = b;
        Order.compare(b_d, a_d)
}

def dijkstra(graph: Graph, start: Pos): Map[Pos, Int64] \ Abort =
    region r {
        let q = MutPriorityQueue.empty(r);
        let reachable = MutMap.empty(r);
        q |> MutPriorityQueue.enqueue(QueueEntry.QueueEntry(start, 0i64));
        reachable |> MutMap.put(start, 0i64);
        // dprintln("started dijkstra");
        loop(
            () ->
                let QueueEntry.QueueEntry(pos, dist) = match q |> MutPriorityQueue.dequeue {
                    case Some(x) => x
                    case None    => Break.break()
                };
                if (dist == reachable |> MutMap.get(pos) |> Option.getOrAbort) {
                    // let (row, col) = pos;
                    // dprintln("at ${row} ${col}");
                    foreach (edge <- graph |> Map.get(pos) |> Option.getOrAbort) {
                        let (npos, delta_dist) = edge;
                        let ndist = dist + delta_dist;
                        let enqueue = match reachable |> MutMap.get(npos) {
                            case Some(current_ndist) => ndist < current_ndist
                            case None                => true
                        };
                        if (enqueue) {
                            reachable |> MutMap.put(npos, ndist);
                            q |> MutPriorityQueue.enqueue(QueueEntry.QueueEntry(npos, ndist))
                        }
                    }
                }
        );
        reachable |> MutMap.toMap
    }

def recurse(
    cache: MutMap[(Char, Int32), State, r],
    rooms: Map[Char, Room],
    room_name: Char,
    iterations: Int32
): State \ { Abort, r } =
    let cache_key = (room_name, iterations);
    match cache |> MutMap.get(cache_key) {
        case None =>
            dprintln("calculating ${room_name}:${iterations}");
            let room = rooms |> Map.get(room_name) |> Option.getOrAbort;
            let result = if (iterations == 0) {
                mundane_state(room)
            } else {
                let (graph, rows, cols): (Graph, Int64, Int64) = region r {
                    let graph: MutMap[Pos, MutMap[Pos, Int64, r], r] = MutMap.empty(r);
                    let totalRows = Ref.fresh(r, None);
                    let totalCols = Ref.fresh(r, None);
                    let add_single_edge = (a: Pos, b: Pos, distance: Int64) -> {
                        let edges = match graph |> MutMap.get(a) {
                            case Some(edges) => edges
                            case None =>
                                let edges = MutMap.empty(r);
                                graph |> MutMap.put(a, edges);
                                edges
                        };
                        edges |> MutMap.put(b, distance)
                    };
                    let add_edge = (a: Pos, b: Pos, distance: Int64) -> {
                        add_single_edge(a, b, distance);
                        add_single_edge(b, a, distance)
                    };
                    let room_rows = room#recursive |> List.length;
                    foreach (i <- range(r, 0, room_rows)) {
                        let chars = room#recursive |> List.get(i);
                        let room_cols = chars |> List.length;
                        foreach (j <- range(r, 0, room_cols)) {
                            let cell = chars |> List.get(j);
                            let cell_state = recurse(cache, rooms, cell, iterations - 1);
                            totalRows |> Ref.put(Some(cell_state#rows * Int32.toInt64(room_rows)));
                            totalCols |> Ref.put(Some(cell_state#cols * Int32.toInt64(room_cols)));
                            let rows_offset = Int32.toInt64(i) * cell_state#rows;
                            let cols_offset = Int32.toInt64(j) * cell_state#cols;
                            let exit_poss = MutList.empty(r);
                            foreach (exit <- cell_state#exits) {
                                let ((row_local, col_local), direction) = exit;
                                let (row, col) = (rows_offset + row_local, cols_offset + col_local);
                                exit_poss |> MutList.push((row, col));
                                let (drow, dcol) = match direction {
                                    case Direction.Up    => (-1i64, 0i64),
                                    case Direction.Down  => (1i64, 0i64),
                                    case Direction.Left  => (0i64, -1i64),
                                    case Direction.Right => (0i64, 1i64)
                                };
                                let (nrow, ncol) = (row + drow, col + dcol);
                                add_edge((row, col), (nrow, ncol), 1i64)
                            };
                            foreach (a <- range(r, 0, exit_poss |> MutList.length)) {
                                foreach (b <- range(r, 0, a)) {
                                    match cell_state#adjacency |> List.get(a) |> List.get(b) {
                                        case Some(distance) =>
                                            add_edge(
                                                exit_poss |> MutList.get(a),
                                                exit_poss |> MutList.get(b),
                                                distance
                                            )
                                        case None => ()
                                    }
                                }
                            }
                        }
                    };
                    (
                        MutMap.toMap(graph) |> Map.map(MutMap.toMap),
                        totalRows |> Ref.get |> Option.getOrAbort,
                        totalCols |> Ref.get |> Option.getOrAbort
                    )
                };
                let exits: List[(Pos, Direction)] = graph |> Map.keysOf
                    |> Set.toList
                    |> List.filter(
                        pos ->
                            let edges = graph |> Map.get(pos) |> Option.getOrAbort;
                            edges |> Map.size > 1
                    )
                    |> List.filterMap(
                        pos ->
                            let (row, col) = pos;
                            if (row == 0i64) {
                                Some((pos, Direction.Up))
                            } else if (row == rows - 1i64) {
                                Some((pos, Direction.Down))
                            } else if (col == 0i64) {
                                Some((pos, Direction.Left))
                            } else if (col == cols - 1i64) {
                                Some((pos, Direction.Right))
                            } else
                                None
                    );
                let adjacency = exits
                    |> List.map(
                        exit ->
                            let (pos, _) = exit;
                            let reachable: Map[Pos, Int64] = dijkstra(graph, pos);
                            exits
                                |> List.map(
                                    other_exit ->
                                        let (other_pos, _) = other_exit;
                                        reachable |> Map.get(other_pos)
                                )
                    );
                {
                    rows      = rows,
                    cols      = cols,
                    exits     = exits,
                    adjacency = adjacency
                }
            };
            /*dprintln("calculated ${room_name}:${iterations}: exits=${result#exits |> List.length}");
            foreach (exit <- result#exits) {
                let ((row, col), direction) = exit;
                dprintln("exit at ${row} ${col}: ${direction}")
            };*/
            cache |> MutMap.put(cache_key, result);
            result
        case Some(cached) => cached
    }

def main(): Unit \ { IO, Env, FileRead, Abort } =
    let (input, part): (String, PartArg) = region ar {
        let args = new Args @ ar {
            input_path = "example.txt",
            part = PartArg.Part1
        };
        foreach (arg <- Env.getArgs()) {
            println("arg ${arg}");
            if (arg == "--part2") {
                Args.set_part(args, PartArg.Part2)
            } else {
                Args.set_input_path(args, "${arg}.txt")
            };
            println("hi")
        };
        let input = match FileRead.read("src/day12/${args |> Args.get_input_path}") {
            case Ok(input) => input,
            case Err(_)    => abort(RichString.fromString("failed to read file"))
        };
        (input, args |> Args.get_part)
    };
    println("part: ${part}");
    println("input length: ${input |> String.length}");
    let rooms: Map[RoomName, Room] = region r {
        let rooms: Ref[Map[RoomName, Room], r] = Ref.fresh(r, Map.empty());
        let current_room: Ref[Room, r] = Ref.fresh(
            r,
            {
                name      = 'a',
                recursive = List.empty(),
                mundane   = List.empty()
            }
        );
        let finish_room = () -> (
            let room = Ref.get(current_room);
            if (not (room#mundane |> List.isEmpty)) {
                rooms
                    |> Ref.put(
                        rooms |> Ref.get
                            |> Map.insert(
                                room#name,
                                room
                            )
                    )
            }
        );
        foreach (line <- String.lines(input)) {
            if (not String.isEmpty(line)) {
                match line |> String.stripPrefix({substr = "Room \""}) {
                    case Some(suffix) =>
                        let name = suffix |> String.charAt(0);
                        finish_room();
                        current_room
                            |> Ref.put({
                                name      = name,
                                recursive = List.empty(),
                                mundane   = List.empty()
                            })
                    case None =>
                        let mundane = match line |> String.charAt(0) {
                            case '#' => true
                            case '.' => true
                            case _   => false
                        };
                        if (mundane) {
                            let row = line |> String.toList
                                |> List.map(
                                    c -> match c {
                                        case '#' => Cell.Wall
                                        case '.' => Cell.Path
                                        case _ => abort(
                                            RichString.fromString("ded")
                                        )
                                    }
                                );
                            let room = current_room |> Ref.get;
                            current_room
                                |> Ref.put({
                                    mundane = room#mundane
                                        ::: row :: Nil | room
                                })
                        } else {
                            let row = line |> String.toList;
                            let room = current_room |> Ref.get;
                            current_room
                                |> Ref.put({
                                    recursive = room#recursive
                                        ::: row :: Nil | room
                                })
                        }
                }
            }
        };
        finish_room();
        rooms |> Ref.get
    };
    println("rooms: ${rooms |> Map.keysOf}");
    let state: State = region cr {
        let cache = MutMap.empty(cr);
        recurse(cache, rooms, 'T', 9)
    };
    let answer: Int64 = region r {
        let answer: Ref[Int64, r] = Ref.fresh(r, Int64.maxValue());
        foreach ((i, left) <- state#exits |> withIndex) {
            let ((_, left_col), _) = left;
            if (left_col == 0i64) {
                foreach ((j, right) <- state#exits |> withIndex) {
                    let ((_, right_col), _) = right;
                    if (right_col == state#cols - 1i64) {
                        match state#adjacency |> List.get(i) |> List.get(j) {
                            case None => ()
                            case Some(distance) =>
                                answer |> Ref.put(Int64.min(answer |> Ref.get, distance))
                        }
                    }
                }
            }
        };
        answer |> Ref.get
    };
    println("rows = ${state#rows} cols = ${state#cols}");
    println("answer = ${answer}")
