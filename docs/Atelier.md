# Atelier des circuits et des tuiles

Les deux interfaces utilisent AutoIt 3 sous Windows. Les traitements Python nécessitent les dépendances indiquées dans le [README](../README.md).

## Circuits

Ouvrir [editeur-traces.au3](../src/editeur-traces.au3) avec AutoIt. L’éditeur charge le tracé Ouest parisien. Utiliser **Ouvrir** pour choisir un autre fichier dans [Traces](../Traces) et **Enregistrer sous** pour travailler sur une copie. Les fichiers d’origine sont utilisés comme témoins par la construction.

Chaque projet contient 122 segments. Le tableau donne accès à la courbure et au dénivelé. La carte permet de modifier le tracé et de poser les éléments. Un plan contrasté peut servir de fond ou de point de départ à une proposition de courbure avec [plan_trace.py](../src/plan_trace.py).

Les projets VTC décrivent la géométrie des pistes. Pour les Alpilles et les Cols de Savoie, les courbes qui dépassent les limites de l’éditeur sont réparties sur les segments voisins. [Geometrie.csv](../Traces/Geometrie.csv) conserve les valeurs de la ROM. Les aperçus d’objets et de paysages issus du jeu sont remplacés par des identifiants. Le simulateur en piste et l’intégration des circuits modifiés dans la cartouche dépendent de l’atelier privé.

## Tuiles de route

Après la construction de la 1.02, exporter les 188 projets avec la commande suivante, depuis la racine du dépôt.

```powershell
py atelier/atelier.py build/Venturi-France-25-v1.02-MVS.neo export build/VTX
```

Ouvrir un fichier VTX avec [editeur-textures.au3](../src/editeur-textures.au3). Chaque tuile de 16 × 16 pixels a deux variantes de palette. Elles partagent le même dessin. Modifier une seule variante par tuile, en conservant l’indice 0 pour la transparence. Enregistrer sous un nouveau nom.

Pour appliquer les retouches, lancer `py atelier/Creer-ROM.py`. Choisir la 1.02 intacte, puis les fichiers retouchés et un nom de sortie libre. La copie utilise une case de réserve par tuile modifiée. Les changements de dessin concernent tous les emplacements qui utilisent cette tuile.

## Vérification des éditeurs

Avec AutoIt installé, adapter le chemin de son exécutable. Le premier test vérifie les 1 586 segments des 13 projets. Les deux autres requièrent la 1.02 locale.

```powershell
py autoit95.py "D:\AutoIt3\AutoIt3.exe"
py atelier/test_atelier.py build/Venturi-France-25-v1.02-MVS.neo
py atelier/test_autoit.py "D:\AutoIt3\AutoIt3.exe" build/Venturi-France-25-v1.02-MVS.neo
```
