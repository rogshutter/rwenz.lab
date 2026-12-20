# 06 · Pourquoi les traits tremblent

**Pour tous.** C’est comme une lampe de poche : un tout petit mouvement du poignet déplace beaucoup la tache sur le mur. Un servo hésite d’un petit angle, et au bout du bras cela devient quelques millimètres.

**Pour aller plus loin.** Un servo ignore les ordres qui changent moins que sa zone morte : 10 µs selon une fiche [7], 1 µs selon une autre [5]. Avec 10 µs, cela fait 0,9° si 180° couvrent 1 900 µs, et 1,8° si 180° couvrent 1 000 µs.

```math
e \approx r\,\delta\theta \qquad e_{\max} \approx \left(r_{\max}+L_2\right)\delta\theta
```

e est l’écart au stylo, r la distance du stylo à l’axe du servo, δθ l’hésitation angulaire en radians, r\_max = 131,8 mm le coin le plus éloigné de la zone. Dans le pire cas, les deux servos ajoutent leurs écarts : de 3,2 à 6,0 mm. C’est un majorant, pas une mesure ; l’essai E5 dira la vérité.

---

Références : voir le [dossier technique](../technical-dossier.md#références).
