# Conventions du dépôt

Ces règles gardent tous les projets lisibles de la même façon. Elles valent pour
Rwenz Lab comme pour toute personne qui propose une modification.

## Langue

| Où | Langue |
| --- | --- |
| Noms de dossiers et de fichiers | anglais |
| Code : variables, fonctions, classes, constantes | anglais |
| Commentaires du code | français |
| Documentation, leçons, journaux d'essai | français |

## Nommage

Noms de dossiers et de fichiers en minuscules, sans espaces ni accents, mots séparés
par des tirets.

| Élément | Règle | Exemple |
| --- | --- | --- |
| Projet | numéro à deux chiffres + nom court | `projects/01-drawing-arm/` |
| Dossier de croquis Arduino | même nom que le `.ino`, tirets bas (exigé par Arduino IDE) | `firmware/drawing_arm/drawing_arm.ino` |
| Fonction MATLAB | même nom que la fonction, tirets bas (exigé par MATLAB) | `tools/simulate_arm.m` |
| Pièce imprimée | `part-name`, suffixe `-xN` si imprimée N fois | `upper-arm.stl`, `spacer-x2.stl` |
| Leçon | numéro + sujet | `docs/lessons/02-inverse-kinematics.md` |
| Journal d'essai | `YYYY-MM-DD-topic` | `docs/test-logs/2027-01-10-first-square.md` |
| Version d'un projet | étiquette Git `project-name/vX.Y` | `drawing-arm/v0.1` |

Jamais de version dans un nom de fichier (`upper-arm-v3-final.stl`) : l'historique
est dans Git, la version dans les étiquettes.

## Style de code

- `camelCase` pour les variables et les fonctions (`targetAngle`, `moveToPoint()`).
- `PascalCase` pour les classes et les structures (`ServoJoint`).
- `UPPER_SNAKE_CASE` pour les constantes (`UPPER_ARM_LENGTH_MM`).
- L'unité figure dans le nom dès qu'il y en a une : `_mm`, `_deg`, `_rad`, `_us`, `_ms`, `_v`.
- Les commentaires expliquent **pourquoi**, pas ce que la ligne fait déjà.
- Chaque fichier source commence par son en-tête de licence :

```cpp
// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later
```

Dans un fichier MATLAB, cet en-tête suit le texte d'aide de la fonction, que `help`
affiche.

## Structure d'un projet

```text
projects/NN-project-name/
├── README.md            fiche projet (gabarit : shared/templates/project-readme.md)
├── firmware/
│   ├── platformio.ini   carte, plateforme et bibliothèques figées
│   ├── project_name/    croquis : project_name.ino + .h/.cpp, petite page web comprise
│   └── data/            page web plus lourde, pour la mémoire LittleFS (facultatif)
├── hardware/
│   ├── cad/             sources FreeCAD (.FCStd) + exports .step
│   ├── stl/             pièces prêtes à trancher
│   ├── electronics/     schéma (source KiCad ou Fritzing + PDF/PNG)
│   ├── bom.csv          nomenclature
│   └── printing.md      réglages d'impression par pièce
├── docs/
│   ├── technical-dossier.md
│   ├── lessons/
│   ├── test-logs/
│   └── images/
└── tools/               scripts de calcul et d'analyse
```

Un élément ne va dans `shared/` que lorsqu'un deuxième projet en a besoin.

## Matériel

- Un STL est réexporté depuis sa source FreeCAD **dans le même commit** que la
  modification de la source, avec l'export `.step`.
- Les dimensions clés (longueurs de segments, logements de servos) vivent dans une
  table de paramètres FreeCAD nommée, pas dans les esquisses.
- La version de FreeCAD utilisée est indiquée dans le README du projet.
- Pas de fichiers tranchés (`.gcode`, `.3mf` de trancheur) : seuls les réglages
  de `printing.md` sont partagés.
- Une pièce de tiers n'entre qu'avec une licence compatible et un crédit. Sinon,
  un lien vers la page d'origine.

## Firmware

- Nom et mot de passe Wi-Fi dans `secrets.h`, jamais commité. Un modèle
  `secrets.example.h` l'accompagne.
- Une page web légère est intégrée au croquis dans un en-tête (par exemple `page.h`) :
  un seul téléversement suffit, sans greffon pour Arduino IDE. Si elle grossit
  (plusieurs fichiers, bibliothèques JavaScript, images), elle passe dans `data/` et
  s'envoie avec `pio run -t uploadfs`.
- Toute bibliothèque ajoutée doit avoir une licence compatible avec la GPL-3.0
  (MIT, BSD, Apache-2.0, LGPL, GPL-3.0). Une bibliothèque « GPL-2.0 only » ne l'est pas.
- Les versions des bibliothèques sont figées dans `platformio.ini` et recopiées
  dans le README du projet pour les utilisateurs d'Arduino IDE.

## Ce qui n'entre jamais dans le dépôt

- Vidéos, rushes, projets de montage, photos en pleine résolution.
- Scripts des épisodes et plan éditorial (gardés à part).
- Mots de passe, clés, fichiers `secrets.h`.
- Fichiers de plus de quelques Mo sans raison (GitHub refuse au-delà de 100 Mo).

## Branches, commits et versions

- `main` contient toujours un état qui fonctionne.
- Le travail en cours se fait sur une branche préfixée par sa nature (`feat/`, `fix/`, `docs/`, `refactor/`, `test/`, `ci/`, `chore/`)
  suivie de quelques mots en anglais, en minuscules, séparés par des tirets (par exemple
  `feat/drawing-arm-web-page`), et fusionnée par demande de fusion. Voir aussi
  [AGENTS.md](AGENTS.md).
- Un commit = un changement compréhensible. Le message dit ce qui change et pourquoi,
  surtout pour les fichiers FreeCAD dont GitHub ne montre pas les différences
  (« allonge le bras supérieur de 80 à 90 mm pour agrandir la zone »).
- Une étiquette `project-name/vX.Y` marque un état cohérent du projet (firmware,
  pièces et docs qui vont ensemble), par exemple au premier carré tracé, puis à la
  publication de la série.
