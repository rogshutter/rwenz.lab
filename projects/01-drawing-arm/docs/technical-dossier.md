# Bras qui dessine · Dossier technique

Version 1 du dossier, rédigée le 20 décembre 2026. Les valeurs de précision sont des objectifs ou des estimations tant que les essais ne les ont pas confirmées.

## Synthèse

Le bras qui dessine est un bras plan à deux articulations, piloté par une ESP32 et trois servos SG90. Il reproduit sur une zone de 100 × 65 mm ce qu’on dessine du doigt sur un téléphone, sans connexion internet.

| Élément | Valeur retenue |
| --- | --- |
| Architecture | Bras série : épaule et coude, plus un servo qui lève le stylo |
| Longueurs | Segment 1 : 80 mm (épaule à coude). Segment 2 : 60 mm (coude à pointe du stylo) |
| Zone de dessin | 100 × 65 mm, de 57 à 122 mm devant l’axe de l’épaule |
| Actionneurs | 3 servos SG90 : 2 disponibles, 1 à acheter |
| Commande | ESP32 en point d’accès Wi-Fi, page web de dessin sur le téléphone |
| Alimentation | Batterie 3S existante, abaissée à 5 V |
| Précision attendue | Quelques millimètres au pire, limitée par la zone morte des servos |
| Achats | Un servo SG90, un abaisseur 5 V, un condensateur, un interrupteur, un fusible, une protection LiPo par cellule, fils et plaque d’essai |

Décision structurante : on commence par le bras série, plus simple à expliquer et plus proche des bras industriels. Le mécanisme à cinq barres, plus précis, devient la version 2 et un épisode de comparaison.

## Cahier des charges

La version 1 doit dessiner une forme envoyée depuis le téléphone, lisiblement, sur une zone d’au moins 100 × 65 mm. Les valeurs de précision sont des objectifs à confirmer par les essais de la section Étalonnage.

| N° | Fonction | Critère | Valeur cible | Essai |
| --- | --- | --- | --- | --- |
| F1 | Dessiner une forme reçue du téléphone | Zone utile | Au moins 100 × 65 mm | E3 |
| F2 | Lever et poser le stylo | Levée, absence de trace parasite | Au moins 2 mm, aucune trace entre deux traits | E4 |
| F3 | Tracer juste | Écart sur les côtés d’un carré de 40 mm | 3 mm au plus (objectif version 1) | E5 |
| F4 | Revenir au même endroit | Dispersion sur 10 passages au même point | 2 mm au plus | E6 |
| F5 | Tracer sans vibrer | Trait de 50 mm | Environ 3 s, sans oscillation visible | E7 |
| F6 | Protéger la batterie | Seuils de tension | Alerte à 10,5 V, arrêt à 9,9 V | E2 |
| F7 | Fonctionner sans internet | Connexion du téléphone | Point d’accès Wi-Fi propre au robot | E8 |
| F8 | Être refait par un débutant | Pièces et achats | Pièces imprimables, 6 articles à acheter au plus | Revue |
| F9 | Rester sûr pour un jeune spectateur | Tensions accessibles | 5 V côté servos, batterie derrière interrupteur et fusible | Revue |

## Choix d’architecture

Le bras série l’emporte pour la version 1 : il est plus simple à calculer, à expliquer et à fabriquer, au prix d’une précision un peu moindre. Deux familles existent pour un traceur à servos.

- **Bras série** : un servo à l’épaule fait tourner le segment 1, qui porte le servo du coude, qui fait tourner le segment 2.
- **Cinq barres** : les deux servos restent à la base et entraînent deux paires de biellettes qui se rejoignent au stylo. C’est le principe du Plotclock, où deux servos déplacent le stylo par une tringlerie et un troisième le lève en fin de trait [1].

| Critère | Bras série (version 1) | Cinq barres (version 2) |
| --- | --- | --- |
| Masse en mouvement | Le servo du coude (9 g) bouge avec le bras | Servos fixes, biellettes légères : un projet l’a choisi pour alléger le porte-stylo et lisser le mouvement [2] |
| Rigidité au stylo | Un seul segment tient le stylo | Deux biellettes tiennent le stylo |
| Calcul des angles | Une formule, un triangle | Deux triangles, plus de cas à gérer |
| Zone de dessin réelle | Calculable et vérifiée ici | Un projet ESP32 à cinq barres rapporte une zone réelle bien plus petite que la zone théorique [3] |
| Lien avec les robots réels | Bras industriels de type SCARA | Mécanismes parallèles |
| Valeur pédagogique | Meilleure pour introduire la cinématique d’un bras | Bonne pour un épisode de comparaison |

**Levée du stylo.** En version 1, le troisième servo est fixé au bout du segment 2 et soulève le collier qui maintient le stylo. C’est le montage le plus simple, mais il ajoute 9 g au bout du bras : on compense par des mouvements lents. En version 2, on déplacera la levée vers la base, comme sur le Plotclock [1].


## Le cours

Les neuf notions du cours sont dans [lessons/](lessons/), une leçon par fichier.

## Plans mécaniques

Le bras réunit un socle circulaire, deux segments galbés, un collier mobile à vis et trois servos SG90. L’origine des cotes est l’axe de l’épaule ; le segment 1 mesure 80 mm d’axe à axe, le segment 2 mesure 60 mm de l’axe du coude à la pointe du stylo.

![Vue du bras assemblé](images/assembly.png)

[Paramètres et montage](../hardware/cad/) · [STL et STEP](../hardware/stl/) · [Gabarit à l’échelle](../hardware/calibration-sheet.pdf)

Le stylo au centre de la zone correspond à θ₁ = 49,2° et θ₂ = 101,4°, l’exemple calculé dans le cours.

### Cotes principales

| Cote | Valeur | Remarque |
| --- | --- | --- |
| Entraxe épaule-coude (L₁) | 80 mm | Mesuré entre les axes des deux servos |
| Coude-pointe du stylo (L₂) | 60 mm | Mesuré à la pointe, pas au guide |
| Zone de dessin | x de −50 à 50 mm, y de 57 à 122 mm | Vérifiée par calcul (cours, notion 5) |
| Logement d’un servo | 22,2 × 11,8 mm, plus 0,3 mm de jeu par côté | Dimensions de fiche [7] ; mesure tes servos au pied à coulisse, elles varient selon la source [6] |
| Levée du stylo | 3 mm environ | Assez pour ne laisser aucune trace |
| Montage des palonniers | Servo à 90° quand θ₁ ≈ 50° et θ₂ ≈ 87° | Garde environ 40° de marge de chaque côté |

### Pièces à imprimer

1. **Socle circulaire** de 80 mm avec graduations tous les 15°, passage arrière et quatre points de fixation.
2. **Bras** à sections elliptiques, avec le logement de S2 dans le coude surélevé.
3. **Avant-bras** avec support de S3 et guidage intégré à méplat antirotation.
4. **Collier coulissant** à vis moletée M3 × 20 et écrou hexagonal. Choisir la douille fendue de 8, 10 ou 12 mm ou serrer directement un corps de 14 mm. Les diamètres sont nominaux. La vis rapproche les deux oreilles et la douille centre le stylo. S3 soulève l’ensemble, qui redescend par gravité.
5. **Habillages amovibles** comprenant deux caches bombés, deux couronnes et la coque de S3.

![Détail du collier et du levier](images/clamp.png)

[Notice, cotes et vue éclatée](../hardware/cad/README.md) · [Gabarit A4 à l’échelle](../hardware/calibration-sheet.pdf)

Les [réglages OrcaSlicer](../hardware/printing.md) prévoient de l’ePLA-LW pour les segments, du PC pour le collier et les douilles, et du PLA dense pour le socle. Vérifier les [points de contrôle mécanique](../hardware/mechanical-review.md) avant montage.

### Vérification du couple

La fiche [7] donne un couple de blocage de 1,8 kgf·cm, soit environ 0,18 N·m. Le coin le plus éloigné est à √(50² + 122²) ≈ 131,8 mm. Pour un frottement supposé de 0,3 N perpendiculaire au rayon, le couple correspondant à l’épaule vaut 0,040 N·m, environ 22 % du couple de blocage. Ce calcul isole le frottement du feutre. La gravité, elle, charge les axes verticaux en flexion. Il reste à mesurer ce frottement en E7 et à vérifier le comportement en mouvement, notamment les effets des accélérations, des frottements aux articulations, des câbles et de la flexion sous le poids du coude. Le couple de blocage ne suffit pas à valider la marge en fonctionnement.

## Électronique

La batterie 3S passe par un fusible puis un interrupteur, puis par un abaisseur réglé à 5,0 V qui alimente l’ESP32 et les trois servos. L’ESP32 commande les servos par trois sorties PWM et surveille la batterie par un pont diviseur.

[Schéma de câblage (PDF)](../hardware/electronics/drawing-arm.pdf) · [Projet KiCad et mise en service](../hardware/electronics/)

L’abaisseur est la pièce critique : règle sa sortie à 5,0 V au multimètre avant d’y brancher quoi que ce soit.

### Connexions

| De | À | Remarque |
| --- | --- | --- |
| Batterie + | Fusible 3 A près du connecteur, puis interrupteur | Prise d’équilibrage réservée au chargeur et à la protection par cellule |
| Sortie de l’interrupteur | Entrée + de l’abaisseur |  |
| Batterie − | Entrée − de l’abaisseur | Devient la masse commune |
| Sortie 5 V de l’abaisseur | Fil rouge des 3 servos, broche VIN de l’ESP32 | Condensateur de 1000 µF entre 5 V et masse, près des servos |
| Masse | Fil marron des 3 servos, GND de l’ESP32 | Toutes les masses reliées |
| GPIO 18 | Fil orange du servo d’épaule (S1) |  |
| GPIO 19 | Fil orange du servo du coude (S2) |  |
| GPIO 21 | Fil orange du servo du stylo (S3) |  |
| Batterie + après l’interrupteur | R₁ = 100 kΩ, puis R₂ = 22 kΩ vers la masse | Le point milieu va sur GPIO 34 |

### Surveillance de la batterie

GPIO 34 appartient au premier convertisseur analogique de l’ESP32 (broches 32 à 39) [8]. À 12,6 V, le point milieu reçoit 2,27 V ; à 9,9 V, il reçoit 1,79 V. Les deux restent dans la plage de 150 à 2 450 mV recommandée avec l’atténuation de 12 dB [8]. Le pont consomme environ 0,1 mA : placé après l’interrupteur, il ne vide pas la batterie au repos.

### Règles de câblage

1. Batterie débranchée pendant tout câblage.
2. Pendant la programmation par USB, débranche la batterie et isole le 5 V externe de la carte.
3. Alerte sous 10,5 V. Trois mesures consécutives hors de la plage de 9,9 à 12,9 V verrouillent les signaux des servos. Le 5 V reste alimenté. Prévoir une protection indépendante et contrôler les cellules.
4. Charge de la LiPo uniquement au chargeur à équilibrage, sous surveillance.

## Logiciel

Le [pilote ESP32](../firmware/README.md) est écrit en C++ avec Arduino. Les fonctions suivantes sont intégrées, avec validation physique en attente.

### Modules

| Module | Rôle | Entrée | Sortie |
| --- | --- | --- | --- |
| `config` | Longueurs, broches, étalonnage, seuils | Valeurs mesurées aux essais | Constantes |
| `motion.h` / Axis | Convertit un angle en impulsion, contrôle les bornes configurées | Angle en degrés | Impulsion en µs |
| `kinematics` | Calcule les angles, refuse les points hors zone | Point (x ; y) en mm | θ₁, θ₂ ou refus |
| `motion` | Échantillonne les traits et règle la vitesse | Liste de points | Suite d’angles |
| `controller.h` et `page.h` | Point d’accès Wi-Fi, page web, réception des traits | Messages du téléphone | Un seul trait validé |
| `motion.h` / Battery | Lit GPIO 34, alerte, arrête les servos | Tension du pont diviseur | Alerte ou arrêt |

Pour piloter les servos, la bibliothèque ESP32Servo convient : un projet de Plotclock sur ESP32 l’utilise déjà [10]. Le serveur HTTP local reçoit un trait à la fois. Voir le [pilote](../firmware/README.md) et le [manuel illustré](drawing-arm-manual.pdf).

### Déroulement

1. Les axes restent libres à la mise sous tension. La configuration de livraison verrouille les tracés et attend le pont de surveillance 3S.
2. Après étalonnage et activation dans config.h, envoyer `home` pour initialiser successivement la levée, l’épaule et le coude. Le premier mouvement est direct et nécessite un prépositionnement.
3. Le pilote vérifie l’intégralité du trajet avant d’accepter le trait. Un seul trait à la fois.
4. S3 lève le stylo. Le bras rejoint le premier point, pose le stylo, suit la ligne puis relève la pointe. Attente de 150 ms après chaque transition de S3.
5. Pas de 0,5 mm au plus toutes les 30 ms au minimum. La vitesse de consigne est limitée à 16 mm/s et l’accélération à 64 mm/s² sur chaque segment. Les positions intermédiaires sont reconverties en angles.
6. Le pilote moyenne huit lectures de tension environ toutes les 50 ms. La surveillance du pack ne détecte pas le déséquilibre des cellules.
7. Consulter les [résultats simulés](test-logs/path-comparison.csv) et le [protocole de mesure](../firmware/README.md#comparer-et-mesurer) avant de conclure sur la précision.

### Cœur du calcul

```cpp
// Cinématique inverse : renvoie false si le point est hors d'atteinte
bool ik(float x, float y, float &t1, float &t2) {
  const float L1 = 80.0f, L2 = 60.0f;
  float D = (x * x + y * y - L1 * L1 - L2 * L2) / (2 * L1 * L2);
  if (D < -1.0f || D > 1.0f) return false;
  t2 = atan2f(sqrtf(1 - D * D), D);
  t1 = atan2f(y, x) - atan2f(L2 * sinf(t2), L1 + L2 * cosf(t2));
  t1 = degrees(t1);
  t2 = degrees(t2);
  return t1 >= 0 && t1 <= 180 && t2 >= 20 && t2 <= 150;
}
```

L’angle envoyé au servo vaut l’angle calculé plus un décalage de montage : environ +40° pour l’épaule et +3° pour le coude avec le montage prévu. Les valeurs exactes sortent de l’essai E1.

### Page du téléphone

- Une zone de dessin aux proportions de 100 × 65, où le doigt trace.
- Un appui sur Tracer transmet de 2 à 160 points XY en millimètres après simplification.
- Commandes disponibles sur la page : Initialiser, Effacer, Tracer, Carré 40 mm et Arrêt.
- Un indicateur de batterie en haut de la page.
- Aucune connexion internet : la page est stockée dans l’ESP32.

## Étalonnage et protocole d’essai

Chaque essai a un but, une méthode et un critère de réussite. Note les résultats dans [test-logs/](test-logs/), avec le gabarit de `shared/templates/test-log.md` et les mesures brutes en CSV.

### E1 · Étalonnage des servos

But : trouver, pour chaque servo, les impulsions t₀ et t₁₈₀ et le décalage de montage.

1. Bras démonté, palonnier seul sur le servo, socle posé sur le gabarit imprimé.
2. Envoyer 1 500 µs, noter l’angle réel lu sur les repères de 15°.
3. Approcher les positions par petits incréments en partant du milieu. Arrêter avant toute butée. Si la course est insuffisante, revoir le montage.
4. Noter t₀ et t₁₈₀ dans `config.h`. Refaire pour les trois servos, car deux SG90 du même sac peuvent différer [6].
5. Monter le bras, placer le stylo au centre de la zone (0 ; 90) et lire l’écart entre l’angle commandé et l’angle attendu (θ₁ = 49,2°, θ₂ = 101,4°) : c’est le décalage de montage.

Réussite : les 13 repères de 15° sont atteints à ±2° près.

### E2 · Surveillance de la batterie

1. Mesurer la tension de la batterie au multimètre et la comparer à la valeur renvoyée par `status`.
2. Répéter à trois niveaux de charge.
3. Vérifier alerte et verrouillage sur une alimentation de laboratoire réglable, avec les moteurs débranchés. Utiliser la commande `status`.

Réussite : écart d’au plus 0,2 V entre `status` et le multimètre ; l’alerte et l’arrêt se déclenchent au bon seuil.

### E3 à E8

| Essai | Méthode | Réussite |
| --- | --- | --- |
| E3 · Zone | Envoyer les quatre coins et le centre de la zone, stylo posé sur le gabarit | Les 5 points atteints, aucun servo en butée |
| E4 · Stylo | Mesurer la levée à la règle ; tracer 10 traits séparés | Levée d’au moins 2 mm, aucune trace entre deux traits |
| E5 · Justesse | Tracer un carré de 40 mm au centre, puis dans un coin ; mesurer côtés et diagonales | Écart de 3 mm au plus au centre ; noter l’écart au coin |
| E6 · Répétabilité | Revenir 10 fois au même point, en arrivant de directions différentes | Dispersion de 2 mm au plus |
| E7 · Mouvement | Filmer un trait de 50 mm au ralenti ; mesurer le frottement du feutre au peson | Environ 3 s, pas d’oscillation ; frottement comparé aux 0,3 N supposés |
| E8 · Autonomie réseau | Données mobiles coupées, se connecter au robot et dessiner ; se déconnecter puis revenir | Le dessin passe, la reconnexion fonctionne |

E5 et E6 séparent deux erreurs différentes. La justesse (E5) dépend surtout des longueurs et de l’étalonnage, qu’on peut corriger. L’essai E6 mélange deux effets possibles, liés au jeu des engrenages et à la zone morte : un décalage systématique selon le sens d’approche et une dispersion entre passages dans le même sens. Une correction directionnelle pourrait réduire le premier, s’il est reproductible ; le pilote la prévoit, à zéro par défaut. Si E6 échoue, séparer les résultats par sens d’approche, puis comparer les essais avec et sans correction avant de conclure sur E5. Voir la [simulation et le protocole de comparaison](../tools/).

## Nomenclature et achats

### Ce que tu as déjà

| Article | Quantité | Usage |
| --- | --- | --- |
| ESP32 | 1 | Commande et Wi-Fi |
| Servo SG90 | 2 | Épaule et coude |
| Batterie LiPo 3S 1,5 Ah 35C | 1 | Énergie |
| Résistances | 2 | Pont diviseur 100 kΩ et 22 kΩ, à vérifier dans ton stock |
| Imprimantes 3D et PLA |  | Socle, segments, guide de stylo |

### À acheter

| Article | Quantité | Critère de choix |
| --- | --- | --- |
| Servo SG90 | 1 | Levée du stylo ; idéalement du même lot que les deux autres |
| Abaisseur de tension réglable (type LM2596) | 1 | Entrée acceptant au moins 13 V, sortie réglable à 5 V, 3 A annoncés |
| Interrupteur à bascule | 1 | Au moins 3 A en courant continu à 12,6 V ou plus |
| Porte-fusible et fusibles de 3 A | 1 + 2 | Fusible de rechange |
| Condensateur électrolytique 1 000 µF | 1 | Au moins 16 V |
| Protection LiPo 3S par cellule | 1 | Seuils par cellule, adaptée au pack et au courant, indépendante de l’ESP32 |

Six articles, ce qui respecte F8. Les prix sont à relever sur place ; je n’en donne pas, faute de source fiable pour la RDC.

### Consommables et outils

- Fils de connexion et une plaque d’essai, ou une plaque à souder.
- Un connecteur femelle assorti à la prise de ta batterie, si tu n’en as pas.
- Six vis et écrous M2, vis de palonniers, vis moletée M3 × 20 et écrou M3, feutre à pointe fine.
- Multimètre (indispensable pour régler l’abaisseur et faire E2).
- Chargeur LiPo à équilibrage : à vérifier si tu en as un. Sans lui, ne charge pas la batterie.

## Fabrication : étapes et jalons

L’ordre suit le risque : on vérifie d’abord ce qui peut tout bloquer (l’alimentation, les servos), avant d’imprimer.

| Jalon | Travail | Preuve que c’est fait | Essais |
| --- | --- | --- | --- |
| J1 · Alimentation | Régler l’abaisseur à 5,0 V à vide, câbler interrupteur, fusible, condensateur | 5,0 V lus au multimètre, rien ne chauffe |  |
| J2 · Un servo bouge | ESP32 + un SG90, commande manuelle | Le servo suit des angles tapés au clavier | E1 sur un servo |
| J3 · Batterie surveillée | Pont diviseur, lecture sur GPIO 34 | Tension affichée juste | E2 |
| J4 · Pièces | Imprimer socle, segments, guide de stylo | Pièces ajustées sans forcer sur les palonniers |  |
| J5 · Bras monté | Montage, palonniers à 90° dans les positions prévues | Bras qui bouge sur toute la zone | E1 complet, E3 |
| J6 · Premier trait | Cinématique inverse, carré codé en dur | Un carré sur papier | E4, E5, E6, E7 |
| J7 · Dessin au doigt | Point d’accès, page web, un trait à la fois | Un dessin fait sur le téléphone | E8 |
| J8 · Démo | Bouton « Rwenz Lab » | Le nom écrit trois fois de suite, lisible | Tous |

J6 est le vrai test du projet. Si la précision est mauvaise, on s’arrête là pour comprendre (E5 contre E6) avant d’utiliser la page web.

## Risques et limites

### Risques

| Risque | Conséquence | Parade |
| --- | --- | --- |
| Abaisseur réglé trop haut ou débranché du mauvais côté | ESP32 et servos détruits par 12 V | Régler à vide au multimètre, marquer entrée et sortie, J1 avant tout |
| Inversion de polarité de la batterie | Composants détruits, échauffement | Connecteur à détrompeur, fusible |
| LiPo trop déchargée, percée ou mal chargée | Gonflement, incendie | Protection indépendante par cellule, seuils logiciels, chargeur à équilibrage, charge surveillée sur surface non inflammable [9] |
| Chute de tension au démarrage des trois servos | L’ESP32 redémarre seul | Condensateur près des servos ; démarrage des servos un par un |
| Jeu et zone morte des SG90 | Précision au-delà de 3 mm dans les coins | Arriver toujours par la même direction ; réduire la zone ; version 2 |
| Différences entre servos | Bras qui tire d’un côté | E1 pour chaque servo |
| Câbles qui tirent sur le bras | Traits déformés | Fils souples, attachés le long des segments avec du jeu |
| Servo du stylo au bout du bras | Inertie et oscillation en fin de mouvement | Vitesse limitée, pause de 150 ms ; version 2 avec levée à la base |

### Limites assumées de la version 1

Au coin le plus éloigné, la leçon 6 obtient deux majorants de premier ordre, 3,2 et 6,0 mm, selon la plage d’impulsions supposée pour 180° et avec une zone morte hypothétique de 10 µs. Ces valeurs ne constituent pas une plage d’erreur mesurée. L’objectif de 3 mm (F3) n’est donc pas garanti partout : il est visé au centre, et l’essai E5 au coin dira ce qu’il en est. Le robot ne mesure pas où se trouve réellement son stylo ; il obéit sans vérifier, ce qu’on appelle une commande en boucle ouverte. C’est un bon sujet de vidéo : montrer l’erreur au lieu de la cacher.

La version 2 en cinq barres répond aux deux défauts principaux : les deux servos restent au socle, et la levée du stylo aussi, ce qui allège la partie mobile [1], [2].


## Références

Sources consultées le 20 décembre 2026.

[1\] Elektor, « Plotclock writes the time! », *Elektor Magazine*. [En ligne]. Disponible : https://www.elektormagazine.com/news/plotclock-writes-the-time-

[2\] DSN Industries, « Budget DIY pen plotter: upgrading to stepper control », *Hackster.io*. [En ligne]. Disponible : https://www.hackster.io/dsnindustries/budget-diy-pen-plotter-upgrading-to-stepper-control-auto-c9bb52

[3\] danja, « webplot », dépôt GitHub. [En ligne]. Disponible : https://github.com/danja/webplot

[4\] M5Stack, « SG90 Servo (A076) », documentation produit. [En ligne]. Disponible : https://docs.m5stack.com/en/accessory/sg90\_servo

[5\] « SG90 9 g Micro Servo », fiche technique, Université de Tokyo, RCAST. [En ligne]. Disponible : https://www.brain.rcast.u-tokyo.ac.jp/aad/wp-content/uploads/2024/12/SG90\_a.pdf

[6\] Hackaday.io, « SG90 », page 2936. [En ligne]. Disponible : https://hackaday.io/page/2936

[7\] Wiltronics, « HA9740 Micro Servo 180° 9 g SG90 », fiche technique. [En ligne]. Disponible : https://www.wiltronics.com.au/wp-content/uploads/datasheets/HA9740%20Data%20Sheet.pdf

[8\] Espressif Systems, « Analog to Digital Converter (ADC) », *ESP-IDF Programming Guide*, v4.4.8, ESP32. [En ligne]. Disponible : https://docs.espressif.com/projects/esp-idf/en/v4.4.8/esp32/api-reference/peripherals/adc.html. Les versions antérieures notent cette atténuation 11 dB.

[9\] Clemson University, « Battery safety », Clemson University Fire Department. [En ligne]. Disponible : https://clemson.edu/cusafety/cufd/safety/battery-safety.html

[10\] Projects with Red, « plotclock », dépôt GitHub. [En ligne]. Disponible : https://github.com/ProjectsWithRed/plotclock

[11\] D. Procida, « BrachioGraph: the cheapest, simplest possible pen-plotter », dépôt GitHub. [En ligne]. Disponible : https://github.com/evildmp/BrachioGraph

[12\] johnsonfarmsus, « WiFi Pen Plotter (pen-plotter-esp32) », dépôt GitHub. [En ligne]. Disponible : https://github.com/johnsonfarmsus/pen-plotter-esp32
