# 07 · Tracer une droite

**Pour tous.** Si on donne seulement le point de départ et le point d’arrivée, le bras trace une courbe, parce que ses articulations tournent. Pour une droite, on la découpe en dizaines de petits pas.

**Pour aller plus loin.**

```math
P_k = A + \frac{k}{N}\,(B-A), \qquad N = \left\lceil \frac{\lVert B-A\rVert}{0{,}5\ \text{mm}} \right\rceil, \qquad k = 0,\dots,N
```

A et B sont les extrémités du trait, P\_k chaque point intermédiaire, N le nombre de pas de 0,5 mm au plus. Chaque P\_k passe par la cinématique inverse.

---

Références : voir le [dossier technique](../technical-dossier.md#références).
