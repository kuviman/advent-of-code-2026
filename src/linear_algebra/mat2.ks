const Mat2 = newtype { Vec2, Vec2 };

impl Mat2 as module (
    const col = (m :: Mat2, i :: Int) -> Vec2 => (
        if i == 0 then (
            { m.0.0, m.1.0 }
        ) else if i == 1 then (
            { m.0.1, m.1.1 }
        ) else (
            panic("huh");
            { 0, 0 }
        )
    );
    const mul_vec = (m :: Mat2, v :: Vec2) -> Vec2 => (
        { Vec2.dot(m.0, v), Vec2.dot(m.1, v) }
    );
    const mul = (a :: Mat2, b :: Mat2) -> Mat2 => (
        {
            { Vec2.dot(a.0, Mat2.col(b, 0)), Vec2.dot(a.0, Mat2.col(b, 1)) },
            { Vec2.dot(a.1, Mat2.col(b, 0)), Vec2.dot(a.1, Mat2.col(b, 1)) },
        }
    );
    const transpose = (m :: Mat2) -> Mat2 => (
        {
            { m.0.0, m.1.0 },
            { m.0.1, m.1.1 },
        }
    );
    const det = (m :: Mat2) -> Int => (
        m.0.0 * m.1.1 - m.0.1 * m.1.0
    );

    const div = (m :: Mat2, x :: Int) -> Mat2 => (
        {
            Vec2.div(m.0, x),
            Vec2.div(m.1, x),
        }
    );

    const inverse_rat = (m :: Mat2) -> { Mat2, Int } => (
        let d = Mat2.det(m);
        let res :: { Mat2, Int } = {
            {
                { m.1.1, -m.0.1 },
                { -m.1.0, m.0.0 },
            },
            d,
        };
        # debug.println(Mat2.div(Mat2.mul(m, res.0), res.1));
        res
    );
);
