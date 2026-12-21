// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Toutes les valeurs à régler au même endroit.
// Les valeurs marquées « essai E1 » sont provisoires : remplace-les par tes mesures.

#pragma once

#include "kinematics.h"

// --- Broches (voir docs/technical-dossier.md, section Électronique) ---------
constexpr int SHOULDER_SERVO_PIN = 18;  // S1, épaule
constexpr int ELBOW_SERVO_PIN = 19;     // S2, coude
constexpr int PEN_SERVO_PIN = 21;       // S3, levée du stylo
constexpr int BATTERY_SENSE_PIN = 34;   // point milieu du pont diviseur

// --- Géométrie --------------------------------------------------------------
// Longueurs mesurées sur les pièces imprimées, pas seulement lues dans la CAO.
constexpr ArmGeometry ARM = {
    80.0f,   // upperArmLengthMm (L1)
    60.0f,   // forearmLengthMm (L2)
    0.0f,    // shoulderMinDeg
    180.0f,  // shoulderMaxDeg
    20.0f,   // elbowMinDeg
    150.0f,  // elbowMaxDeg
};

// Position de repos : centre de la zone de dessin.
constexpr PointMm HOME_POINT = {0.0f, 90.0f};

// --- Étalonnage des servos (essai E1) --------------------------------------
// Durée d'impulsion pour 0° et 180° de chaque servo. Les SG90 varient d'un lot
// à l'autre : 544 et 2400 µs ne sont que des valeurs de départ courantes.
struct ServoCalibration {
  int pulseAt0DegUs;
  int pulseAt180DegUs;
  float mountingOffsetDeg;  // angle servo = angle articulaire + décalage
};

constexpr ServoCalibration SHOULDER_CALIBRATION = {544, 2400, 40.0f};  // essai E1
constexpr ServoCalibration ELBOW_CALIBRATION = {544, 2400, 3.0f};      // essai E1
constexpr ServoCalibration PEN_CALIBRATION = {544, 2400, 0.0f};        // essai E1

// --- Mouvement --------------------------------------------------------------
constexpr float MAX_STEP_MM = 0.5f;      // longueur maximale d'un pas sur un trait
constexpr unsigned long STEP_PERIOD_MS = 30;  // un pas toutes les 30 ms, ~17 mm/s
constexpr unsigned long PEN_SETTLE_MS = 150;  // attente après chaque levée ou pose

// --- Batterie 3S ------------------------------------------------------------
constexpr float DIVIDER_R1_OHM = 100000.0f;
constexpr float DIVIDER_R2_OHM = 22000.0f;
constexpr float BATTERY_WARNING_V = 10.5f;  // 3,5 V par cellule
constexpr float BATTERY_CUTOFF_V = 9.9f;    // 3,3 V par cellule

// Mise en service : lever les verrous après les essais E1, E2 et E4.
// Sur alimentation de laboratoire 5 V seule, désactiver la mesure explicitement.
// Ne jamais exploiter une LiPo sans protection indépendante.
constexpr bool MONITOR_3S = true;
constexpr bool MECHANICS_VERIFIED = false;
constexpr float ADC_GAIN = 1.0f;
constexpr int PEN_DOWN_US = 1500;
constexpr int PEN_UP_US = 1665;  // sens et course à vérifier sans stylo
constexpr float DRAW_SPEED_MM_S = 16.0f;
constexpr float ACCEL_MM_S2 = 64.0f;
constexpr float SAFE_MIN_US = 500;
constexpr float SAFE_MAX_US = 2500;

// Impulsions mesurées à 90° et demi-jeu par axe. Zéro au centre
// sélectionne la moyenne des bornes. Ne pas inventer la compensation.
constexpr int SHOULDER_MID_US = 0;
constexpr int ELBOW_MID_US = 0;
constexpr float SHOULDER_TRIM_US = 0;
constexpr float ELBOW_TRIM_US = 0;
