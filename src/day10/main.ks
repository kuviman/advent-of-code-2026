include "../common.ks";
include "../linear_algebra/_lib.ks";
let { .part, .input } :: Input = read_input(__FILE__);

const PriorityQueue = std.collections.PriorityQueue;
const OrdMap = std.collections.OrdMap;
const Ordering = std.cmp.Ordering;

const RobotLocations = ArrayList[Vec2];
const Graph = (
    module:
    const Vertex = RobotLocations;
    const Edge = newtype {
        .next_vertex :: Vertex,
        .length :: Int,
    };
);

const a_star = (
    .starts :: ArrayList[Graph.Vertex],
    .edges :: &Graph.Vertex -> std.iter.Iterable[Graph.Edge],
    .heuristic :: &Graph.Vertex -> Int,
    .should_stop :: &Graph.Vertex -> Bool,
    .compare_vertex :: (&Graph.Vertex, &Graph.Vertex) -> Ordering,
) -> {
    .distances :: OrdMap[Graph.Vertex, Int],
    .end :: Option[Graph.Vertex],
} => (
    let mut distances = OrdMap.new_with_compare[Graph.Vertex, Int](compare_vertex);
    let mut f = OrdMap.new_with_compare[Graph.Vertex, Int](compare_vertex);
    const QueueEntry = newtype {
        .vertex :: Graph.Vertex,
        .distance :: Int,
        .f :: Int,
    };
    let mut q = PriorityQueue.new_with_key[QueueEntry, Int](entry => -entry^.f);
    let maybe_push = (vertex :: Graph.Vertex, distance :: Int) => (
        let entry :: QueueEntry = {
            .vertex,
            .distance,
            .f = distance + heuristic(&vertex),
        };
        let do_push = match &f |> OrdMap.get(&entry.vertex) with (
            | :None => true
            | :Some &prev_f => entry.f < prev_f
        );
        if do_push then (
            &mut distances |> OrdMap.set(entry.vertex, entry.distance);
            &mut f |> OrdMap.set(entry.vertex, entry.f);
            &mut q |> PriorityQueue.push(entry);
        );
    );
    for start in starts |> ArrayList.into_iter do (
        maybe_push(start, 0);
    );
    let mut end :: Option[Graph.Vertex] = :None;
    while &mut q |> PriorityQueue.pop is :Some (entry :: QueueEntry) do (
        let (&actual_f) = &f
            |> OrdMap.get(&entry.vertex)
            |> Option.unwrap_or_else(() => panic("queue entry not present in f"));
        if entry.f != actual_f then continue;
        if should_stop(&entry.vertex) then (
            end = :Some entry.vertex;
            break;
        );
        for edge in edges(&entry.vertex) do (
            maybe_push(edge.next_vertex, entry.distance + edge.length);
        );
    );
    { .distances, .end }
);

const compare_vec2 = (
    a :: &Vec2,
    b :: &Vec2,
) -> Ordering => with_return (
    if a^.0 < b^.0 then return :Less;
    if a^.0 > b^.0 then return :Greater;
    if a^.1 < b^.1 then return :Less;
    if a^.1 > b^.1 then return :Greater;
    :Equal
);

const compare_robot_locations = (
    a :: &RobotLocations,
    b :: &RobotLocations,
) -> Ordering => with_return (
    for i in 0..a |> ArrayList.length do (
        let a = a^.[i];
        let b = b^.[i];
        if a.0 < b.0 then return :Less;
        if a.0 > b.0 then return :Greater;
        if a.1 < b.1 then return :Less;
        if a.1 > b.1 then return :Greater;
    );
    :Equal
);

let solve_region = (input :: String) -> Int => (
    let mut region_answer = 0;
    (
        module:
        let map :: ArrayList[ArrayList[Char]] = input
            |> String.split('\n')
            |> std.iter.map(line => line
                |> String.iter_todo_rename
                |> ArrayList.from_iter)
            |> ArrayList.from_iter;
        let map_rows = &map |> ArrayList.length;
        let map_cols = &map.[0] |> ArrayList.length;
        let step = (state :: &RobotLocations) -> std.iter.Iterable[RobotLocations] => {
            .iter = @move consumer => (
                let try_direction = (dir :: Vec2) => (
                    let mut new_state = ArrayList.new();
                    for &pos in state |> ArrayList.iter_todo_rename do (
                        let new_pos = Vec2.add(pos, dir);
                        &mut new_state |> ArrayList.push_back(
                            if map.[new_pos.0].[new_pos.1] == '#' then (
                                pos
                            ) else (
                                new_pos
                            )
                        );
                    );
                    consumer(new_state);
                );
                try_direction({ -1, 0 });
                try_direction({ +1, 0 });
                try_direction({ 0, -1 });
                try_direction({ 0, +1 });
            ),
        };
        let is_final_state = (state :: &RobotLocations) -> Bool => with_return (
            for &pos in state |> ArrayList.iter_todo_rename do (
                if map.[pos.0].[pos.1] != 'S' then (
                    return false;
                );
            );
            true
        );
        let all_s = ArrayList.new();
        let all_robots = ArrayList.new();
        for row in 0..map_rows do (
            for col in 0..map_cols do (
                if map.[row].[col] == 'S' then (
                    let mut start :: RobotLocations = ArrayList.new();
                    &mut start |> ArrayList.push_back({ row, col });
                    &mut all_s |> ArrayList.push_back(start);
                );
                if map.[row].[col] == '@' then (
                    &mut all_robots |> ArrayList.push_back({ row, col });
                    if part is :Part1 then (
                        let mut start :: RobotLocations = ArrayList.new();
                        &mut start |> ArrayList.push_back({ row, col });
                        let result = a_star(
                            .starts = (
                                let mut list = ArrayList.new();
                                &mut list |> ArrayList.push_back(start);
                                list
                            ),
                            .edges = state => step(state)
                                |> std.iter.map(new_state -> Graph.Edge => {
                                    .next_vertex = new_state,
                                    .length = 1,
                                }),
                            .heuristic = _ => 0,
                            .should_stop = is_final_state,
                            .compare_vertex = compare_robot_locations,
                        );
                        -- debug.println(result);
                        let end = result.end
                            |> Option.unwrap_or_else(() => panic("failed to reach end"));
                        let distance = &result.distances
                            |> OrdMap.get(&end)
                            |> Option.unwrap_or_else(() => panic("no distance for end"));
                        region_answer += distance^;
                    );
                );
            );
        );
        if part is :Part2 then (
            let distance_to_s = a_star(
                .starts = all_s,
                .edges = state => step(state)
                    |> std.iter.map(new_state -> Graph.Edge => {
                        .next_vertex = new_state,
                        .length = 1,
                    }),
                .heuristic = _ => 0,
                .should_stop = _ => false,
                .compare_vertex = compare_robot_locations,
            ).distances
                |> OrdMap.into_iter
                |> std.iter.map((
                    { .key, .value } :: OrdMap.KV[Graph.Vertex, Int]
                ) -> OrdMap.KV[Vec2, Int] => {
                    .key = key.[0],
                    .value,
                })
                |> OrdMap.from_iter[Vec2, Int](.compare = compare_vec2);
            let result = a_star(
                .starts = (
                    let mut list = ArrayList.new();
                    &mut list |> ArrayList.push_back(all_robots);
                    list
                ),
                .edges = state => step(state)
                    |> std.iter.map(new_state -> Graph.Edge => {
                        .next_vertex = new_state,
                        .length = 1,
                    }),
                .heuristic = state => (
                    let mut max_distance = 0;
                    for pos in state |> ArrayList.iter_todo_rename do (
                        max_distance = max(
                            max_distance,
                            (&distance_to_s
                                |> OrdMap.get(pos)
                                |> Option.unwrap)^
                        );
                    );
                    max_distance
                ),
                .should_stop = is_final_state,
                .compare_vertex = compare_robot_locations,
            );
            let end = result.end
                |> Option.unwrap_or_else(() => panic("failed to reach end"));
            let distance = &result.distances
                |> OrdMap.get(&end)
                |> Option.unwrap_or_else(() => panic("no distance for end"));
            region_answer += distance^;
        );
    );
    region_answer
);

let mut answer = 1;
for region in input |> String.split_str("\n\n") do (
    let region = region |> String.trim;
    if region == "" then continue;
    println("Solving region:");
    println(region);
    println("");
    let region_answer = solve_region(region);
    print("region answer = ");
    debug.println(region_answer);
    println("");
    answer *= region_answer;
);

print("answer = ");
debug.println(answer);
