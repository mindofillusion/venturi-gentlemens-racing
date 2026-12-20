use video68::{
    order::{Group, Placement},
    scene::{plan, Object},
};

#[test]
fn compare_with_direct_scan() {
    let mut state = 68014u32;
    let mut random = |n: u16| {
        state = state.wrapping_mul(1664525).wrapping_add(1013904223);
        ((state >> 16) as u16) % n
    };
    for _ in 0..2048 {
        let mut fixed: [u16; 224] = core::array::from_fn(|_| random(40) + 32);
        fixed[random(224) as usize] = random(40) + 70;
        let objects: [Object; 12] = core::array::from_fn(|_| Object {
            group: Group {
                ground: random(5) as i16,
                layer: random(4) as i16,
                columns: random(10),
            },
            x: random(480) as i16 - 80,
            width: random(100),
            top: random(1024) as i16 - 512,
            rows: random(41) * 16,
        });
        let end = 100 + random(72);
        let got = plan(&objects, &fixed, 100, end).unwrap();
        let mut slots = end - 100;
        let mut survivors = Vec::new();
        for (i, &o) in objects.iter().enumerate() {
            let c = o.group.columns;
            if c == 0 || c > slots || o.width == 0 || o.x >= 320 || o.x + o.width as i16 <= 0 {
                continue;
            }
            let lines: Vec<usize> = (0..224)
                .filter(|&y| ((y as i16 - o.top) & 511) < o.rows as i16)
                .collect();
            if lines.is_empty() || lines.iter().any(|&y| fixed[y] + c > 96) {
                continue;
            }
            for y in lines {
                fixed[y] += c
            }
            slots -= c;
            survivors.push((o.group.layer, o.group.ground, i, c));
        }
        survivors.sort();
        let mut expected = [None; 12];
        let mut first = 100;
        for (_, _, i, columns) in survivors {
            expected[i] = Some(Placement { first, columns });
            first += columns;
        }
        assert_eq!(got, expected);
    }
}
