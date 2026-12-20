# CAO

Sources FreeCAD (`.FCStd`) et exports `.step` des pièces du bras.

- Version de FreeCAD : à indiquer au premier fichier ajouté.
- Les cotes clés (L1 = 80 mm, L2 = 60 mm, logement SG90) sont dans une table de
  paramètres nommée, pas dans les esquisses. Voir [CONTRIBUTING.md](../../../../CONTRIBUTING.md).
- Chaque modification de source s'accompagne, dans le même commit, de l'export
  `.step` et du `.stl` correspondant dans [../stl/](../stl/).
