include "../common.ks";
include "../linear_algebra/_lib.ks";
let { .part, .input } :: Input = read_input(__FILE__);

-- TODO move to std

const BinaryTreeNode = [T] newtype {
    .left :: Option[Int],
    .right :: Option[Int],
    .data :: T,
};

const BinaryTree = [T] newtype {
    .arena :: &mut ArrayList[BinaryTreeNode[T]],
    .root :: Option[Int],
};

const TreapNode = [T] newtype {
    .data :: T,
    .priority :: Int,
};

const Treap = [T] BinaryTree[TreapNode[T]];
const SplitBehavior = newtype oneof (
    | :Left
    | :Right
);
const FindBehavior = newtype oneof (
    | :Left
    | :Here
    | :Right
);

impl Treap as module (
    const Arena = [T] ArrayList[BinaryTreeNode[TreapNode[T]]];
    const new = [T] (
        arena :: &mut Arena[T],
    ) -> Treap[T] => {
        .arena,
        .root = :None,
    };
    const singleton = [T] (
        data :: T,
        .arena :: &mut Arena[T],
    ) -> Treap[T] => {
        .arena,
        .root = :Some (
            let index = &arena^ |> ArrayList.length;
            arena |> ArrayList.push_back({
                .data = {
                    .data,
                    .priority = std.random.gen_range(0, 1000000),
                },
                .left = :None,
                .right = :None,
            });
            index
        ),
    };
    const join_impl = [T] (
        arena :: &mut Arena[T],
        left :: Option[Int],
        right :: Option[Int],
    ) -> Option[Int] => with_return (
        let left_index = left |> Option.unwrap_or_else(() => return right);
        let right_index = right |> Option.unwrap_or_else(() => return left);
        let left_node = &mut arena^.mut[left_index];
        let right_node = &mut arena^.mut[right_index];
        if left_node^.data.priority > right_node^.data.priority then (
            left_node^.right = join_impl(arena, left_node^.right, right);
            left
        ) else (
            right_node^.left = join_impl(arena, left, right_node^.left);
            right
        )
    );
    const join = [T] (
        a :: Treap[T],
        b :: Treap[T],
    ) -> Treap[T] => (
        {
            .arena = a.arena,
            .root = join_impl(a.arena, a.root, b.root),
        }
    );
    const split_impl = [T] (
        arena :: &mut Arena[T],
        root :: Option[Int],
        f :: &BinaryTreeNode[TreapNode[T]] -> SplitBehavior,
    ) -> { Option[Int], Option[Int] } => (
        match root with (
            | :None => { :None, :None }
            | :Some root_index => (
                let node = &mut arena^.mut[root_index];
                match f(&node^) with (
                    | :Left => (
                        let { right_left, right_right } :: { _, _ } = split_impl(
                            arena, node^.right, f
                        );
                        node^.right = :None;
                        {
                            join_impl(arena, root, right_left),
                            right_right,
                        }
                    )
                    | :Right => (
                        let { left_left, left_right } :: { _, _ } = split_impl(
                            arena, node^.left, f
                        );
                        node^.left = :None;
                        {
                            left_left,
                            join_impl(arena, left_right, root),
                        }
                    )
                )
            )
        )
    );
    const split = [T] (
        self :: Treap[T],
        f :: &BinaryTreeNode[TreapNode[T]] -> SplitBehavior,
    ) -> { Treap[T], Treap[T] } => (
        let { left, right } :: { _, _ } = split_impl(self.arena, self.root, f);
        {
            { .arena = self.arena, .root = left },
            { .arena = self.arena, .root = right },
        }
    );
    const find_impl = [T] (
        arena :: &Arena[T],
        root :: Option[Int],
        f :: &BinaryTreeNode[TreapNode[T]] -> FindBehavior,
    ) -> Option[type (&T)] => (
        match root with (
            | :None => :None
            | :Some root => (
                let node = &arena^.[root];
                match f(node) with (
                    | :Here => :Some &node^.data.data
                    | :Left => find_impl(arena, node^.left, f)
                    | :Right => find_impl(arena, node^.right, f)
                )
            )
        )
    );
    const find = [T] (
        self :: &Treap[T],
        f :: &BinaryTreeNode[TreapNode[T]] -> FindBehavior,
    ) -> Option[type (&T)] => (
        find_impl(&self^.arena^, self^.root, f)
    );

    const into_iter_impl = [T] (
        arena :: &mut Arena[T],
        root :: Option[Int],
        consumer :: T -> (),
    ) => (
        match root with (
            | :None => ()
            | :Some root_index => (
                let node = &arena^.[root_index];
                into_iter_impl(arena, node^.left, consumer);
                consumer(node^.data.data);
                into_iter_impl(arena, node^.right, consumer);
            )
        )
    );

    const into_iter = [T] (self :: Treap[T]) -> std.iter.Iterable[T] => {
        .iter = @move consumer => (
            into_iter_impl(self.arena, self.root, consumer)
        ),
    };
);

const Ordering = newtype oneof (
    | :Less
    | :Equal
    | :Greater
);

const compare = [T] (a :: T, b :: T) -> Ordering => (
    if a < b then :Less else if a > b then :Greater else :Equal
);

const KV = [K, V] newtype {
    .key :: K,
    .value :: V,
};

const OrdMap = [K, V] newtype {
    .compare :: (&K, &K) -> Ordering,
    .inner :: Treap[KV[K, V]],
};
impl OrdMap as module (
    const new_with_compare = [K, V] (
        compare :: (&K, &K) -> Ordering,
    ) -> OrdMap[K, V] => {
        .compare,
        .inner = Treap.new(&mut ArrayList.new()),
    };

    const set = [K, V] (
        self :: &mut OrdMap[K, V],
        key :: K,
        value :: V,
    ) => (
        let { less, greater_or_equal } :: { _, _ } = Treap.split(self^.inner, node => (
            let kv = &node^.data.data;
            match self^.compare(&kv^.key, &key) with (
                | :Less => :Left
                | :Equal => :Right
                | :Greater => :Right
            )
        ));
        let { equal, greater } :: { _, _ } = Treap.split(greater_or_equal, node => (
            let kv = &node^.data.data;
            match self^.compare(&kv^.key, &key) with (
                | :Less => panic("unreachable")
                | :Equal => :Left
                | :Greater => :Right
            )
        ));
        let new_node = Treap.singleton[KV[K, V]](
            { .key, .value },
            .arena = less.arena,
        );
        self^.inner = Treap.join(less, Treap.join(new_node, greater));
    );

    const get = [K, V] (
        self :: &OrdMap[K, V],
        key :: &K,
    ) -> Option[type (&V)] => (
        Treap.find(&self^.inner, node => (
            let kv = &node^.data.data;
            match self^.compare(key, &kv^.key) with (
                | :Less => :Left
                | :Equal => :Here
                | :Greater => :Right
            )
        )) |> Option.map(kv => &kv^.value)
    );

    const into_iter = [K, V] (self :: OrdMap[K, V]) -> std.iter.Iterable[KV[K, V]] => (
        Treap.into_iter(self.inner)
    );

    const from_iter = [K, V] (
        iter :: std.iter.Iterable[KV[K, V]],
        .compare :: (&K, &K) -> Ordering,
    ) -> OrdMap[K, V] => (
        let mut result = OrdMap.new_with_compare(compare);
        for ({ .key, .value } :: KV[_, _]) in iter do (
            set(&mut result, key, value);
        );
        result
    );
);

const OrdSet = [T] newtype {
    .inner :: OrdMap[T, type ()],
};
impl OrdSet as module (
    const new_with_compare = [T] (
        compare :: (&T, &T) -> Ordering,
    ) -> OrdSet[T] => {
        .inner = OrdMap.new_with_compare(compare),
    };
    const insert = [T] (self :: &mut OrdSet[T], value :: T) => (
        OrdMap.set(&mut self^.inner, value, ());
    );
    const contains = [T] (self :: &OrdSet[T], value :: &T) -> Bool => (
        match OrdMap.get(&self^.inner, value) with (
            | :Some _ => true
            | :None => false
        )
    );
);

const PriorityQueue = [T] newtype {
    .compare :: (&T, &T) -> Ordering,
    .inner :: Treap[T],
};
impl PriorityQueue as module (
    const new_with_compare = [T] (
        compare :: (&T, &T) -> Ordering,
    ) -> PriorityQueue[T] => {
        .compare,
        .inner = Treap.new(&mut ArrayList.new()),
    };
    const new = [T] () -> PriorityQueue[T] => (
        new_with_compare(@move (a, b) => compare(a^, b^))
    );
    const new_with_key = [T, K] (key :: &T -> K) -> PriorityQueue[T] => (
        new_with_compare(@move (a, b) => compare(key(a), key(b)))
    );
    const pop = [T] (self :: &mut PriorityQueue[T]) -> Option[T] => (
        let mut found_rightmost = false;
        let { rest, highest_priority } :: { _, _ } = Treap.split(
            self^.inner, node => with_return (
                if found_rightmost then return :Left;
                match node^.right with (
                    | :Some _ => :Left
                    | :None => (
                        found_rightmost = true;
                        :Right
                    )
                )
            )
        );
        self^.inner = rest;
        match highest_priority.root with (
            | :None => :None
            | :Some root => :Some highest_priority.arena^.[root].data.data
        )
    );
    const push = [T] (
        self :: &mut PriorityQueue[T],
        entry :: T,
    ) => (
        let { less, greater_or_equal } :: { _, _ } = Treap.split(self^.inner, node => (
            match self^.compare(&node^.data.data, &entry) with (
                | :Less => :Left
                | :Equal => :Right
                | :Greater => :Right
            )
        ));
        let { equal, greater } :: { _, _ } = Treap.split(greater_or_equal, node => (
            match self^.compare(&node^.data.data, &entry) with (
                | :Less => panic("unreachable")
                | :Equal => :Left
                | :Greater => :Right
            )
        ));
        let new_node = Treap.singleton(
            entry,
            .arena = less.arena,
        );
        self^.inner = Treap.join(less, Treap.join(Treap.join(equal, new_node), greater));
    );
);

@comment_out (
    let mut q = PriorityQueue.new();
    for i in 0..2 do (
        for _ in 0..2 do (
            &mut q |> PriorityQueue.push(i);
            print("pushed ");
            debug.println(i);
            debug.println(q);
        );
    );
    while &mut q |> PriorityQueue.pop is :Some x do (
        print("popped ");
        debug.println(x);
        debug.println(q);
    );
    panic(":)");
);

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
                    { .key, .value } :: KV[Graph.Vertex, Int]
                ) -> KV[Vec2, Int] => {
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
