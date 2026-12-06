include "../common.ks";
let { .part1, .input } :: Input = read_input(__FILE__);

const Queue = std.collections.Queue;

const Id = Int;
const Graph = newtype {
    .adjacent :: ArrayList.t[ArrayList.t[Id]],
    .vertex_ids :: ArrayList.t[Id],
};

const substring_from = (s :: String, i :: Int) -> String => (
    StringMod.substring(s, i, StringMod.length(s) - i)
);

const split_once = (s :: String, c :: Char) -> Option.t[type { String, String }] => (
    let i = StringMod.index_of(s, c);
    if i == -1 then (
        :None
    ) else :Some {
        StringMod.substring(s, 0, i),
        substring_from(s, i + 1),
    }
);

let mut graph :: Graph = {
    .adjacent = ArrayList.new(),
    .vertex_ids = ArrayList.new(),
};

for { i, line } in input |> StringMod.lines |> std.iter.enumerate do (
    print("parsing line ");
    debug.println(i);
    let line = line |> StringMod.trim;
    if line == "" then continue;
    let :Some { id_s, adjacent } :: Option.t[type { _, _ }] = split_once(line, '-');
    let id = parse(id_s);
    while id >= &graph.adjacent |> ArrayList.length do (
        &mut graph.adjacent |> ArrayList.push_back(ArrayList.new());
    );
    let this_adjacent = &mut graph.adjacent |> ArrayList.at_mut(id);
    for adjacent_id_s in adjacent |> StringMod.split(',') do (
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

# debug.println(graph);

let mut queue = Queue.new();
let mut distances = ArrayList.new();
let visit = (vertex :: Id, distance :: Int) => (
    while vertex >= &distances |> ArrayList.length do (
        &mut distances |> ArrayList.push_back(-1);
    );
    let vertex_distance = &mut distances |> ArrayList.at_mut(vertex);
    if vertex_distance^ == -1 then (
        vertex_distance^ = distance;
        &mut queue |> Queue.push(vertex);
    );
);

for &vertex in &graph.vertex_ids |> ArrayList.iter_todo_rename do (
    if &graph.adjacent.[vertex] |> ArrayList.length == 2 then (
        print("start at ");
        debug.println(vertex);
        visit(vertex, 0);
    );
);

let mut last_visited = 0;
while &mut queue |> Queue.pop is :Some vertex do (
    print("visit ");
    debug.println(vertex);
    last_visited = vertex;
    let distance = distances.[vertex];
    for &adjacent in &graph.adjacent.[vertex] |> ArrayList.iter_todo_rename do (
        visit(adjacent, distance + 1);
    );
);

print("answer = ");
debug.println(last_visited);
