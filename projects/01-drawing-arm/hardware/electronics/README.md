# Câblage du bras

[Projet KiCad](drawing-arm.kicad_pro) · [Schéma éditable](drawing-arm.kicad_sch) · [PDF A4](drawing-arm.pdf)

Schéma de raccordement de modules, exporté avec KiCad 7.0.11. Garder la bibliothèque locale et sym-lib-table à côté du schéma. Les numéros des symboles représentent les connexions utilisées. Se fier au **nom des broches** sérigraphié sur la carte et au brochage du fabricant. Aucune empreinte de circuit imprimé n’est définie.

## Connexions

| Réseau | Raccordement |
| --- | --- |
| BAT+ puis FUSED | Positif LiPo 3S → F1 (3 A) au plus près du connecteur → SW1 |
| VBAT_SW | Sortie de SW1 vers IN+ de U1 et R1 (100 kΩ) |
| BAT_ADC | Jonction R1 / R2 (22 kΩ) vers GPIO34, autre extrémité de R2 à la masse |
| +5V | OUT+ de U1 vers C1+, entrée 5 V de U2 et fils rouges des trois SG90 |
| GND | Négatif batterie, IN− et OUT− de U1, C1−, R2, U2 et fils marron des trois servos |
| PWM18 / PWM19 / PWM21 | GPIO18 → M1 épaule, GPIO19 → M2 coude, GPIO21 → M3 levée, fils orange |

## Mise en service

- Débrancher la batterie pour câbler. Utiliser un abaisseur à masse commune. Vérifier le calibre des fils, les caractéristiques en courant continu de SW1 et le pouvoir de coupure de F1 pour la batterie. Le calibre de 3 A vient du cahier des charges et reste à valider. [Principe de protection du départ batterie](https://www.bluesea.com/support/articles/98/DC_Circuit_Protection).
- Mesurer la sortie de U1 à vide, la régler à **5,0 V**, puis débrancher la batterie avant de raccorder la charge. Distribuer directement depuis U1 avec C1 (1 000 µF, 16 V minimum) près des servos. Contrôler la polarité. Ne pas faire passer le courant des servos par la carte.
- Vérifier que la carte accepte bien 5 V sur l’entrée retenue. Isoler la liaison entre le rail externe et la broche 5 V de la carte pour la programmation USB. Ne jamais relier les deux alimentations simultanément. Voir le [guide Espressif DevKitC V4](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp32-devkitc/user_guide.html#power-supply-options).
- Mesurer le pont avant raccordement à GPIO34. Avec les résistances nominales, la tension est multipliée par 22/122, soit 2,27 V pour 12,6 V et 1,79 V pour 9,9 V. Contrôler au multimètre et étalonner la lecture. Le [pilote](../../firmware/README.md) verrouille les PWM après trois mesures hors plage. Le rail 5 V reste alimenté. Prévoir une surveillance indépendante de la LiPo.

Le PDF et la liste des connexions ont été exportés par KiCad. Les neuf réseaux ont été comparés au câblage attendu. Le montage physique et le fonctionnement sous charge restent à vérifier.
