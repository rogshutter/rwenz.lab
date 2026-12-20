# Simuler un tracé sans ESP32

Que se passe-t-il quand le stylo revient au même point par l’autre côté ?
Le simulateur réutilise la cinématique C++ et les constantes du bras. Il ne
transmet aucune commande à une carte. Les valeurs ci-dessous décrivent des
expériences numériques, avant les essais sur papier.

![Carrés simulés avec et sans correction pour deux hypothèses de jeu](../docs/images/square.png)

## Reproduire le calcul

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

## Décrire un dessin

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

## Hypothèse mise à l’épreuve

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
et les erreurs aléatoires. Il ne teste pas la répétabilité réelle.

La zone morte électronique indiquée pour le SG90 vaut 1 µs chez
[TowerPro](https://towerpro.com.tw/product/sg90-analog/) et 10 µs dans la
[fiche HA9740](https://www.wiltronics.com.au/wp-content/uploads/datasheets/HA9740%20Data%20Sheet.pdf).
Ces fiches ne donnent pas le jeu de notre assemblage. Les largeurs testées
sont des hypothèses choisies de part et d’autre de 10 µs, valeur pour laquelle
une correction de 5 µs par sens compense exactement le demi-jeu du modèle.
Ce cas idéal est exclu de la comparaison.

## Résultats du carré de 40 mm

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

## Essai physique à mener

1. Pour chaque axe séparément, viser plusieurs repères dans les deux sens.
   Relever les impulsions donnant le même angle et répéter chaque approche
   dix fois. Distinguer le décalage moyen entre les sens de la dispersion
   à sens constant. Garder une série de mesures pour vérifier la correction.
2. Si le décalage est stable, essayer comme correction la moitié de l’écart
   entre impulsions des deux sens, avec le signe observé. Limiter les commandes
   à la plage étalonnée de chaque axe. Le firmware actuel ne corrige rien.
3. Comparer des carrés avec et sans correction, en alternant l’ordre, sur
   le même papier, avec le même stylo et la même vitesse. Mesurer les côtés
   et diagonales (E5) puis les retours au même point (E6). Retenir la correction
   si elle réduit l’erreur au-delà de l’incertitude de mesure sans dégrader la
   répétabilité. Si le sens prédit mal l’écart, inspecter la rigidité, la fixation
   du stylo et la réponse de chaque servo avant de modifier le logiciel.

Les objectifs restent 3 mm au plus sur les côtés au centre et 2 mm au plus
de dispersion sur dix retours. Seuls des essais physiques pourront les valider.
