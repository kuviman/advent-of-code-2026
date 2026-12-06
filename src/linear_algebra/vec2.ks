const Vec2 = newtype { Int, Int };

impl Vec2 as module (
    const eq = (a :: Vec2, b :: Vec2) -> Bool => (
        a.0 == b.0 and a.1 == b.1
    );

    const add = (a :: Vec2, b :: Vec2) -> Vec2 => (
        { a.0 + b.0, a.1 + b.1 }
    );

    const sub = (a :: Vec2, b :: Vec2) -> Vec2 => (
        { a.0 - b.0, a.1 - b.1 }
    );

    const dot = (a :: Vec2, b :: Vec2) -> Int => (
        a.0 * b.0 + a.1 * b.1
    );

    const div = (v :: Vec2, x :: Int) -> Vec2 => (
        if v.0 % x != 0 or v.1 % x != 0 then (
            panic("non-divisible");
        );
        { v.0 / x, v.1 / x }
    );
);
