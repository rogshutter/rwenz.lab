// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Modèle du fichier privé secrets.h, qui n'est jamais commité (voir .gitignore).
// Copie ce fichier sous le nom secrets.h, dans ce même dossier, puis remplace la
// chaîne vide par ton propre mot de passe de 12 à 63 caractères ASCII.
// Tant que le mot de passe est trop court, le point d'accès Wi-Fi ne démarre pas :
// on évite ainsi un robot ouvert avec un mot de passe connu de tous. Le port
// série reste utilisable dans tous les cas.

#pragma once

#define RWENZ_PASSWORD ""
