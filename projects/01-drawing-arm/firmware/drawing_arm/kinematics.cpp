// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later

#include "kinematics.h"

#include <cmath>

namespace {

// Noms propres à ce fichier : Arduino définit déjà PI, DEG_TO_RAD et RAD_TO_DEG
// comme macros, ce qui provoquerait des conflits.
constexpr float kPi = 3.14159265358979f;
constexpr float kDegPerRad = 180.0f / kPi;

float toRadians(float deg) { return deg / kDegPerRad; }
float toDegrees(float rad) { return rad * kDegPerRad; }

}  // namespace

PointMm forwardKinematics(const ArmGeometry& arm, const JointAngles& angles) {
  const float t1 = toRadians(angles.shoulderDeg);
  const float t12 = toRadians(angles.shoulderDeg + angles.elbowDeg);
  return {arm.upperArmLengthMm * std::cos(t1) + arm.forearmLengthMm * std::cos(t12),
          arm.upperArmLengthMm * std::sin(t1) + arm.forearmLengthMm * std::sin(t12)};
}

bool inverseKinematics(const ArmGeometry& arm, const PointMm& target, JointAngles& result) {
  const float l1 = arm.upperArmLengthMm;
  const float l2 = arm.forearmLengthMm;
  const float x = target.xMm;
  const float y = target.yMm;

  if (!(l1 > 0 && l2 > 0) || !std::isfinite(x) || !std::isfinite(y)) return false;

  // Loi des cosinus : D est le cosinus de l'angle du coude.
  const float d = (x * x + y * y - l1 * l1 - l2 * l2) / (2.0f * l1 * l2);
  if (!std::isfinite(d) || d < -1.0f || d > 1.0f) {
    return false;  // point trop loin ou trop près : aucun triangle possible
  }

  // Racine positive : le coude se plie toujours du même côté.
  const float elbowRad = std::atan2(std::sqrt(1.0f - d * d), d);
  const float shoulderRad =
      std::atan2(y, x) - std::atan2(l2 * std::sin(elbowRad), l1 + l2 * std::cos(elbowRad));

  const JointAngles angles = {toDegrees(shoulderRad), toDegrees(elbowRad)};

  // On refuse un point que les servos ne peuvent pas atteindre sans forcer en butée.
  if (angles.shoulderDeg < arm.shoulderMinDeg || angles.shoulderDeg > arm.shoulderMaxDeg ||
      angles.elbowDeg < arm.elbowMinDeg || angles.elbowDeg > arm.elbowMaxDeg) {
    return false;
  }

  result = angles;
  return true;
}
