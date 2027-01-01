# Venturi Gentlemen’s Racing

**France 25 · Neo Geo MVS · Version 1.02**

Jeu de course indépendant en vue arrière pour un ou deux joueurs. Douze tracés français se parcourent dans les deux sens. La Sarthe ajoute une épreuve d’endurance en 600 SLM, pour un total de 25 parcours.

![Fin de carrière avec la 600 SLM, les tribunes et les confettis](docs/Apercu.gif)

Le dossier [**Rust**](rust) contient les modules de course et de rendu de la branche expérimentale IR68. Les tests et les cinq exemples fonctionnent sur ordinateur sans cartouche. Depuis la racine, lancer `cargo test --workspace --locked --offline --manifest-path rust/Cargo.toml`.

Le dépôt publie également **les sources de la mise à jour 0.95 → 1.02**, les deux compositions de fin et les projets de circuits. Les [deux éditeurs](docs/Atelier.md) disposent chacun de leur propre dépôt et de leur propre exécutable Windows. Le moteur antérieur est fourni par une image locale de la version 0.95. Le dépôt seul ne produit donc pas un jeu jouable. Aucune ROM, aucun BIOS et aucun échantillon de batterie ne sont distribués ici.

## Découvrir le projet sans cartouche

- [Venturi Circuit Editor](https://github.com/mindofillusion/venturi-circuit-editor) modifie les tracés, le relief et les décors. [Télécharger pour Windows](https://github.com/mindofillusion/venturi-circuit-editor/releases/latest).
- [Venturi Texture Editor](https://github.com/mindofillusion/venturi-texture-editor) permet de retoucher les tuiles VTX et de tester un exemple sans ROM. [Télécharger pour Windows](https://github.com/mindofillusion/venturi-texture-editor/releases/latest).
- [Ouvrir les 13 tracés](Traces) et [comparer leurs courbures et leurs pentes](Traces/Geometrie.csv).
- Lire les [partitions](musique/partitions.py) de *Tour d’honneur* et *L’Aube sur la Sarthe*, le [séquenceur Z80](finales.asm) et la [routine d’animation 68000](finale.s).
- Consulter les [résultats des essais](mesures/validation.log) et le [guide des éditeurs](docs/Atelier.md).

### Vérifier la musique et les graphismes

Sous Windows avec Python 3.11 ou plus récent, depuis la racine du dépôt, dans un environnement virtuel au choix 

```powershell
py -m pip install -r requirements.txt
py build.py
```

Le script génère les deux partitions et vérifie leurs empreintes. Il compresse puis décompresse les commandes YM2610 et contrôle chaque écriture. Avec Node.js installé, `py build.py --art` régénère aussi les images indexées de la scène de fin et compare leurs octets aux fichiers du dépôt.

### Construire la mise à jour 1.02

Cette étape nécessite une copie locale autorisée de **Venturi France 25 MVS 0.95**, VASM pour 68000 et sjasmplus pour Z80. La base attendue a pour empreinte SHA-256 `7c3b10fbfb715b120e2686c250911f6a9f05b8a7d23dab8656caad2be33ea356`. La version 1.01 ne convient pas comme entrée.

```powershell
py build.py --base "D:\roms\Venturi-France-25-v0.95-MVS.neo" --vasm "D:\outils\vasmm68k_mot.exe" --sjasmplus "D:\outils\sjasmplus.exe"
```

La construction se fait dans un répertoire temporaire. Elle vérifie les 13 tracés et l’[empreinte attendue](film.sha) avant de créer `build/Venturi-France-25-v1.02-MVS.neo`. La base reste intacte. Une sortie déjà présente est refusée.

## Ce que change la 1.02

| Écran | Morceau | Durée de la boucle |
| --- | --- | ---: |
| Fin de carrière en difficile | Tour d’honneur | 76,97 s |
| Arrivée en Sarthe | L’Aube sur la Sarthe | 74,83 s |

L’ouverture joue une fois. Le thème accompagne ensuite le défilement du décor jusqu’à un nouvel appui sur A. Les deux partitions occupent 14 194 octets, contre 59 917 avant compression. Le lecteur Z80 occupe 244 octets supplémentaires et réutilise les percussions de la base.

Sur Geolith, les 136 397 images de six courses en Sarthe et les 50 séquences de départ contrôlées concordent avec la 1.01. Les [mesures](mesures) proviennent de l’atelier de développement. La cadence sur une carte MVS physique avec NeoSD reste à confirmer.

## Crédits et périmètre

Projet indépendant issu de l’[étude de portage de Lotus Esprit Turbo Challenge](https://github.com/mindofillusion/lotus-esprit-neogeo), jeu de Magnetic Fields publié par Gremlin Graphics. Crédit au travail de Shaun Southern pour la programmation et d’Andrew Morris pour les graphismes du jeu d’origine. Les noms et marques appartiennent à leurs titulaires respectifs. Ce projet n’est affilié ni à Venturi ni à SNK.

Les essais utilisent Geolith et NullBIOS. Le dépôt n’inclut pas les outils tiers, les supports de jeu originaux, la chaîne de construction antérieure à la 0.95 ni les archives de travail privées. Aucune licence de redistribution des ressources tierces n’est accordée ici.

## Licence

Le code du jeu, les scripts et la documentation propres à Venturi Gentlemen’s Racing sont distribués sous [licence MIT](LICENSE). Les ressources de tiers et les marques restent soumises à leurs conditions respectives.
