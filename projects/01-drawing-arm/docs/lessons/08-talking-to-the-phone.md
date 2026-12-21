# 08 · Parler au téléphone

**Pour tous.** Le robot crée son propre réseau Wi-Fi. Le téléphone s’y connecte, ouvre une page, et chaque trait du doigt part vers le robot.

**Pour aller plus loin.** La page convertit les positions normalisées u et v entre 0 et 1 en millimètres avant envoi. La touche Tracer transmet les points au bras selon la formule :

```math
x = -50 + 100\,u \qquad y = 122 - 65\,v
```

x et y sont en millimètres. Le signe moins vient de l’écran, où v augmente vers le bas.

---

Références : voir le [dossier technique](../technical-dossier.md#références).
