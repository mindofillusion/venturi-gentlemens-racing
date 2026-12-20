use video68::{
    order::Group,
    scene::{plan, Object},
};
fn vehicle(ground: i16, x: i16, columns: u16) -> Object {
    Object {
        group: Group {
            ground,
            layer: 1,
            columns,
        },
        x,
        width: 16 * columns,
        top: ground - 48,
        rows: 48,
    }
}
fn main() {
    // Les premières entrées restent prioritaires en cas de saturation.
    let cars = [
        vehicle(182, 100, 7),
        vehicle(165, 125, 5),
        vehicle(176, 85, 4),
    ];
    let fixed = [84; 224];
    let slots = plan(&cars, &fixed, 120, 160).unwrap();
    // L'auto la plus éloignée est dessinée avant le joueur. La 3e attend.
    assert_eq!(
        slots.map(|p| p.map(|s| s.first)),
        [Some(125), Some(120), None]
    );
    println!("Joueur, trafic prioritaire, trafic secondaire  {slots:?}");
}
