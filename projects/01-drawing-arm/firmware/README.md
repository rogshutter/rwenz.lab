# Pilotage et validation du bras 01

Lire le [manuel de fabrication](../docs/drawing-arm-manual.pdf), pages 9 à 14, avant toute mise sous tension. Le logiciel n’a pas été essayé sur le bras réel. Configurer chaque exemplaire avant d’autoriser les mouvements. Le dossier ne contient ni mot de passe ni binaire à flasher tel quel.

## Installation

Ouvrir ce dossier avec PlatformIO. La cible esp32dev utilise Arduino et ESP32Servo 6.0.0. Exécuter dans ce dossier les commandes suivantes. Fermer le moniteur série pendant le téléversement.

```sh
pio test -e native
pio run -e esp32dev
pio run -e esp32dev -t upload
pio device monitor -b 115200
```

Débrancher la batterie et isoler le 5 V externe de la carte pour programmer en USB. Pour le diagnostic série sur banc, utiliser une source 5 V dédiée aux servos avec masse commune ou un adaptateur série 3,3 V sans liaison d’alimentation. Ne jamais alimenter les servos depuis l’USB de la carte. Consulter le [schéma](../hardware/electronics/README.md).

## Verrous et étalonnage

- Au démarrage, aucun ordre de position. Avec `MONITOR_3S=true`, huit lectures de GPIO34 sont moyennées environ toutes les 50 ms. Attendre la stabilisation avant de commander. Sans pont alimenté, le défaut est normal. Pour un banc régulé sans batterie ni pont, compiler explicitement avec `MONITOR_3S=false`. Rétablir la surveillance avant tout branchement de LiPo.
- E2. Comparer `status` sur trois niveaux à un multimètre. Corriger `ADC_GAIN` par le rapport entre mesure et lecture. Sous 10,5 V, les nouveaux trajets sont refusés mais un trait en cours peut continuer. Trois lectures consécutives sous 9,9 V ou au-dessus de 12,9 V détachent les PWM et verrouillent le pilote jusqu’au redémarrage. Le rail reste sous tension. Utiliser une protection indépendante de la LiPo et une coupure matérielle accessible.
- E1. Essayer un seul servo sans liaison. `us 1 1500` envoie directement 1 500 µs sur S1. `deg 2 90` utilise la droite entre les deux bornes brutes de S2 sans correction de milieu ni décalage. Ces commandes directes sont possibles même avec le verrou mécanique et annulent la référence. Les limites numériques de 500 à 2 500 µs ne définissent pas la plage sûre du servo.
- Dans [config.h](drawing_arm/config.h), régler `ARM`, les angles admissibles et le triplet de chaque axe (impulsion à 0°, impulsion à 180°, décalage en degrés). Un servo inversé a des impulsions décroissantes. Pour S1 et S2, renseigner `SHOULDER_MID_US` et `ELBOW_MID_US` à 90° ou laisser zéro pour l’interpolation linéaire. Si les angles nécessaires sont inaccessibles, revoir le montage. Ne pas chercher la butée.
- E4. Vérifier le sens du levier par petits pas avec `us 3` suivi de l’impulsion. Ajuster `PEN_DOWN_US` et `PEN_UP_US` en mesurant la levée réelle. Vérifier le retour par gravité et l’absence de frottement.
- Une fois E1, E2 et la levée manuelle vérifiés, passer `MECHANICS_VERIFIED` à true, recompiler puis transférer. Essayer d’abord sans stylo. Prépositionner les palonniers au montage. Le premier `home` commande directement S3, S1 puis S2 à 400 ms d’intervalle. Cette prise de position est en boucle ouverte et peut être brusque. Les retours suivants utilisent la rampe.

## Commandes série avec fin de ligne

| Commande | Action |
|---|---|
| `help`, `status` | Liste ou état du pilote |
| `home` | Position (0, 90) en mm |
| `xy -20 70` | Déplacement pointe levée |
| `path -20 70 20 70 20 110` | Lever, rejoindre, poser, tracer puis relever. De 2 à 160 couples, point décimal, ligne limitée à 3 200 caractères |
| `square` | Carré de 40 mm centré sur la référence |
| `stop` | Interruption logicielle et levée si référencé |
| `off` | Détacher les PWM et annuler la référence |

Attendre la fin du mouvement entre deux ordres. Les chemins sont vérifiés en totalité avant la levée. Le calcul des points du trait est répété à l’exécution. Une commande occupée ne crée pas de file d’attente. Les limites de vitesse et d’accélération s’appliquent aux consignes XY. Le temps du traitement et l’arrêt aux sommets peuvent ralentir les courbes.

## Téléphone

Copier [drawing_arm/secrets.example.h](drawing_arm/secrets.example.h) sous le nom `drawing_arm/secrets.h`, puis y remplacer la chaîne vide par son propre secret ASCII de 12 à 63 caractères. Tant que le mot de passe est trop court, le point d’accès ne démarre pas. Ne pas publier `secrets.h`, que Git ignore. Avec le verrou mécanique levé, recompiler puis rejoindre Rwenz-01 et ouvrir en HTTP l’adresse IP imprimée sur le port série. Un seul client à la fois. Ne pas exposer ce service sur internet. Une déconnexion ne garantit pas l’arrêt d’un mouvement accepté. Le bouton Arrêt reste logiciel.

## Comparer et mesurer

Depuis la racine du projet 01, avec le fichier config.h nominal et un compilateur C++17, exécuter sous Linux ou WSL les commandes ci-dessous. Les données de référence sont dans [path-comparison.csv](../docs/test-logs/path-comparison.csv).

```sh
g++ -std=c++17 -O2 tools/compare-paths.cpp firmware/drawing_arm/kinematics.cpp -o /tmp/compare-paths
/tmp/compare-paths > comparison.csv
python3 tools/measure.py docs/test-logs/measurements.csv
```

La dernière commande attend une copie renseignée du [relevé vierge](../docs/test-logs/measurements.csv). Les fichiers CSV des mesures utilisent le point-virgule comme séparateur. Dans le comparateur, xy_mode vaut 0 pour les impulsions interpolées et 1 pour le calcul XY. L’écart normal est mesuré à la droite support, sans dynamique physique des SG90.

**E5** — Relever les quatre sommets successifs A à D du carré central en millimètres. Répéter séparément au coin avec `path -50 57 -10 57 -10 97 -50 97 -50 57`. Noter les diagonales et l’écart de chaque côté. Le seuil sur les côtés au centre est de 3 mm.

**E6** — Envoyer alternativement `xy -20 90`, `xy 20 90`, `xy 0 70` ou `xy 0 110` avant de revenir avec `path 0 90 0 90` pour marquer un point. Attendre la disponibilité après chaque ordre. Relever dix centres d’impacts R1 à R10 sur des feuilles recalées. Le script mesure la plus grande des 45 distances. Seuil de 2 mm. Ne pas évaluer les mesures à partir des consignes.

## Fondements et limites

[BrachioGraph](https://www.brachiograph.art/explanation/hardware-limitations/) motive la calibration individuelle et l’étude du sens d’approche. La [simulation du projet](https://github.com/rogshutter/rwenz.lab/pull/5) motive un essai comparatif avant compensation. Les deux TRIM_US valent zéro par défaut. Le biais appliqué suit le sens de variation de la durée PWM, avec un seuil de 0,5 µs et une variation de correction limitée à 2 µs par pas. Conserver le réglage seulement si E5 et E6 s’améliorent sur une série de contrôle indépendante.

La distinction entre chemin et loi temporelle est également documentée par [MoveIt](https://moveit.picknik.ai/main/doc/examples/time_parameterization/time_parameterization_tutorial.html). Le calcul utilise ici un profil trapézoïdal ou triangulaire local. Le pilote ne connaît pas la position réelle de la pointe. Les valeurs obtenues en simulation ne constituent pas un certificat de précision.
