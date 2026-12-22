# 01 · Bras qui dessine

Un bras à deux articulations, piloté par une ESP32 et trois servos SG90, qui
reproduit sur papier ce qu'on dessine du doigt sur un téléphone, sans internet.
Il sert à enseigner la notion clé des bras robots : la cinématique inverse,
c'est-à-dire calculer les angles qui amènent la main à un point.

| | |
| --- | --- |
| **Statut** | En conception |
| **Dernière version** | aucune pour l'instant (première étiquette prévue : `drawing-arm/v0.1` au premier carré tracé) |
| **Niveau** | Débutant à intermédiaire |
| **Notions** | servomoteur, impulsion PWM, cinématique directe et inverse, Wi-Fi, alimentation et sécurité LiPo |
| **Zone de dessin** | 100 × 65 mm |
| **FreeCAD** | 1.1.4 · [Modèle et montage](hardware/cad/) |

[Manuel illustré de fabrication et de montage](docs/drawing-arm-manual.pdf) · [Réglages et essais du pilote](firmware/README.md)

![Rendu du bras déployé](docs/images/assembly.png)

[Pièces STL et STEP](hardware/stl/) · [OrcaSlicer](hardware/printing.md) · [Revue mécanique](hardware/mechanical-review.md) · [Gabarit A4](hardware/calibration-sheet.pdf) · [Schéma KiCad et PDF](hardware/electronics/)

[Montage du collier réglable](hardware/cad/README.md#changer-de-stylo) · [Vue éclatée](docs/images/exploded-clamp.png)

**Avant impression des bras** · [Fiche SG90 à taille réelle](hardware/gauges/sg90-check.pdf) · [Témoins S1 et S2](hardware/gauges/) · [Écarts simulés](docs/test-logs/pivot-clearances.csv)

## Ce qu'il te faut

ESP32, 3 servos SG90, batterie LiPo 3S et sa protection par cellule, abaisseur 5 V, interrupteur, fusible 3 A,
condensateur 1000 µF, deux résistances (100 kΩ et 22 kΩ), PLA, PC, ePLA-LW, vis moletée et écrou M3, multimètre.
Liste complète : [hardware/bom.csv](hardware/bom.csv).

## Avancement

| Jalon | Travail | État |
| --- | --- | --- |
| J1 | Alimentation réglée à 5,0 V | à faire |
| J2 | Un servo bouge | firmware prêt, à essayer |
| J3 | Batterie surveillée | code prêt, essai E2 à faire |
| J4 | Pièces imprimées | CAO et STL prêts, impression à valider |
| J5 | Bras monté et étalonné | à faire |
| J6 | Premier carré tracé | à faire |
| J7 | Dessin depuis le téléphone | interface intégrée, essai E8 à faire |
| J8 | Démo « Rwenz Lab » | à faire |

## Précautions

- **Règle l'abaisseur à 5,0 V au multimètre avant d'y brancher quoi que ce soit.**
  Mal réglé, il envoie 12 V et détruit l'ESP32 et les servos.
- Débranche la batterie et isole le rail 5 V externe de la carte avant de brancher l’USB.
- Charge la LiPo uniquement avec un chargeur à équilibrage, sous surveillance.

## Firmware

Le pilote intègre la surveillance 3S, le tracé XY et une interface locale facultative. Le tracé est verrouillé avant étalonnage. Ouvre le moniteur série
à 115200 bauds et tape `help`.

| Bibliothèque | Version | Licence |
| --- | --- | --- |
| [ESP32Servo](https://github.com/madhephaestus/ESP32Servo) | 6.0.0 | LGPL-2.1-or-later |

Avec PlatformIO, la compilation utilise la plateforme `espressif32` 6.13.0, qui
embarque le cœur Arduino-ESP32 2.0.17. Arduino IDE installe plutôt le cœur 3.x :
ESP32Servo le prend en charge, mais cette combinaison n'a pas encore été essayée
sur ce projet.

Avec PlatformIO, depuis `firmware/` :

```sh
pio run -t upload     # compile et envoie sur l'ESP32
pio device monitor    # moniteur série
pio test -e native    # tests de la cinématique, sur l'ordinateur
```

Avec Arduino IDE : installe la carte ESP32 et la bibliothèque ESP32Servo, puis
ouvre `firmware/drawing_arm/drawing_arm.ino`.

Toutes les valeurs à régler (broches, longueurs, étalonnage, seuils batterie) sont
dans [firmware/drawing_arm/config.h](firmware/drawing_arm/config.h).

## Simulation sans matériel

[Voir le bras dessiner en 3D sous MATLAB](tools/README.md#simulation-3d-sous-matlab), ou [simuler le carré de 40 mm](tools/README.md#simuler-le-jeu-des-engrenages) et comparer les erreurs de tracé avec et sans correction du jeu.

## Documentation

- [Dossier technique](docs/technical-dossier.md) : cahier des charges, plans,
  électronique, logiciel, essais, nomenclature, risques.
- [Leçons](docs/lessons/) : les neuf notions du projet, pour l'enseignant.
- [Journal d'essais](docs/test-logs/)
- [Outils](tools/) : simulation 3D sous MATLAB, simulation du jeu des engrenages,
  conversion d'une image en traits, envoi d'un dessin au bras, comparateur de
  trajectoires, dépouillement des essais E5 et E6.

## Vidéos

Les liens arriveront avec la publication des épisodes.

## Crédits et sources

Le bras à deux servos qui dessine n'est pas une idée nouvelle. Ce projet s'appuie
notamment sur le Plotclock, BrachioGraph et plotclock pour ESP32 ; toutes les
sources sont listées dans les [références du dossier technique](docs/technical-dossier.md#références).
