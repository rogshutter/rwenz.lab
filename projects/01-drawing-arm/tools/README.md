# Outils

- [Simulation 3D sous MATLAB](#simulation-3d-sous-matlab), [conversion d’une image en traits](#dessiner-une-image) et [envoi d’un dessin au vrai bras](#envoyer-un-dessin-au-vrai-bras).
- [Simulation du jeu des engrenages](#simuler-le-jeu-des-engrenages) en C++, avec et sans correction.
- [Comparer deux commandes de trajectoire](compare-paths.cpp) et [mesurer les essais E5 et E6](measure.py). Voir le [protocole](../firmware/README.md#comparer-et-mesurer).

Licence GPL-3.0-or-later.

## Simulation 3D sous MATLAB

[simulate_arm.m](simulate_arm.m) anime le bras en 3D avec les pièces de [hardware/stl](../hardware/stl/) et trace le dessin sur la feuille. Il reprend les calculs du pilote : cinématique inverse, arrondi des impulsions à la microseconde, profil de vitesse et pauses du stylo, avec les constantes lues dans [config.h](../firmware/drawing_arm/config.h).

Ouvrir MATLAB dans ce dossier `tools/`. Avec MATLAB Online, copier d’abord tout le dossier du projet 01 dans MATLAB Drive. Puis :

```matlab
simulate_arm('selftest')                          % compare les calculs au code C++ du pilote
simulate_arm                                      % carré de 40 mm
simulate_arm('stickman')                          % bonhomme en quatre traits
simulate_arm('path -20 70 20 70 20 110')          % mêmes commandes que le moniteur série
simulate_arm('square', 'Speed', 3)                % animation trois fois plus rapide
simulate_arm('stickman', 'Video', 'bonhomme.mp4') % vidéo MPEG-4
sim = simulate_arm('square', 'Animate', false);   % données seules, un échantillon toutes les 30 ms
```

Un fichier texte peut contenir des commandes (`path`, `xy`, `square`, `home`, une par ligne) ou un point `x y` par ligne, avec une ligne vide entre deux traits, comme [square.txt](square.txt) pour le [simulateur du jeu](#simuler-le-jeu-des-engrenages). Un trait que le pilote refuserait (point hors de la zone, hors de portée ou hors des limites des servos) est refusé de la même façon, avec le point en cause.

`help simulate_arm` liste les options. `'Simplify', 0.3` allège l’affichage si l’animation saccade. `'Lengths'` et `'Zone'` permettent d’essayer une autre géométrie, par exemple pour une feuille A4 : le bras est alors simplifié, car les pièces STL n’existent qu’en 80 et 60 mm.

La simulation est cinématique : elle montre le mouvement commandé par le pilote, pas le jeu des engrenages, la zone morte des servos, la flexion des bras ni les vibrations. Le [simulateur du jeu](#simuler-le-jeu-des-engrenages) modélise le premier, de façon simplifiée. Seuls les essais E5 à E7 sur papier mesurent ces défauts.

Le placement des pièces a été relevé dans [assembly.FCStd](../hardware/cad/assembly.FCStd) et contrôlé sommet par sommet à la pose de référence. Le script n’utilise aucune boîte à outils. Essayé sous MATLAB R2026b : `simulate_arm('selftest')` retrouve les 848 points du code C++ à 0,00003 mm près, et l’animation, la vidéo et les profils fonctionnent. Sous GNU Octave, gratuit, il devrait tourner sans la vidéo, ce qui n’a pas été essayé.

## Dessiner une image

[image_to_strokes.m](image_to_strokes.m) transforme une image en traits pour le bras. Les contours de l’image, ses lignes d’égale luminosité comme les courbes de niveau d’une carte, sont ajustés à la zone de dessin. Ils sont simplifiés à 0,1 mm près, ordonnés pour réduire les déplacements stylo levé, puis découpés en traits de 160 points au plus.

```matlab
simulate_arm('logo.png')                                    % contours d’une image, dessinés en 3D
strokes = image_to_strokes('photo.jpg', 'Levels', [0.3 0.5 0.7], 'Preview', true);
simulate_arm(strokes, 'Speed', 8)
image_to_strokes('logo.png', 'Output', 'logo.txt')          % une commande path par trait
```

Un seuil (`'Levels'`, 0,75 par défaut) suffit pour un logo à aplats de couleur : plusieurs seuils doublent ses bords. Pour une photo, deux ou trois seuils donnent un dessin en courbes de niveau. Chaque sommet gardé coûte un arrêt du bras : `'ToleranceMm'` règle le compromis entre finesse et durée. MATLAB ne lit pas le WebP : convertir d’abord l’image en PNG.

Le fichier de commandes se relit avec `simulate_arm('logo.txt')` et s’envoie au vrai bras avec `send_drawing`.

## Envoyer un dessin au vrai bras

[send_drawing.m](send_drawing.m) envoie un dessin au bras, trait par trait. Le pilote n’a pas de file d’attente et la page du téléphone n’envoie qu’un trait : le script envoie chaque trait en commande `path`, attend que le bras réponde « Prêt », puis passe au suivant. Le dessin s’écrit comme pour `simulate_arm` (démonstration, commandes, fichier, image ou traits). Il est vérifié en entier, avec les contrôles du pilote, avant le premier mouvement.

```matlab
send_drawing('logo.txt', 'DryRun', true)                        % vérifie et liste les commandes, sans bras
send_drawing('logo.txt', 'Host', '192.168.4.1')                 % par le Wi-Fi du bras
send_drawing('stickman', 'Port', 'COM5')                        % par le câble USB
send_drawing('logo.txt', 'Host', '192.168.4.1', 'StartAt', 9)   % reprise au trait 9
```

Par Wi-Fi, connecter d’abord l’ordinateur au réseau `Rwenz-01` du bras, avec le mot de passe de `secrets.h`. C’est la liaison conseillée sur batterie : aucun fil ne relie l’ordinateur au bras. Par USB, suivre les règles du [README du firmware](../firmware/README.md) : servos sur leur propre source 5 V avec masse commune, jamais alimentés par l’USB de la carte. L’ouverture du port redémarre souvent la carte, qui repart alors non initialisée.

Avant le premier mouvement, le script lit l’état du bras. Il refuse un bras verrouillé, déjà en mouvement ou dont la batterie est basse, lance l’initialisation (`home`) si besoin et demande confirmation. Garder la coupure de la batterie à portée de main. Ctrl+C interrompt l’envoi : le script demande alors au bras de s’arrêter, ce qui relève le stylo. Après un refus ou une coupure de liaison, le message indique le trait où reprendre avec `'StartAt'`. Une requête d’état perdue est renvoyée, mais pas un trait, que le bras a peut-être déjà reçu.

Le pilote doit être étalonné, avec `MECHANICS_VERIFIED` activé, sinon il refuse tout mouvement. MATLAB ajoute d’ordinaire l’en-tête `Expect: 100-continue` à ses requêtes : le pilote n’y répond pas, et chaque requête attendrait une seconde. Le script retire cet en-tête et ignore le proxy de l’ordinateur, qui ne peut pas joindre le réseau du bras.

Essayé sans bras, avec une imitation du pilote dans MATLAB et un faux serveur Wi-Fi : dessin complet, reprise après un refus, requête ou trait perdu, bras injoignable. Ni la liaison USB ni le vrai bras n’ont encore été essayés.

## Simuler le jeu des engrenages

Que se passe-t-il quand le stylo revient au même point par l’autre côté ?
Le simulateur réutilise la cinématique C++ et les constantes du bras. Il ne
transmet aucune commande à une carte. Les valeurs ci-dessous décrivent des
expériences numériques, avant les essais sur papier.

![Carrés simulés avec et sans correction pour deux hypothèses de jeu](../docs/images/square.png)

### Reproduire le calcul

Depuis ce dossier, avec un compilateur C++17 et Python 3 pour les tests, sous Linux.

```sh
mkdir -p build
g++ -std=c++17 -O2 -Wall -Wextra -pedantic simulate.cpp ../firmware/drawing_arm/kinematics.cpp -o build/simulate
build/simulate 12 0 < square.txt > build/raw.csv
build/simulate 12 5 < square.txt > build/corrected.csv
python3 test-simulation.py -v
# Facultatif, avec Matplotlib installé
python3 plot-simulation.py
```

Le premier argument fixe la largeur totale du jeu simulé en microsecondes
équivalentes de commande. Le second fixe la valeur absolue de la correction
directionnelle en microsecondes. Utiliser `0 0` pour isoler l’arrondi des
impulsions. Le graphique est produit dans `build/square.png`.

### Décrire un dessin

Écrire un point par ligne, x puis y en millimètres, séparés par un espace.
Une ligne vide sépare deux traits. Par exemple, ces deux diagonales forment
une croix sans trait de liaison.

```text
-10 80
10 100

-10 100
10 80
```

Le repère est celui du bras, x de −50 à 50 et y de 57 à 122. L’origine est
l’épaule. Le planificateur part de (0, 90) et subdivise chaque déplacement
en pas de 0,5 mm au plus. Les points restent indépendants du type de moteur.
Un futur traceur XY pourra réutiliser les mêmes traits et les mêmes pas.

Le CSV donne le numéro du trait, l’événement, la cible, la position simulée
et leur distance euclidienne. On distingue le déplacement stylo levé
(`travel`), la pose (`start`) et le dessin (`draw`). L’état mécanique persiste
entre les traits. Les écarts excluent les déplacements stylo levé. La moyenne
quadratique (RMS) pondère chaque point sur papier également. L’écart maximal
au point commandé diffère de l’erreur de longueur d’un côté mesurée en E5.

### Hypothèse mise à l’épreuve

Une partie de l’écart pourrait dépendre du sens d’approche et être compensable.
[BrachioGraph](https://www.brachiograph.art/explanation/hardware-limitations/)
documente ce phénomène sur un bras comparable et décrit la correction selon
le sens du mouvement. Son [montage](https://www.brachiograph.art/tutorial/construct/)
diffère du nôtre, notamment par les longueurs des segments.

Pour chaque axe, la cinématique inverse fournit l’angle. L’étalonnage linéaire
provisoire de `config.h` donne la cible en µs. On ajoute la correction si cette
cible croît et on la soustrait si elle décroît. À cible constante, le dernier
sens est conservé. On arrondit à la microseconde. Au repos initial, la sortie
vaut la consigne arrondie, sans correction.

Pour une commande c et une largeur de jeu J, la sortie précédente reste
inchangée si elle est comprise entre c − J/2 et c + J/2. Sinon, elle rejoint
la borne la plus proche. La cinématique directe reconstruit la position.
Ce modèle simplifié suppose le même jeu sur les deux axes. Il ignore les
délais, la flexion, le frottement, les variations de charge, la non-linéarité
et les erreurs aléatoires. Il ne teste pas la répétabilité réelle. Il diffère
aussi du pilote sur deux points : le pilote tient compte de l’impulsion
mesurée à 90° (`SHOULDER_MID_US`, `ELBOW_MID_US`) quand elle est renseignée,
et il change sa correction de 2 µs au plus à chaque période au lieu de
l’inverser d’un coup.

La zone morte électronique indiquée pour le SG90 vaut 1 µs chez
[TowerPro](https://towerpro.com.tw/product/sg90-analog/) et 10 µs dans la
[fiche HA9740](https://www.wiltronics.com.au/wp-content/uploads/datasheets/HA9740%20Data%20Sheet.pdf).
Ces fiches ne donnent pas le jeu de notre assemblage. Les largeurs testées
sont des hypothèses choisies de part et d’autre de 10 µs, valeur pour laquelle
une correction de 5 µs par sens compense exactement le demi-jeu du modèle.
Ce cas idéal est exclu de la comparaison.

### Résultats du carré de 40 mm

Le carré de `square.txt` est centré en (0, 90). Il comporte 320 pas et une
pose. Chaque ligne compare les mêmes cibles à partir du même état initial.

| Jeu supposé (µs) | RMS sans correction (mm) | RMS avec ±5 µs (mm) | Maximum sans correction (mm) | Maximum avec ±5 µs (mm) |
| --- | --- | --- | --- | --- |
| 4 | 0,329 | 0,498 | 0,634 | 0,942 |
| 8 | 0,655 | 0,177 | 1,170 | 0,400 |
| 12 | 0,979 | 0,169 | 1,704 | 0,363 |
| 16 | 1,300 | 0,492 | 2,222 | 0,906 |

Le test compare aussi le carré dans les quatre coins, dans les deux sens
pour chaque position. Sur ces 40 comparaisons, les deux indicateurs
diminuent dans les 30 cas de jeu de 8, 12 et 16 µs. Ils augmentent dans les
10 cas à 4 µs. Cette répartition dépend du plan d’expérience. Elle ne donne
aucune probabilité de réussite sur un vrai bras.

### Essai physique à mener

1. Pour chaque axe séparément, viser plusieurs repères dans les deux sens.
   Relever les impulsions donnant le même angle et répéter chaque approche
   dix fois. Distinguer le décalage moyen entre les sens de la dispersion
   à sens constant. Garder une série de mesures pour vérifier la correction.
2. Si le décalage est stable, essayer comme correction la moitié de l’écart
   entre impulsions des deux sens, avec le signe observé. Le pilote l’applique
   avec `SHOULDER_TRIM_US` et `ELBOW_TRIM_US` dans
   [config.h](../firmware/drawing_arm/config.h), à zéro par défaut : de 0 à
   30 µs, ajoutée quand l’impulsion croît et retranchée quand elle décroît.
   Il refuse toute commande hors de la plage étalonnée de chaque axe.
3. Comparer des carrés avec et sans correction, en alternant l’ordre, sur
   le même papier, avec le même stylo et la même vitesse. Mesurer les côtés
   et diagonales (E5) puis les retours au même point (E6). Retenir la correction
   si elle réduit l’erreur au-delà de l’incertitude de mesure sans dégrader la
   répétabilité. Si le sens prédit mal l’écart, inspecter la rigidité, la fixation
   du stylo et la réponse de chaque servo avant de modifier le logiciel.

Les objectifs restent 3 mm au plus sur les côtés au centre et 2 mm au plus
de dispersion sur dix retours. Seuls des essais physiques pourront les valider.
