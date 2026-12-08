include "../common.ks";
let { .part, .input } :: Input = read_input(__FILE__);

const ArrayMap = [K, V] newtype {
    .inner :: ArrayList[Option[V]],
};
impl ArrayMap as module (
    const new = [K, V] () -> ArrayMap[K, V] => {
        .inner = ArrayList.new(),
    };
    const get = [K, V] (
        self :: &ArrayMap[K, V],
        key :: &K,
    ) -> Option[type (&V)] => (
        let index = key^;
        if index >= &self^.inner |> ArrayList.length then (
            :None
        ) else (
            &self^.inner.[index] |> Option.as_ref
        )
    );
    const get_mut = [K, V] (
        self :: &mut ArrayMap[K, V],
        key :: &K,
    ) -> Option[type (&mut V)] => (
        let index = key^;
        if index >= &self^.inner |> ArrayList.length then (
            :None
        ) else (
            &mut self^.inner |> ArrayList.at_mut(index) |> Option.as_mut
        )
    );
    const add = [K, V] (
        self :: &mut ArrayMap[K, V],
        key :: K,
        value :: V,
    ) => (
        let index = key;
        for _ in 0..index + 1 - ArrayList.length(&self^.inner) do (
            &mut self^.inner |> ArrayList.push_back(:None);
        );
        let entry = &mut self^.inner |> ArrayList.at_mut(index);
        entry^ = :Some value;
    );
    const remove = [K, V] (
        self :: &mut ArrayMap[K, V],
        key :: &K,
    ) -> Option[V] => with_return (
        let index = key^;
        if index >= ArrayList.length(&self^.inner) then (
            return :None;
        );
        let entry = &mut self^.inner.[index];
        let result = entry^;
        entry^ = :None;
        result
    );
    const get_or_init = [K, V] (
        self :: &mut ArrayMap[K, V],
        key :: K,
        init :: () -> V,
    ) -> &mut V => (
        match get_mut(self, &key) with (
            | :Some value => value
            | :None => (
                add(self, key, init());
                get_mut(self, &key) |> Option.unwrap
            )
        )
    );
    const iter = [K, V] (
        self :: &ArrayMap[K, V],
    ) -> std.iter.Iterable[type { &K, &V }] => {
        .iter = @move consumer => (
            for { i, value :: &Option[V] } in (
                &self^.inner
                    |> ArrayList.iter_todo_rename
                    |> std.iter.enumerate
            ) do (
                if value^ is :Some ref value then (
                    consumer({ &i, value });
                );
            );
        ),
    };
    const iter_mut = [K, V] (
        self :: &mut ArrayMap[K, V],
    ) -> std.iter.Iterable[type { &K, &mut V }] => {
        .iter = @move consumer => (
            for { i :: Int, value :: &mut Option[V] } in (
                &mut self^.inner
                    |> ArrayList.iter_mut[Option[V]]
                    |> std.iter.enumerate[_]
            ) do (
                if value^ is :Some ref mut value then (
                    consumer({ &i, value });
                );
            );
        ),
    };
);

const Id = Int;

# a1 * var1 + a2 * var2 = value
const Equation = newtype {
    .vars :: ArrayMap[Id, Float],
    .value :: Float,
};
impl Equation as module (
    const new = () -> Equation => {
        .vars = ArrayMap.new(),
        .value = 0,
    };
    const print = (self :: &Equation) => (
        const print = std.io.print;
        let mut first = true;
        for { &id, &var } in &self^.vars |> ArrayMap.iter do (
            if var == 0 then continue;
            if first then (
                first = false;
            ) else (
                print(" + ");
            );
            print(to_string(&var));
            print(" * var");
            print(to_string(&id));
        );
        print(" = ");
        print(to_string(&self^.value));
    );
);

const print_equations = (equations :: &ArrayList[Equation]) => (
    for { i, equation } in equations |> ArrayList.iter_todo_rename |> std.iter.enumerate do (
        print(to_string(&i));
        print(". ");
        Equation.print(equation);
        print("\n");
    );
);

const solve_equations = (
    mut equations :: ArrayList[Equation],
) -> ArrayMap[Id, Float] => (
    let mut id_count = 0;
    for equation in &equations |> ArrayList.iter_todo_rename do (
        id_count = max(id_count, &equation^.vars.inner |> ArrayList.length);
    );
    let mut processed_equations = 0;
    for id in 0..id_count do (
        if processed_equations >= ArrayList.length(&equations) then (
            break;
        );
        print("processing id ");
        print(to_string[Id](&id));
        print("/");
        print(to_string[Id](&id_count));
        print(", processed ");
        print(to_string(&processed_equations));
        println(" equations");
        let nonzero_idx = with_return (
            for i in processed_equations..ArrayList.length(&equations) do (
                let equation = &equations.[i];
                let id_k = &equation^.vars
                    |> ArrayMap.get(&id)
                    |> Option.claimed
                    |> Option.unwrap_or_else(() => continue);
                if id_k != 0 then return i;
            );
            continue
        );
        &mut equations |> ArrayList.swap(processed_equations, nonzero_idx);
        let equation = &equations.[processed_equations];
        processed_equations += 1;
        # print_equations(&equations);
        for i in processed_equations..&equations |> ArrayList.length do (
            let other_equation = &mut equations |> ArrayList.at_mut(i);
            let mut k = &other_equation^.vars
                |> ArrayMap.get(&id)
                |> Option.claimed
                |> Option.unwrap_or(0);
            k /= &equation^.vars
                |> ArrayMap.get(&id)
                |> Option.claimed
                |> Option.unwrap;
            if k == 0 then continue;
            for id in id + 1..id_count do (
                let x = &mut other_equation^.vars |> ArrayMap.get_or_init(id, () => 0);
                x^ -= k * (&equation^.vars
                    |> ArrayMap.get(&id)
                    |> Option.claimed
                    |> Option.unwrap_or(0));
            );
            other_equation^.value -= k * equation^.value;
            &mut other_equation^.vars |> ArrayMap.remove(&id);
        );
    );
    println("elimination done");
    let mut answer = ArrayMap.new[_, _]();
    print_equations(&equations);
    for i in std.range.reverse_range(0, processed_equations) do unwindable skip_equation (
        print("finding answer ");
        print(to_string(&i));
        print("/");
        println(to_string(&processed_equations));
        let equation = &equations.[i];
        let id = with_return (
            for id in 0..id_count do (
                let k = &equation^.vars
                    |> ArrayMap.get(&id)
                    |> Option.claimed
                    |> Option.unwrap_or(0);
                if k != 0 then (
                    return id;
                );
            );
            panic("unreachable")
        );
        let mut value = equation^.value;
        for other_id in id + 1..id_count do (
            if &equation^.vars |> ArrayMap.get(&other_id) is :Some &k then (
                if k != 0 then (
                    let other_value = &answer
                        |> ArrayMap.get(&other_id)
                        |> Option.claimed
                        |> Option.unwrap_or_else(() => unwind skip_equation ());
                    value -= k * other_value;
                );
            );
        );
        value /= &equation^.vars
            |> ArrayMap.get(&id)
            |> Option.claimed
            |> Option.unwrap;
        &mut answer |> ArrayMap.add(id, value);
    );
    answer
);

const Solver = newtype {
    .equations :: ArrayList[Equation],
};

const Coords = newtype {
    .x :: Float,
    .y :: Float,
};

impl Coords as module (
    const parse = (s :: String) -> Coords => (
        let :Some { x, y } :: Option[type { _, _ }] = s
            |> String.split_once(',');
        (
            let x = x |> String.trim_prefix("+");
            let y = y |> String.trim_prefix("+");
            { .x = String.parse(x), .y = String.parse(y) }
        )
    );
);

const Location = newtype {
    .name :: String,
    .x :: Id,
    .y :: Id,
};

let mut locations = ArrayMap.new();
let mut equations = ArrayList.new[_]();

let add_xy_equations = (
    f :: (&mut Equation, &Location -> Id, &Coords -> Float) -> ()
) => (
    let g = (loc_f :: &Location -> Id, coord_f :: &Coords -> Float) => (
        let mut equation = Equation.new();
        f(&mut equation, loc_f, coord_f);
        &mut equations |> ArrayList.push_back(equation);
    );
    g(loc => loc^.x, coords => coords^.x);
    g(loc => loc^.y, coords => coords^.y);
);

let names = ArrayList.new();
let name_index = (name :: String) -> Int => with_return (
    for { i, existing_name :: &String } in (
        &names
            |> ArrayList.iter_todo_rename
            |> std.iter.enumerate
    ) do (
        if existing_name^ == name then (
            return i;
        );
    );
    let i = ArrayList.length(&names);
    &mut names |> ArrayList.push_back(name);
    i
);

let mut next_id = 0;
let gen_id = () => (
    next_id += 1;
    next_id
);

let get_location = (name :: String) -> &Location => (
    &ArrayMap.get_or_init(
        &mut locations,
        name_index(name),
        () => {
            .name,
            .x = gen_id(),
            .y = gen_id(),
        },
    )^
);

for { i, line } in input |> String.lines |> std.iter.enumerate do (
    if line == "" then continue;
    print("parsing line ");
    println(to_string(&i));
    let :Some { name, description } :: Option[type { _, _ }] = line
        |> String.split_once_str(" is ");
    let location = get_location(name);
    if description |> String.strip_prefix("at ") is :Some coords then (
        let coords = Coords.parse(coords);
        add_xy_equations((equation, var, coord) => (
            &mut equation^.vars |> ArrayMap.add(var(location), 1);
            equation^.value = coord(&coords);
        ));
        continue;
    );
    if description |> String.strip_prefix("between ") is :Some s then (
        let :Some { a_name, b_name } :: Option[type { _, _ }] = s
            |> String.split_once_str(" and ");
        let a = get_location(a_name);
        let b = get_location(b_name);
        add_xy_equations((equation, var, coord) => (
            &mut equation^.vars |> ArrayMap.add(var(location), 2);
            &mut equation^.vars |> ArrayMap.add(var(a), -1);
            &mut equation^.vars |> ArrayMap.add(var(b), -1);
        ));
        continue;
    );
    if description |> String.split_once_str(" from ") is :Some {
        delta, from_name
    } then (
        let delta = Coords.parse(delta);
        let from = get_location(from_name);
        add_xy_equations((equation, var, coord) => (
            &mut equation^.vars |> ArrayMap.add(var(location), 1);
            &mut equation^.vars |> ArrayMap.add(var(from), -1);
            equation^.value = coord(&delta);
        ));
        continue;
    );
    panic("unrecognized description");
);
# debug.println(&equations);
let values = solve_equations(equations);
# debug.println(values);
let location = get_location(match part with (
    | :Part1 => "SHOVEL"
    | :Part2 => "X"
));
let x = &values |> ArrayMap.get(&location^.x) |> Option.unwrap;
let y = &values |> ArrayMap.get(&location^.y) |> Option.unwrap;
print("answer = ");
print(to_string(x));
print(",");
print(to_string(y));
print("\n");
