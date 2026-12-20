# Venturi Gentlemen’s Racing en Rust

Ce dossier rassemble les routines de course et d’affichage de la branche expérimentale **Venturi IR68**, avec les quatre bibliothèques locales utilisées pour les tester. Les bibliothèques sont compatibles `no_std`. Les tests et les exemples s’exécutent sur ordinateur sans ROM, BIOS ni dépendance à télécharger.

Pour commencer, depuis la racine du dépôt, avec Rust et Cargo installés (essais sous Windows avec Rust 1.98.1) 

```sh
cd rust
cargo test --workspace --locked --offline
cargo run --example peloton --locked --offline
cargo build --workspace --release --locked --offline
```

Le premier exemple choisit une file de dépassement, puis calcule comment afficher trois véhicules lorsque la place manque sur certaines lignes de l’écran. Il écrit dans le terminal. Les autres exemples se lancent en remplaçant `peloton` par [`virage`](examples/virage.rs), [`ligne`](examples/ligne.rs), [`priorites`](examples/priorites.rs) ou [`balayage`](examples/balayage.rs).

## Où lire le code

| Sujet | Source |
| --- | --- |
| Sélection des 18 adversaires, compteurs et synchronisation vidéo | [venturi](src/lib.rs) |
| Progression sur le circuit, perte de vitesse, contacts latéraux, calcul du relief | [race68](crates/race68/src/lib.rs) |
| Choix de trajectoire et détection de la voiture précédente | [action68 · routing](crates/action68/src/routing.rs) |
| Début et fin d’une collision, classement | [action68 · traffic](crates/action68/src/traffic.rs) |
| Tri par profondeur et place du second joueur | [video68 · traffic](crates/video68/src/traffic.rs) |
| Limites de sprites par ligne et ordre des plans | [scan](crates/video68/src/scan.rs), [scene](crates/video68/src/scene.rs), [priority](crates/video68/src/priority.rs) |
| Transferts vidéo, palettes et fenêtres de balayage | [video68](crates/video68/src/lib.rs), [fade](crates/video68/src/fade.rs), [raster](crates/video68/src/raster.rs) |
| Arithmétique, commandes et compteurs | [arcade68](crates/arcade68/src/lib.rs) |

### Suivre un dépassement à la ligne d’arrivée

Les distances longitudinales reviennent à zéro à chaque tour. Quand le joueur se trouve à 65 530 et qu’un adversaire se trouve à 3, la distance vers l’avant vaut 9. La fonction `project` calcule cet écart sur 16 bits et transmet les véhicules à portée. La file `traffic::insert` les classe du plus éloigné au plus proche. Lorsque le budget impose une limite, `traffic::finish` conserve les adversaires proches et insère l’autre joueur. Les [tests du jeu](tests/venturi.rs) vérifient ce passage de tour, le tri en duo et les plages du registre vidéo.

## Périmètre de la publication

Le module principal réunit les entrées de `course20.rs` et de `heads23.rs` avec le module partagé `video68::raster` de la distribution IR68 23. Le projet Cargo réunit les sources portables et leurs modèles de référence. Certaines routines sont des variantes d’essai. Leur présence ici ne signifie pas qu’elles tournent toutes dans la même cartouche.

La compilation produit des bibliothèques Rust. Le jeu Neo Geo utilise aussi des routines 68000 et Z80, des ressources graphiques et sonores et une étape de liaison spécifique à la cartouche. La chaîne privée de construction, les images de cartouche et le compilateur IR68 sont hors de ce dossier. Le [processus de mise à jour 1.02](../README.md) reste indépendant.
