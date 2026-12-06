include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

const Queue = std.collections.Queue;

const Id = Int;
const Graph = newtype {
    .adjacent :: ArrayList[ArrayList[Id]],
    .vertex_ids :: ArrayList[Id],
};

const substring_from = (s :: String, i :: Int) -> String => (
    String.substring(s, i, String.length(s) - i)
);

const split_once = (s :: String, c :: Char) -> Option[type { String, String }] => (
    let i = String.index_of(s, c);
    if i == -1 then (
        :None
    ) else :Some {
        String.substring(s, 0, i),
        substring_from(s, i + 1),
    }
);

let mut graph :: Graph = {
    .adjacent = ArrayList.new(),
    .vertex_ids = ArrayList.new(),
};

for { i, line } in input |> String.lines |> std.iter.enumerate do (
    print("parsing line ");
    debug.println(i);
    let line = line |> String.trim;
    if line == "" then continue;
    let :Some { id_s, adjacent } :: Option[type { _, _ }] = split_once(line, '-');
    let id = parse(id_s);
    while id >= &graph.adjacent |> ArrayList.length do (
        &mut graph.adjacent |> ArrayList.push_back(ArrayList.new());
    );
    let this_adjacent = &mut graph.adjacent |> ArrayList.at_mut(id);
    for adjacent_id_s in adjacent |> String.split(',') do (
        let adjacent_id = parse(adjacent_id_s);
        while adjacent_id >= &graph.adjacent |> ArrayList.length do (
            &mut graph.adjacent |> ArrayList.push_back(ArrayList.new());
        );
        this_adjacent |> ArrayList.push_back(adjacent_id);
        &mut graph.adjacent
            |> ArrayList.at_mut(adjacent_id)
            |> ArrayList.push_back(id);
    );
);

for { id, adjacent } in (
    &graph.adjacent
        |> ArrayList.iter_todo_rename
        |> std.iter.enumerate
) do (
    if adjacent |> ArrayList.length != 0 then (
        &mut graph.vertex_ids |> ArrayList.push_back(id);
    );
);

for adjacent in &mut graph.adjacent |> ArrayList.iter_mut do (
    adjacent |> ArrayList.sort_with((&a, &b) => (
        ArrayList.length(&graph.adjacent.[a]) < ArrayList.length(&graph.adjacent.[b])
    ))
);

# debug.println(graph);

let mut queue = Queue.new();

include "../linear_algebra/_lib.ks";

const Visited = newtype {
    .distance :: Int,
    .coords_relative_to_corner :: Vec2,
};
let mut visited = ArrayList.new[Visited]();
let mut prev_visited :: Visited = {
    .distance = -1,
    .coords_relative_to_corner = { -1, -1 },
};
let mut edge_pos :: Vec2 = { 0, 0 };
let mut edge_dir :: Vec2 = { 1, 0 };
let visit = (vertex :: Id, distance :: Int) => (
    while vertex >= &visited |> ArrayList.length do (
        &mut visited |> ArrayList.push_back({
            .distance = -1,
            .coords_relative_to_corner = { -1, -1 },
        });
    );
    let vertex_visited = &mut visited |> ArrayList.at_mut(vertex);
    if vertex_visited^.distance == -1 then (
        vertex_visited^ = {
            .distance,
            .coords_relative_to_corner = if distance == 0 then (
                { 0, 0 }
            ) else if distance == prev_visited.distance then {
                prev_visited.coords_relative_to_corner.0 - 1,
                prev_visited.coords_relative_to_corner.1 + 1,
            } else (
                edge_pos = {
                    edge_pos.0 + edge_dir.0,
                    edge_pos.1 + edge_dir.1,
                };
                edge_pos
            ),
        };
        prev_visited = vertex_visited^;
        if distance != 0 and &graph.adjacent.[vertex] |> ArrayList.length == 2 then (
            edge_dir = { 0, 1 };
        );
        &mut queue |> Queue.push(vertex);
    );
);

for &vertex in &graph.vertex_ids |> ArrayList.iter_todo_rename do (
    if &graph.adjacent.[vertex] |> ArrayList.length == 2 then (
        print("start at ");
        debug.println(vertex);
        visit(vertex, 0);
        if part is :Part2 then break;
    );
);

let mut last_visited = 0;
while &mut queue |> Queue.pop is :Some vertex do (
    @comment_out (
        print("visit ");
        debug.print(vertex);
        print(" = ");
        debug.println(visited.[vertex]);
    );
    last_visited = vertex;
    let distance = visited.[vertex].distance;
    for &adjacent in &graph.adjacent.[vertex] |> ArrayList.iter_todo_rename do (
        visit(adjacent, distance + 1);
    );
);

if part is :Part1 then (
    print("answer = ");
    debug.println(last_visited);
) else (
    let is_example = &graph.vertex_ids |> ArrayList.length < 100;
    let {
        pos_1, pos_2, pos_3
    } :: {
        Vec2, Vec2, Vec2
    } = if is_example then (
        { { 11, 20 }, { 10, 22 }, { 12, 20 } }
        # { { 0, 1 }, { 2, 0 }, { 0, 2 } }
    ) else (
        { { 47, 30 }, { 29, 59 }, { 56, 35 } }
    );
    let vertex_to_find = if is_example then 7 else 2026;
    let rel_1 = visited.[1].coords_relative_to_corner;
    let rel_2 = visited.[2].coords_relative_to_corner;
    let rel_3 = visited.[3].coords_relative_to_corner;
    @comment_out (
        debug.println(rel_1);
        debug.println(rel_2);
        debug.println(rel_3);
    );
    let rel_vertex_to_find = visited.[vertex_to_find].coords_relative_to_corner;

    # m :: Mat2x2
    # m * (rel_2 - rel_1) = pos_2 - pos_1
    # m * (rel_3 - rel_1) = pos_3 - pos_1
    # m*{col(rel_2-rel_1),col(rel_3-rel_1)} = {col(pow_2-pos_1),col(pos_3-pos_1)}

    let rotation :: { Mat2, Int } = (
        let t = Mat2.transpose({
            Vec2.sub(rel_2, rel_1),
            Vec2.sub(rel_3, rel_1),
        });
        let { inv, div } :: { _, _ } = Mat2.inverse_rat(t);
        @comment_out (
            println("INV");
            debug.println(t);
            println(" = ");
            debug.println(inv);
            debug.println(div);
        );
        let m = Mat2.mul(
            Mat2.transpose({
                Vec2.sub(pos_2, pos_1),
                Vec2.sub(pos_3, pos_1),
            }),
            inv,
        );
        @comment_out (
            print("mul = ");
            debug.println(m);
        );
        { m, div }
    );
    let rotate = (v :: Vec2) -> Vec2 => (
        let result = Vec2.div(
            Mat2.mul_vec(rotation.0, v),
            rotation.1,
        );
        @comment_out (
            print("rotate ");
            debug.println(v);
            print(" = ");
            debug.println(result);
        );
        result
    );
    let assert_eq = (a :: Vec2, b :: Vec2) => (
        if not Vec2.eq(a, b) then (
            debug.println(a);
            debug.println(b);
            panic("assertion failed");
        );
    );
    assert_eq(rotate(Vec2.sub(rel_2, rel_1)), Vec2.sub(pos_2, pos_1));
    assert_eq(rotate(Vec2.sub(rel_3, rel_1)), Vec2.sub(pos_3, pos_1));
    let pos_vertex_to_find = Vec2.add(
        pos_1,
        rotate(Vec2.sub(rel_vertex_to_find, rel_1)),
    );
    print("answer = ");
    print(to_string(&pos_vertex_to_find.0));
    print(",");
    print(to_string(&pos_vertex_to_find.1));
    print("\n");
);
