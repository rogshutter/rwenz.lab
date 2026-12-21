# Impression avec OrcaSlicer

Les projets OrcaSlicer (3MF) ne sont pas fournis : comme tout fichier tranché, ils dépendent de l’imprimante (voir [CONTRIBUTING.md](../../../CONTRIBUTING.md)). Importer à l’échelle 100 % les fichiers indiqués pour chaque plateau, appliquer les réglages ci-dessous, puis vérifier la machine, la bobine, le plateau et la buse avant de trancher.

**Révision B** · Vérifier les SG90 nus, puis imprimer 00 et 01. En cas de doute, différer 04 à 06 et 09 à 10. Si les couronnes sont prévues, les tester avec 07. Les plateaux 00, 01, 04, 05, 07 et 09 changent en révision B (témoins, socle, bras et couronnes).

## Réglages de départ

Buse de 0,4 mm, couches de 0,20 mm, plaque PEI texturée, taille réelle, remplissage gyroïde. Les supports sont automatiques sur les plateaux 04 à 10. Sur 05 et 06, ajouter un bloqueur de support dans les poches de palonnier, la fenêtre de S3 et les trous M2 : ces plafonds courts s’impriment en pont. Désactiver la hauteur de couche indépendante des supports. Contrôler l’aperçu avant de lancer. Les réglages ont été testés dans OrcaSlicer 2.5.2 et restent à valider sur imprimante.

| Plateau | Contenu | Fichiers | Machine et matière | Parois / remplissage | Orientation et contrôle |
| --- | --- | --- | --- | --- | --- |
| 00 | Support S1 et disque PLA | [fit-s1](gauges/fit-s1.stl), [fit-rotor](gauges/fit-rotor.stl) | P1S PLA | 3 / 16 % | [Contrôler les servos](gauges/) avant les grandes pièces. Poche du disque vers le haut à l’impression. |
| 01 | Support S2, disque LW et guide | [fit-s2](gauges/fit-s2.stl), [fit-rotor](gauges/fit-rotor.stl), [fit-guide](gauges/fit-guide.stl) | A2L ePLA-LW | 3 / 14 % | Tester le disque LW sur les deux supports et vérifier le guide à méplat. |
| 02 | Douilles 8, 10 et 12 | [liner-8](stl/liner-8.stl), [liner-10](stl/liner-10.stl), [liner-12](stl/liner-12.stl) | P1S PC | 4 / 35 % | Collerette en bas, sans support. Bordure 10 mm soudée ; fermer la fente sur la première couche (cale de 0,2 mm), sinon la bordure remplit l’alésage, puis couper ce voile. Choisir une seule douille au montage. |
| 03 | Collier | [pen-clamp](stl/pen-clamp.stl) | P1S PC | 4 / 38 % | Oreilles sur le plateau, tube en haut, sans support. Bordure 10 mm soudée, fente fermée sur la première couche comme pour 02. Couper ce voile, puis libérer la fente et le trou de vis. |
| 04 | Socle | [base](stl/base.stl) | P1S PLA | 3 / 16 % | Semelle en bas. Retirer les supports par le dessous. |
| 05 | Bras | [upper-arm](stl/upper-arm.stl) | A2L ePLA-LW | 3 / 14 % | Pivots verticaux, bordure 4 mm. Nettoyer la poche du palonnier. |
| 06 | Avant-bras | [forearm](stl/forearm.stl) | A2L ePLA-LW | 3 / 14 % | Guide vers le plateau, bordure 8 mm. Garder la glissière libre. |
| 07 | Deux caches et deux couronnes | [joint-cap-x2](stl/joint-cap-x2.stl) en deux exemplaires, [shoulder-ring](stl/shoulder-ring.stl), [elbow-ring](stl/elbow-ring.stl) | P1S PLA | 3 / 12 % | Facultatif. Contrôler les gardes avant fixation. |
| 08 | Coque de levée | [lift-cover](stl/lift-cover.stl) | A2L ePLA-LW | 2 / 8 % | Facultatif. Ouverture en bas. Dégager la sortie du câble. |
| 09 et 10 | Segments plus rigides | [upper-arm](stl/upper-arm.stl), [forearm](stl/forearm.stl) | P1S PLA | 3 / 12 % | Remplacent respectivement 05 et 06 en cas de flexion ou d’écrasement. |

- **A2L** avec [eSUN ePLA-LW expansible](https://www.esun3d.com/id/news/esun-new-lightweight-pla-launched-for-rc-planes-and-cosplay/), 250 °C, débit 0,52 et parois 35 mm/s, ventilateur de pièce 20 à 30 % (100 % sur les ponts et les surplombs). Plateau 55 °C. Bobine sur le support externe de l’A2L, pas dans l’AMS lite. Tester la mousse sur 01. L’alerte sur les plateaux 05, 06 et 08 concerne la vidéo accélérée traditionnelle. La laisser désactivée.
- **P1S PC** (Creality Hyper PC) à 260 °C, plaque PEI texturée à 100 °C sans colle, ventilateur de pièce coupé, au moins 12 s par couche, jupe de 2 tours, essuyage et levée de la buse après la ligne de purge, pièces en une seule rangée au milieu du plateau. Ces réglages ont réussi sur la P1S avec ce filament. Sécher la bobine si elle a pris l’humidité. Le collier est retourné pour éviter les supports prisonniers dans le tube.
- **P1S PLA** à 220 °C et plateau 55 °C. Orca signale que le plateau dépasse le seuil de 45 °C déclaré par le profil générique. Adapter le préréglage à la bobine réelle et vérifier le plateau avant les impressions 00, 04, 07, 09 et 10.

[Essais mécaniques](mechanical-review.md) · [Liste STL et STEP](stl/) · [Montage](cad/) · [Gabarit A4 à imprimer à 100 %](calibration-sheet.pdf)
