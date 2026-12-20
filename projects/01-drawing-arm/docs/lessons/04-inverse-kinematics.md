# 04 · Le chemin inverse : quels angles pour atteindre un point ?

**Pour tous.** Pour toucher un point sur la table, il n’existe que deux façons de plier le coude, vers la gauche ou vers la droite. Le robot choisit toujours la même. Et certains points sont simplement trop loin ou trop près.

**Pour aller plus loin.** C’est la cinématique inverse, tirée de la loi des cosinus.

```math
\begin{aligned}
D &= \frac{x^2+y^2-L_1^2-L_2^2}{2L_1L_2}\\
\theta_2 &= \operatorname{atan2}\left(\sqrt{1-D^2},\,D\right)\\
\theta_1 &= \operatorname{atan2}(y,x) - \operatorname{atan2}\left(L_2\sin\theta_2,\,L_1+L_2\cos\theta_2\right)
\end{aligned}
```

Si |D| > 1, le point est hors d’atteinte. Le signe + devant la racine fixe le côté du coude. Exemple au centre de la zone, x = 0 et y = 90 mm : D = (8 100 − 6 400 − 3 600) / 9 600 = −0,198, donc θ₂ = 101,4° et θ₁ = 90° − 40,8° = 49,2°.

---

Références : voir le [dossier technique](../technical-dossier.md#références).
