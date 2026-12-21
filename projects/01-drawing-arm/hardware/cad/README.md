# Bras traceur à collier réglable

![Bras déployé, rendu issu de la CAO](../../docs/images/assembly.png)

[Source paramétrique FreeCAD](drawing-arm.FCStd) · [Assemblage au repos](assembly.FCStd) · [STL et STEP](../stl/) · [Impression](../printing.md) · [Gabarit A4](../calibration-sheet.pdf)

Le socle rond porte l’épaule. Les sections elliptiques des deux segments forment une courbe qui monte au coude et redescend au poignet. L’épaule et le coude tournent dans le plan horizontal. Les entraxes de 80 et 60 mm restent ceux du firmware.

## Changer de stylo

![Collier avec douille et vis moletée](../../docs/images/clamp.png)

La molette rapproche les oreilles du collier fendu. La fente se rouvre par élasticité quand on desserre la vis. Le collier et le stylo coulissent ensemble dans le guide blanc. Le palonnier de S3 pousse sous le rebord du collier. Le retour se fait par gravité, à vérifier sur le prototype.

| Corps cylindrique visé | Pièce à insérer | Alésage libre avant serrage |
| --- | --- | --- |
| Ø 8 mm | [Douille 8](../stl/liner-8.stl) | 8,2 mm |
| Ø 10 mm | [Douille 10](../stl/liner-10.stl) | 10,2 mm |
| Ø 12 mm | [Douille 12](../stl/liner-12.stl) | 12,2 mm |
| Ø 14 mm | [Collier seul](../stl/pen-clamp.stl) | 14,4 mm |

La vis assure le serrage fin. Pour un autre diamètre, adapter la douille à la cote mesurée sur le corps du stylo. Une seule douille se monte à la fois. La plage de serrage réelle dépend du matériau et des tolérances de l’imprimante.

![Éclaté du collier, de la douille, de la vis et de l’écrou](../../docs/images/exploded-clamp.png)

1. Insérer un écrou hexagonal M3 dans le logement à six pans. Engager la vis moletée M3 × 20 depuis la face opposée. Le modèle prévoit une molette de 10 mm et un passage de 3,4 mm. Le filetage est simplifié sur la vue.
2. Glisser le tube du collier par le haut dans le poignet. Orienter les oreilles vers l’extérieur, à l’opposé du levier de S3. Aligner les méplats du guide et du tube. Hors méplat, le tube de 19,6 mm laisse un jeu diamétral nominal de 0,7 mm dans le guide de 20,3 mm. Côté plat, le jeu nominal est de 0,4 mm.
3. Aligner la fente de la douille sur celle du collier. Sa collerette repose sur le dessus. Placer la pointe au contact du papier, levier baissé, puis serrer à la main jusqu’à immobiliser le stylo. Si les oreilles se touchent ou que le corps s’écrase, desserrer et changer de douille.
4. Vérifier que le tube glisse encore librement et que le levier reste sous la partie pleine du rebord. Le méplat limite la rotation et maintient le rebord élargi du côté du levier. Ne pas forcer si le tube coince. Contrôler la levée et la descente dix fois, puis vérifier l’absence de trait entre deux mouvements.

## Montage du bras

1. Fixer le socle Ø 80 mm sur le gabarit, graduations vers le papier et passage de câble à l’arrière. Les quatre perçages Ø 3,6 sont sur un cercle de 73 mm de diamètre. Les traits sont espacés de 15°.
2. Passer les câbles, fixer S1 et S2 par leurs oreilles avec deux M2 par servo. Les axes sont décalés de 5,1 mm du centre des fenêtres, côté droit du socle et extrémité libre du bras. Mesurer les servos avant de lancer l’impression.
3. Centrer les servos à vide, puis couper l’alimentation. Poser les couronnes avant les palonniers. Révision B. Centrer les couronnes sur leur rebord extérieur, Ø 48 à l’épaule et Ø 40,8 au coude. L’axe du coude est décalé de 5,1 mm par rapport au centre de sa couronne. Utiliser les [témoins avant montage](../gauges/). Vérifier le passage du moyeu et la garde sous chaque segment. Les disques sont facultatifs.
4. Loger chaque palonnier simple sous le segment. Conserver sa vis centrale et adapter les petites vis aux perçages disponibles entre 8 et 14 mm de rayon. Placer la tête de fixation dans le dégagement du cache, côté intérieur de la lumière. Contrôler les angles à l’essai E1 avant de poser les caches.
5. Insérer S3 depuis le côté du stylo, axe en bas, dirigé horizontalement vers le levier. Utiliser les deux M2 restantes. Sortir le fil par l’ouverture arrière de la coque. Fixer les habillages avec un adhésif mince amovible hors des surfaces mobiles. Omettre tout habillage qui frotte. Prévoir une boucle de câble libre à chaque articulation.

## Modifier les cotes dans FreeCAD 1.1.4

Ouvrir **drawing-arm.FCStd** puis la feuille **Parameters**. Modifier la colonne B, recalculer, contrôler les volumes et réexporter les solides modifiés en STEP et STL. Les sections des deux lissages sont également accessibles dans l’arbre. Les profils de finition, les oreilles et le logement M3 sont des solides de forme fixe. L’assemblage est une vue statique indépendante au point (0, 90 mm).

| Paramètres | Défaut | Effet |
| --- | --- | --- |
| UpperLength, LowerLength | 80 / 60 mm | Entraxes. Tout changement nécessite aussi une mise à jour du firmware et des calculs de portée. |
| CaseLength, CaseWidth, Fit | 22,2 / 11,8 / 0,30 mm | Logements de 22,8 × 12,4 mm. Mesurer le boîtier et les oreilles de chaque SG90. |
| Offset, Pitch | 5,1 / 27,8 mm | Déport de S1 et S2 et entraxe des fixations. Vérifier séparément les couronnes et la coque de S3. |
| HubDia, HornWidth, HornDepth | 9,6 / 6,6 / 1,6 mm | Empreinte du palonnier simple de 17 mm au plus depuis l’axe. |
| PenDia, PenClearance | 10 / 0,2 mm | Diamètre cible de la douille centrale et jeu diamétral des trois douilles. Pour un corps de 9,5 mm, régler PenDia à 9,5 mm et réexporter cette douille. |

## Vérifications

Voir la [revue mécanique pièce par pièce](../mechanical-review.md) et les [réglages OrcaSlicer](../printing.md). Les pièces restent à valider sur le matériel réel. Matériel sous CERN-OHL-S-2.0.
