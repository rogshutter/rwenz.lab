# Revue mécanique du bras

**Statut : prototype numérique.** Vérifier les trois servos réels, les palonniers, les pièces imprimées et la rigidité avant tout tracé. Les vues CAO représentent un assemblage nominal sans déformation du collier.

## Révision B · Contrôle des pivots

Les rebords imprimés passent de 7,1 à 6,5 mm en S1 et de 7,5 à 6,7 mm en S2 par rapport à l’appui des oreilles. Les deux couronnes de 1,2 mm sont ajourées. Les entraxes, la hauteur d’assise des servos, la prise sur les cannelures et la face d’appui du palonnier restent inchangés. Employer ensemble les versions B du socle, du bras supérieur et des couronnes.

| Écart nominal en mm | S1 | S2 |
| --- | ---: | ---: |
| Marge entre le plan du disque et la couronne, sans adhésif | 2,30 | 2,10 |
| Distance 3D minimale entre bras et couronne | 2,58 | 2,05 |
| Distance 3D minimale entre palonnier et couronne | 2,98 | 2,20 |
| Distance minimale entre partie mobile imprimée et servo simplifié, axe compris | 1,30 | 1,30 |
| Moyeu contre bossage du servo simplifié | 0,00 | 0,00 |

Le calcul vertical compare deux plans même sans recouvrement. La distance 3D tient compte des arrondis et de la forme du bras. [Mesures sur les maillages](../docs/test-logs/pivot-clearances.csv) tous les degrés, bornes retenues de 0 à 180° pour S1 et de 39 à 135° pour S2, sans déformation. Les angles sont articulaires. À partir de 158° de repli S2, le balayage élargi détecte un contact entre les deux bras. Le tracé nominal impose 39,7 à 134,7°. Les ordres directs us et deg sont réservés au banc sans segments.

La [fiche TowerPro](https://towerpro.com.tw/product/sg90-analog/) ne spécifie pas la garde du moyeu monté. La cote de 0,20 mm est un seuil d’atelier proposé pour ce prototype. Vérifier le servo réel avec son palonnier et sa vis serrée puis [utiliser les témoins](gauges/). Si le moyeu touche déjà à vide, tester un autre ensemble compatible. Aucun changement de couronne ne peut supprimer ce contact interne au couple servo-palonnier.

## Pièces à contrôler

| Pièce | Vérification numérique | Contrôle à l’atelier |
| --- | --- | --- |
| Socle | Semelle Ø 80, quatre perçages Ø 3,6 sur cercle Ø 73. Fenêtre 22,8 × 12,4. | Fixer la semelle à plat. Contrôler les têtes de vis et la sortie du câble S1. |
| Bras supérieur | Entraxe 80 mm, coude surélevé. Poche de palonnier et oreilles S2 vérifiées sur géométrie nominale. | Vérifier la rigidité et la tenue des fixations dans la mousse. Mesurer l’entraxe après impression. |
| Avant-bras | Entraxe 60 mm. Le méplat du guide est à 9,35 mm de l’axe. Passage sous le coude vérifié. | Essayer la course du collier avec le vrai stylo. Vérifier le câble S3 et l’accès aux écrous du montant. |
| Collier | Méplat à 8,95 mm, fente libre 3,5 mm, trou Ø 3,4, empreinte M3. Rebord décalé de 1,3 mm côté levier. | Contrôler le serrage à la main sans fissure, le libre retour par gravité et la tenue de l’écrou. Le serrage n’a pas été simulé. |
| Douille 8 | Alésage nominal 8,2 mm, extérieur 14,1 mm. | Essayer le stylo fin sans écraser son corps. |
| Douille 10 | Alésage 10,2 mm. Variante de la maquette. | Vérifier le centrage et le glissement une fois serrée. |
| Douille 12 | Alésage 12,2 mm. Paroi nominale 0,95 mm. | Contrôler la continuité des parois dans l’aperçu du trancheur et l’absence de fissure. |
| Cache bombé × 2 | Dégagement intérieur de 2,3 mm. | Confirmer que la tête de vis ne soulève pas le cache. |
| Couronne épaule | Épaisseur 1,2 mm, ouverture Ø 36 mm. | Contrôler le libre passage du palonnier avant collage. |
| Couronne coude | Ouverture Ø 29,6 mm concentrique au rebord, axe du moteur décalé de 5,1 mm. | Respecter le sens de montage et contrôler le jeu sur toute la course. |
| Coque de levée | Logement arrière, sortie de fil et passage des fixations S3. | Vérifier le rayon de courbure du câble réel. Omettre la coque si elle comprime le fil. |

## Étendue des essais numériques

- FreeCAD a relu les 11 STEP. Les 11 STL sont fermés, chaque arête est partagée par deux triangles de sens opposés. Les sept configurations contrôlées en volumes ne présentent pas d’interpénétration nominale.
- Sur une grille de 51 × 34 points couvrant les bords du dessin, la bibliothèque FCL a comparé les maillages des groupes mobiles, à 0° et 16° de levée. Les seules paires en contact au cours du balayage sont S1 et son palonnier, S2 et son palonnier. La levée a aussi été échantillonnée par pas de 1° dans le repère du poignet. Les contacts d’entraînement du levier et de son axe sont traités à part. Ce contrôle discret ne prouve pas la liberté de toute trajectoire.
- Les six fixations ont été représentées par des M2 × 10 avec têtes Ø 4 × 1,6 et enveloppes d’écrous Ø 4,62 × 1,6 mm. Deux vis de fixation de palonnier ont été placées au rayon 9,5 mm. Elles traversent intentionnellement les palonniers simplifiés, modélisés sans ces trous. **Vérifier que les trous réels s’alignent et que les vis ne dépassent pas sous le palonnier.** Les deux vis centrales d’origine, les câbles et l’adhésif ne sont pas inclus dans ce calcul.
- Sur le modèle, les moyeux de S1 et S2 arrivent au contact du dessus des carters. Aucune garde axiale positive n’est démontrée à cette interface. Contrôler à vide, avec la vis centrale serrée. Si le palonnier frotte, arrêter et relever la hauteur de sortie de l’axe avant d’adapter la pièce. Ne pas compenser en desserrant la vis.
- Le levier de 11,5 mm donne environ 3,11 mm de course verticale sur 16°. Au point haut son coin d’appui se trouve à environ 11,36 mm du centre du stylo. L’appui plat du collier révisé atteint environ 12,95 mm de ce côté, soit 1,59 mm de recouvrement théorique avant jeux. Un dégagement local réduit le frottement possible du levier sur le tube. Vérifier dix cycles de retour avec le stylo choisi.

## Ce que le poids permet de conclure

Les deux segments seuls passent de 39,06 g de PLA dense estimés à 19,20 g d’ePLA-LW. Ces valeurs viennent des longueurs extrudées par OrcaSlicer, hors supports et bordures, sur les réglages de chaque plateau. Elles excluent le stylo, les servos, la visserie, les câbles, les habillages et le collier. Peser les pièces. Les programmes emploient des pourcentages de remplissage différents.

Les axes tournent verticalement. La masse agit sur l’inertie et la flexion des axes. La force tangentielle de la pointe contribue aussi au couple. Pour 0,3 N supposé au coin à 131,85 mm, la borne statique de cette contribution est de 0,040 N·m à l’épaule et de 0,018 N·m au coude. Le [SG90 TowerPro](https://towerpro.com.tw/product/sg90-analog/) annonce un couple de **blocage** de 1,8 kgf·cm à 4,8 V. Cette valeur ne donne ni le couple continu admissible ni la charge radiale acceptable. Le porte-à-faux, le courant au démarrage, les vibrations et la friction restent à mesurer.

Commencer sans les habillages, avec le stylo le plus léger disponible. Tester la levée, puis le centre et les coins. Contrôler les objectifs du [dossier technique](../docs/technical-dossier.md) sur papier. Si la mousse s’écrase près des vis ou si l’avant-bras fléchit, essayer d’abord l’avant-bras PLA dense du plateau 10.
