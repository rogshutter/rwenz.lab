# Rwenz Lab

Les robots de la chaîne TikTok **Rwenz Lab** : robotique et électronique expliquées
pas à pas, en français, depuis la RDC.

Chaque projet de ce dépôt est complet : code de la carte, pièces à imprimer en 3D,
schémas, nomenclature, leçons pour l'enseignant et journal des essais. Tout est fait
pour qu'un élève, un enseignant ou un club puisse refaire le robot vu en vidéo.

## Projets

| N° | Projet | Description | Statut |
| --- | --- | --- | --- |
| 01 | [Bras qui dessine](projects/01-drawing-arm/) | Bras à deux articulations (3 servos SG90, ESP32) qui reproduit un dessin fait au doigt sur un téléphone | En conception |
| 02 | Yeux animatroniques | Deux yeux qui regardent et clignent, puis suivent un visage | Prévu |
| 03 | Robot marcheur | Petit robot à deux servos qui marche en se dandinant | Prévu |
| 04 | Suiveur solaire | Plateforme à deux axes qui suit le soleil avec quatre photorésistances | Prévu |

## Organisation du dépôt

```text
projects/NN-project-name/   un dossier par robot, toujours la même structure
  firmware/                 code de la carte (PlatformIO, ouvrable dans Arduino IDE)
  hardware/                 CAO FreeCAD, STL, schéma électrique, nomenclature
  docs/                     dossier technique, leçons, journal d'essais
  tools/                    scripts de calcul
shared/                     ce qui sert à plusieurs robots (code, pièces, montages)
LICENSES/                   textes complets des licences
```

Les conventions (nommage, langue, versions, licences) sont décrites dans
[CONTRIBUTING.md](CONTRIBUTING.md).

## Refaire un robot

1. Ouvre le dossier du projet et lis son `README.md` : matériel, étapes, précautions.
2. Imprime les pièces de `hardware/stl/` avec les réglages de `hardware/printing.md`.
3. Câble en suivant `hardware/electronics/`.
4. Envoie le firmware avec PlatformIO (`pio run -t upload`) ou Arduino IDE.

Pour récupérer exactement la version montrée dans une vidéo, prends l'étiquette Git
citée dans la vidéo (par exemple `drawing-arm/v1.0`) dans l'onglet *Tags* de GitHub.

## Licences

| Contenu | Licence |
| --- | --- |
| Code (firmware, scripts, pages web) | [GPL-3.0-or-later](LICENSES/GPL-3.0-or-later.txt) |
| Matériel (CAO, STL, schémas électriques) | [CERN-OHL-S-2.0](LICENSES/CERN-OHL-S-2.0.txt) |
| Documentation (dossiers, leçons, images) | [CC BY-SA 4.0](LICENSES/CC-BY-SA-4.0.txt) |

Tu peux refaire, modifier et même vendre ces robots. En échange, si tu distribues une
version modifiée, tu publies tes modifications sous la même licence et tu cites
Rwenz Lab. Le nom et le logo Rwenz Lab ne sont pas couverts par ces licences.
Détails dans [LICENSE.md](LICENSE.md).
