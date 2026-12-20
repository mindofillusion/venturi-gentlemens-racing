use video68::priority::{schedule, Candidate, Role};
fn main() {
    let player = Candidate {
        id: 0,
        role: Role::Player,
        urgency: 0,
        retained: true,
        layer: 2,
        ground: 120,
        top: 82,
        rows: 48,
        columns: 7,
        compact: 2,
    };
    let threat = Candidate {
        id: 1,
        role: Role::Hazard,
        layer: 1,
        columns: 5,
        compact: 1,
        ..player
    };
    let objects = [player, threat, Candidate { id: 2, ..threat }];
    let mut fixed = [72; 224];
    fixed[94..102].fill(92);
    let plan = schedule(&objects, &fixed, 1, 65)
        .unwrap()
        .map(Option::unwrap);
    assert_eq!(plan.map(|p| p.columns), [2, 1, 1]);
    assert_eq!(plan.map(|p| p.first), [3, 1, 2]);
    for (group, entry) in objects.iter().zip(plan) {
        println!(
            "Objet {} / indice {} / colonnes {}",
            group.id, entry.first, entry.columns
        );
    }
}
