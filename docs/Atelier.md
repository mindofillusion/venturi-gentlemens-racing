# Éditeurs de Venturi Gentlemen’s Racing

Les deux éditeurs sont distribués séparément. Chaque dépôt contient ses sources, sa documentation, ses tests et un ZIP pour Windows x64. Extrayez le ZIP complet avant de lancer le programme.

| Projet | Exemple sans cartouche | Téléchargement |
| --- | --- | --- |
| [Venturi Circuit Editor](https://github.com/mindofillusion/venturi-circuit-editor) | Dijon-Prenois et douze autres circuits VTC | [Version Windows](https://github.com/mindofillusion/venturi-circuit-editor/releases/latest) |
| [Venturi Texture Editor](https://github.com/mindofillusion/venturi-texture-editor) | Vibreur en deux calques au format VTX1 | [Version Windows](https://github.com/mindofillusion/venturi-texture-editor/releases/latest) |

## Modifier un circuit

Ouvrez une copie d’un des [13 projets VTC](../Traces) avec Venturi Circuit Editor. Chaque tracé comporte 122 segments. La carte et le tableau permettent de modifier les courbes, les pentes et les éléments du parcours. Le [guide de l’éditeur](https://github.com/mindofillusion/venturi-circuit-editor#readme) décrit également le calage sur un plan et l’export PNG.

Conservez les fichiers d’origine pour la vérification de la construction. Pour les Alpilles et les Cols de Savoie, certaines courbes sont réparties sur les segments voisins afin de respecter les limites de l’éditeur. [Geometrie.csv](../Traces/Geometrie.csv) conserve les valeurs de référence. La simulation en piste et l’intégration des circuits modifiés dans la cartouche relèvent de l’atelier privé.

## Retoucher une tuile de route

Pour travailler avec les textures du jeu, partez d’une copie locale intacte de Venturi France 25 MVS 1.02. Depuis le dossier de **Venturi Texture Editor**, suivez le [guide des tuiles de route](https://github.com/mindofillusion/venturi-texture-editor#readme) pour extraire les 188 projets VTX, modifier une variante par motif et créer une nouvelle image. Les deux variantes de palette partagent le même dessin.

## Construire le jeu

La [construction de la mise à jour 1.02](../README.md#construire-la-mise-à-jour-102) est indépendante des éditeurs. Elle utilise [le codec des tuiles](../atelier/codec.py) et [la liste des cases réservées](../atelier/reserve.bin) pour protéger les emplacements graphiques destinés aux retouches.

## Validation de la séparation

La reconstruction effectuée depuis [les sources du jeu après séparation](https://github.com/mindofillusion/venturi-gentlemens-racing/tree/3a4b591721cec967b87ba67fa3b8d39e409fd630) a produit une image 1.02 identique à la référence à partir de la base MVS 0.95. Les deux éditeurs sont restés hors du répertoire de construction.

| Contrôle | Résultat |
| --- | --- |
| Modules Rust de course et de rendu | 58 tests réussis |
| Tracés de la construction | 13 circuits, 1 586 segments vérifiés |
| Graphismes indexés et flux YM2610 | Fichiers et commandes identiques aux références |
| [Empreinte SHA-256 de la ROM 1.02](../film.sha) | `21c72d86ebfff26d4a1ed84261d342a0a789e05685e2d7adba1997544782471c` |

Les [tests de Venturi Texture Editor 0.1.0](https://github.com/mindofillusion/venturi-texture-editor/tree/v0.1.0/atelier) ont vérifié séparément les 188 variantes VTX. La réintégration des projets enregistrés sans retouche a conservé la même empreinte. Les modifications de test des 94 motifs ont utilisé des cases distinctes.
