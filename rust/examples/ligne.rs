use video68::scan::{Budget, Span};

fn main() {
    // Réserver d'abord le décor. Le pont n'occupe qu'une bande de l'écran.
    let mut fixed = [60; 512];
    fixed[100..120].fill(89);
    let mut q = Budget::from_fixed(fixed);
    let voiture = Span {
        top: 110,
        rows: 32,
        strips: 4,
    };
    assert!(q.try_add(voiture));
    assert!(!q.try_add(voiture));
    assert_eq!(q.load(140), 64);
    assert!(q.try_add(Span {
        top: 122,
        ..voiture
    }));
    println!(
        "Sous le pont {} / 96, en sortie {} / 96",
        q.load(110),
        q.load(140)
    );
}
