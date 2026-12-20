# 01 · Le servo, un moteur qui sait où il est

**Pour tous.** Un servo cache un petit moteur, des engrenages et un capteur d’angle. Tu lui donnes un angle, il tourne jusqu’à l’atteindre, puis il corrige tout seul si on le pousse.

**Pour aller plus loin.** La carte envoie une impulsion toutes les 20 ms (50 Hz) ; la durée de l’impulsion fixe l’angle. Les fiches techniques du SG90 se contredisent : de 1 à 2 ms pour ±90° selon l’une [4], de 0,5 à 2,4 ms selon une autre [5]. Ses caractéristiques varient aussi d’un lot à l’autre [6]. On ne se fie donc à aucune fiche : on étalonne chaque servo.

---

Références : voir le [dossier technique](../technical-dossier.md#références).
