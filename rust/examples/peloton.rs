//! Trois véhicules sur la même bande. Le décor contient une enseigne
//! facultative de deux colonnes. On peut la retirer en entier si nécessaire.
use action68::routing::{block_lanes, first_ahead, target_for};
use video68::{
    horizon::Horizon,
    priority::{schedule, Candidate, Role},
    reserve::minimum,
};

fn main() {
    // Le véhicule devant nous est assez proche. Le voisin ne bloque ni la
    // file de gauche ni celle de droite. Le peloton est décalé à gauche.
    let gaps = [-2, 0, 34, 58];
    let blocked = block_lanes(0, -76, 76, 0);
    let sum = -228;
    if first_ahead(&gaps, 40) < gaps.len() as u16 {
        assert_eq!(target_for(0, 0, blocked, sum), 76);
        assert_eq!(target_for(2, 0, blocked, sum), -76);
        let occupied = block_lanes(76, -76, 76, blocked);
        assert_eq!(target_for(0, 0, occupied, sum), -76);
    }

    let player = Candidate {
        id: 1,
        role: Role::Player,
        urgency: 0,
        retained: true,
        layer: 1,
        ground: 108,
        top: 77,
        rows: 32,
        columns: 7,
        compact: 2,
    };
    let hazard = Candidate {
        id: 2,
        role: Role::Hazard,
        ground: 96,
        columns: 5,
        compact: 1,
        ..player
    };
    let distant = Candidate {
        id: 3,
        role: Role::Traffic,
        ground: 92,
        columns: 2,
        compact: 1,
        ..player
    };
    let cars = [player, hazard, distant];
    let mut fixed = [80; 224];
    fixed[94..102].fill(94);
    let budget = minimum(&cars, &fixed, 64, Role::Hazard).unwrap();
    assert_eq!(budget.first_congested(), Some(94));
    assert_eq!(budget.relief[94], 1);
    assert!(budget.can_fix_with_scenery());
    // Retirer la chaîne complète, jamais une seule colonne d'une enseigne.
    if !budget.fits() {
        fixed[94..102].fill(92);
    }
    let plan = schedule(&cars, &fixed, 1, 65).unwrap().map(Option::unwrap);
    assert_eq!(plan.map(|p| p.columns), [2, 1, 1]);
    assert_eq!(plan.map(|p| p.first), [3, 2, 1]);
    println!(
        "Premier indice de chaque voiture {:?}",
        plan.map(|p| p.first)
    );

    // Alternative à coût constant pour les lignes de l'horizon en duo.
    let horizon = Horizon {
        smallest: 65,
        crowded: 17,
        retain: 1,
    };
    assert!(horizon.skip(65, 17, 1, false));
    assert!(!horizon.skip(65, 17, 1, true));
    assert!(!horizon.skip(65, 17, 0, false));
}
