// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Cinématique du bras plan à deux segments.
// Ce module n'utilise pas Arduino : il se teste sur l'ordinateur (pio test -e native).
// Les formules sont expliquées dans docs/lessons/03-forward-kinematics.md
// et docs/lessons/04-inverse-kinematics.md.

#pragma once

// Géométrie et limites articulaires du bras.
// Origine : axe de l'épaule ; x vers la droite, y vers l'avant (mm).
struct ArmGeometry {
  float upperArmLengthMm;  // L1 : axe épaule -> axe coude
  float forearmLengthMm;   // L2 : axe coude -> pointe du stylo
  float shoulderMinDeg;    // limites de theta1, mesuré depuis l'axe x
  float shoulderMaxDeg;
  float elbowMinDeg;       // limites de theta2, mesuré depuis le prolongement du segment 1
  float elbowMaxDeg;
};

struct JointAngles {
  float shoulderDeg;  // theta1
  float elbowDeg;     // theta2
};

struct PointMm {
  float xMm;
  float yMm;
};

// Cinématique directe : où est le stylo pour ces deux angles ?
PointMm forwardKinematics(const ArmGeometry& arm, const JointAngles& angles);

// Cinématique inverse : quels angles pour amener le stylo en (x ; y) ?
// Renvoie false si le point est hors d'atteinte ou si un angle sort de ses limites.
// Le coude se plie toujours du même côté (racine positive), comme décidé dans la leçon 4.
bool inverseKinematics(const ArmGeometry& arm, const PointMm& target, JointAngles& result);
