# Outils

[Comparer deux commandes de trajectoire](compare-paths.cpp) et [mesurer les essais E5 et E6](measure.py). Voir le [protocole](../firmware/README.md#comparer-et-mesurer).
Licence GPL-3.0-or-later.

## Simulation 3D sous MATLAB

[simulate_arm.m](simulate_arm.m) anime le bras en 3D avec les pièces de [hardware/stl](../hardware/stl/) et trace le dessin sur la feuille. Il reprend les calculs du pilote : cinématique inverse, arrondi des impulsions à la microseconde, profil de vitesse et pauses du stylo, avec les constantes lues dans [config.h](../firmware/drawing_arm/config.h).

Ouvrir MATLAB dans ce dossier `tools/`. Avec MATLAB Online, copier d’abord tout le dossier du projet 01 dans MATLAB Drive. Puis :

```matlab
simulate_arm('selftest')                          % compare les calculs au code C++ du pilote
simulate_arm                                      % carré de 40 mm
simulate_arm('stickman')                          % bonhomme en quatre traits
simulate_arm('path -20 70 20 70 20 110')          % mêmes commandes que le moniteur série
simulate_arm('square', 'Speed', 3)                % animation trois fois plus rapide
simulate_arm('stickman', 'Video', 'bonhomme.mp4') % vidéo MPEG-4
sim = simulate_arm('square', 'Animate', false);   % données seules, un échantillon toutes les 30 ms
```

Un fichier texte peut contenir des commandes (`path`, `xy`, `square`, `home`, une par ligne) ou un point `x y` par ligne, avec une ligne vide entre deux traits, comme pour le simulateur de la PR n° 5. Un trait que le pilote refuserait (point hors de la zone, hors de portée ou hors des limites des servos) est refusé de la même façon, avec le point en cause.

`help simulate_arm` liste les options. `'Simplify', 0.3` allège l’affichage si l’animation saccade. `'Lengths'` et `'Zone'` permettent d’essayer une autre géométrie, par exemple pour une feuille A4 : le bras est alors simplifié, car les pièces STL n’existent qu’en 80 et 60 mm.

La simulation est cinématique : elle montre le mouvement commandé par le pilote, pas le jeu des engrenages, la zone morte des servos, la flexion des bras ni les vibrations. Seuls les essais E5 à E7 sur papier mesurent ces défauts.

Le placement des pièces a été relevé dans [assembly.FCStd](../hardware/cad/assembly.FCStd) et contrôlé sommet par sommet à la pose de référence. Le script n’utilise aucune boîte à outils. Essayé sous MATLAB R2026b : `simulate_arm('selftest')` retrouve les 848 points du code C++ à 0,00003 mm près, et l’animation, la vidéo et les profils fonctionnent. Sous GNU Octave, gratuit, il devrait tourner sans la vidéo, ce qui n’a pas été essayé.

## Dessiner une image

[image_to_strokes.m](image_to_strokes.m) transforme une image en traits pour le bras. Les contours de l’image, ses lignes d’égale luminosité comme les courbes de niveau d’une carte, sont ajustés à la zone de dessin. Ils sont simplifiés à 0,1 mm près, ordonnés pour réduire les déplacements stylo levé, puis découpés en traits de 160 points au plus.

```matlab
simulate_arm('logo.png')                                    % contours d’une image, dessinés en 3D
strokes = image_to_strokes('photo.jpg', 'Levels', [0.3 0.5 0.7], 'Preview', true);
simulate_arm(strokes, 'Speed', 8)
image_to_strokes('logo.png', 'Output', 'logo.txt')          % une commande path par trait
```

Un seuil (`'Levels'`, 0,75 par défaut) suffit pour un logo à aplats de couleur : plusieurs seuils doublent ses bords. Pour une photo, deux ou trois seuils donnent un dessin en courbes de niveau. Chaque sommet gardé coûte un arrêt du bras : `'ToleranceMm'` règle le compromis entre finesse et durée. MATLAB ne lit pas le WebP : convertir d’abord l’image en PNG.

Le fichier de commandes se relit avec `simulate_arm('logo.txt')` et s’envoie au vrai bras avec `send_drawing`.

## Envoyer un dessin au vrai bras

[send_drawing.m](send_drawing.m) envoie un dessin au bras, trait par trait. Le pilote n’a pas de file d’attente et la page du téléphone n’envoie qu’un trait : le script envoie chaque trait en commande `path`, attend que le bras réponde « Prêt », puis passe au suivant. Le dessin s’écrit comme pour `simulate_arm` (démonstration, commandes, fichier, image ou traits). Il est vérifié en entier, avec les contrôles du pilote, avant le premier mouvement.

```matlab
send_drawing('logo.txt', 'DryRun', true)                        % vérifie et liste les commandes, sans bras
send_drawing('logo.txt', 'Host', '192.168.4.1')                 % par le Wi-Fi du bras
send_drawing('stickman', 'Port', 'COM5')                        % par le câble USB
send_drawing('logo.txt', 'Host', '192.168.4.1', 'StartAt', 9)   % reprise au trait 9
```

Par Wi-Fi, connecter d’abord l’ordinateur au réseau `Rwenz-01` du bras, avec le mot de passe de `secrets.h`. C’est la liaison conseillée sur batterie : aucun fil ne relie l’ordinateur au bras. Par USB, suivre les règles du [README du firmware](../firmware/README.md) : servos sur leur propre source 5 V avec masse commune, jamais alimentés par l’USB de la carte. L’ouverture du port redémarre souvent la carte, qui repart alors non initialisée.

Avant le premier mouvement, le script lit l’état du bras. Il refuse un bras verrouillé, déjà en mouvement ou dont la batterie est basse, lance l’initialisation (`home`) si besoin et demande confirmation. Garder la coupure de la batterie à portée de main. Ctrl+C interrompt l’envoi : le script demande alors au bras de s’arrêter, ce qui relève le stylo. Après un refus ou une coupure de liaison, le message indique le trait où reprendre avec `'StartAt'`. Une requête d’état perdue est renvoyée, mais pas un trait, que le bras a peut-être déjà reçu.

Le pilote doit être étalonné, avec `MECHANICS_VERIFIED` activé, sinon il refuse tout mouvement. MATLAB ajoute d’ordinaire l’en-tête `Expect: 100-continue` à ses requêtes : le pilote n’y répond pas, et chaque requête attendrait une seconde. Le script retire cet en-tête et ignore le proxy de l’ordinateur, qui ne peut pas joindre le réseau du bras.

Essayé sans bras, avec une imitation du pilote dans MATLAB et un faux serveur Wi-Fi : dessin complet, reprise après un refus, requête ou trait perdu, bras injoignable. Ni la liaison USB ni le vrai bras n’ont encore été essayés.
