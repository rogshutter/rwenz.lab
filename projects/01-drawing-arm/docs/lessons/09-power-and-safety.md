# 09 · L’énergie et la sécurité

**Pour tous.** La batterie donne jusqu’à 12,6 V, les servos veulent 5 V : un module abaisse la tension. Deux résistances permettent à l’ESP32 de surveiller la batterie sans se brûler.

**Pour aller plus loin.** Le pont diviseur ramène la tension de la batterie dans la plage que l’ESP32 mesure bien.

```math
V_{\text{GPIO}} = V_{\text{bat}}\,\frac{R_2}{R_1+R_2} = 12{,}6 \times \frac{22}{122} \approx 2{,}27\ \text{V}
```

R₁ = 100 kΩ et R₂ = 22 kΩ. Avec l’atténuation de 12 dB, Espressif recommande de mesurer entre 150 et 2 450 mV [8] : 2,27 V y entre. Pour les seuils, une fiche de sécurité universitaire interdit de descendre sous 3,0 V par cellule et conseille de rester au-dessus de 3,5 V [9]. D’où l’alerte à 10,5 V (3,5 V × 3) et la désactivation des impulsions sous 9,9 V (3,3 V × 3, marge que j’ai choisie).

---

Références : voir le [dossier technique](../technical-dossier.md#références).
