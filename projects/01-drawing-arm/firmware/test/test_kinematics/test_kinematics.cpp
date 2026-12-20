// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Tests de la cinématique, exécutés sur l'ordinateur : pio test -e native
// Les valeurs attendues sont celles calculées dans docs/lessons/05-workspace.md.

#include <unity.h>

#include "config.h"
#include "kinematics.cpp"  // compilé ici : l'environnement native ne compile pas le croquis

static const float ANGLE_TOLERANCE_DEG = 0.1f;
static const float POSITION_TOLERANCE_MM = 0.01f;

void setUp() {}
void tearDown() {}

static void assertAngles(float x, float y, float shoulderDeg, float elbowDeg) {
  JointAngles angles;
  TEST_ASSERT_TRUE(inverseKinematics(ARM, {x, y}, angles));
  TEST_ASSERT_FLOAT_WITHIN(ANGLE_TOLERANCE_DEG, shoulderDeg, angles.shoulderDeg);
  TEST_ASSERT_FLOAT_WITHIN(ANGLE_TOLERANCE_DEG, elbowDeg, angles.elbowDeg);
}

// Tableau de la leçon 5
void test_center_of_drawing_area() { assertAngles(0.0f, 90.0f, 49.2f, 101.4f); }
void test_bottom_left_corner() { assertAngles(-50.0f, 57.0f, 86.1f, 116.3f); }
void test_bottom_right_corner() { assertAngles(50.0f, 57.0f, 3.5f, 116.3f); }
void test_top_left_corner() { assertAngles(-50.0f, 122.0f, 95.4f, 39.7f); }
void test_top_right_corner() { assertAngles(50.0f, 122.0f, 50.8f, 39.7f); }
void test_bottom_middle() { assertAngles(0.0f, 57.0f, 41.5f, 134.7f); }

// Hors de l'anneau 20 mm <= r <= 140 mm : refusé
void test_rejects_point_too_far() {
  JointAngles angles;
  TEST_ASSERT_FALSE(inverseKinematics(ARM, {0.0f, 141.0f}, angles));
}
void test_rejects_point_too_close() {
  JointAngles angles;
  TEST_ASSERT_FALSE(inverseKinematics(ARM, {0.0f, 10.0f}, angles));
}

// Dans l'anneau mais hors des butées du coude (20° à 150°) : refusé
void test_rejects_elbow_beyond_limit() {
  JointAngles angles;
  TEST_ASSERT_FALSE(inverseKinematics(ARM, {0.0f, 139.5f}, angles));  // coude ~ 8°
}

// Toute la zone de 100 x 65 mm doit être atteignable, et l'aller-retour
// inverse -> directe doit retomber sur le point de départ.
void test_whole_drawing_area_is_reachable_and_consistent() {
  for (int i = 0; i <= 20; ++i) {
    for (int j = 0; j <= 20; ++j) {
      const PointMm target = {-50.0f + 5.0f * i, 57.0f + 3.25f * j};
      JointAngles angles;
      TEST_ASSERT_TRUE(inverseKinematics(ARM, target, angles));
      const PointMm reached = forwardKinematics(ARM, angles);
      TEST_ASSERT_FLOAT_WITHIN(POSITION_TOLERANCE_MM, target.xMm, reached.xMm);
      TEST_ASSERT_FLOAT_WITHIN(POSITION_TOLERANCE_MM, target.yMm, reached.yMm);
    }
  }
}

int main() {
  UNITY_BEGIN();
  RUN_TEST(test_center_of_drawing_area);
  RUN_TEST(test_bottom_left_corner);
  RUN_TEST(test_bottom_right_corner);
  RUN_TEST(test_top_left_corner);
  RUN_TEST(test_top_right_corner);
  RUN_TEST(test_bottom_middle);
  RUN_TEST(test_rejects_point_too_far);
  RUN_TEST(test_rejects_point_too_close);
  RUN_TEST(test_rejects_elbow_beyond_limit);
  RUN_TEST(test_whole_drawing_area_is_reachable_and_consistent);
  return UNITY_END();
}
