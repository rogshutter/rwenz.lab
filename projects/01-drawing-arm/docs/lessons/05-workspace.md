# 05 · La zone que le bras peut atteindre

**Pour tous.** Bras tendu, le stylo va loin ; bras replié, il reste près. Entre les deux, il couvre un anneau. Les servos ne tournent pas sans limite, alors on garde un rectangle sûr au milieu.

**Pour aller plus loin.** Sans butée, le stylo couvre l’anneau 20 mm ≤ r ≤ 140 mm (|L₁ − L₂| à L₁ + L₂). Avec θ₁ entre 0° et 180° et θ₂ entre 20° et 150°, le rectangle de 100 × 65 mm (x de −50 à 50 mm, y de 57 à 122 mm) est entièrement atteignable : je l’ai vérifié par calcul sur une grille de 441 points.

| Point (x ; y) en mm | θ₁ | θ₂ |
| --- | --- | --- |
| Centre (0 ; 90) | 49,2° | 101,4° |
| Bas gauche (−50 ; 57) | 86,1° | 116,3° |
| Bas droite (50 ; 57) | 3,5° | 116,3° |
| Haut gauche (−50 ; 122) | 95,4° | 39,7° |
| Haut droite (50 ; 122) | 50,8° | 39,7° |
| Milieu bas (0 ; 57) | 41,5° | 134,7° |

L’épaule utilise donc θ₁ de 3,5° à 95,4°, le coude θ₂ de 39,7° à 134,7°. On monte chaque palonnier pour que la position centrale du servo (90°) corresponde au milieu de cette plage : θ₁ ≈ 50° et θ₂ ≈ 87°. Chaque servo garde ainsi environ 40° de marge de chaque côté.

---

Références : voir le [dossier technique](../technical-dossier.md#références).
