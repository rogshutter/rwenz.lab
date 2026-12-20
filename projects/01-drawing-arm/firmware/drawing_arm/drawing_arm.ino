// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Bras qui dessine · programme de test des servos (jalons J2 et J5, essai E1)
//
// Ce premier programme ne dessine pas encore. Il sert à :
//   - vérifier que chaque servo répond (jalon J2) ;
//   - trouver ses durées d'impulsion pour 0° et 180° (essai E1) ;
//   - une fois le bras monté, envoyer le stylo à un point (x ; y) (jalon J5).
//
// Ouvre le moniteur série à 115200 bauds et tape « help ».

#include <ESP32Servo.h>

#include "config.h"
#include "kinematics.h"

// Bornes de sécurité : aucune impulsion hors de cette plage n'est envoyée.
constexpr int PULSE_LIMIT_MIN_US = 500;
constexpr int PULSE_LIMIT_MAX_US = 2500;

static Servo shoulderServo;
static Servo elbowServo;
static Servo penServo;

struct Joint {
  const char* name;
  Servo* servo;
  int pin;
  const ServoCalibration* calibration;
};

static Joint joints[] = {
    {"epaule", &shoulderServo, SHOULDER_SERVO_PIN, &SHOULDER_CALIBRATION},
    {"coude", &elbowServo, ELBOW_SERVO_PIN, &ELBOW_CALIBRATION},
    {"stylo", &penServo, PEN_SERVO_PIN, &PEN_CALIBRATION},
};
constexpr int JOINT_COUNT = sizeof(joints) / sizeof(joints[0]);

static int clampPulse(int pulseUs) {
  if (pulseUs < PULSE_LIMIT_MIN_US) return PULSE_LIMIT_MIN_US;
  if (pulseUs > PULSE_LIMIT_MAX_US) return PULSE_LIMIT_MAX_US;
  return pulseUs;
}

// Conversion angle -> impulsion : droite entre les deux points d'étalonnage
// (leçon 2, docs/lessons/02-angle-to-pulse.md).
static int servoAngleToPulse(const ServoCalibration& cal, float servoDeg) {
  if (servoDeg < 0.0f) servoDeg = 0.0f;
  if (servoDeg > 180.0f) servoDeg = 180.0f;
  const float span = static_cast<float>(cal.pulseAt180DegUs - cal.pulseAt0DegUs);
  return clampPulse(cal.pulseAt0DegUs + static_cast<int>(span * servoDeg / 180.0f + 0.5f));
}

static void sendPulse(Joint& joint, int pulseUs) {
  const int safePulse = clampPulse(pulseUs);
  joint.servo->writeMicroseconds(safePulse);
  Serial.printf("%s -> %d us\n", joint.name, safePulse);
}

// Un angle articulaire (theta) devient un angle servo grâce au décalage de montage.
static void moveJointTo(Joint& joint, float jointDeg) {
  const float servoDeg = jointDeg + joint.calibration->mountingOffsetDeg;
  Serial.printf("%s : articulation %.1f deg, servo %.1f deg\n", joint.name, jointDeg, servoDeg);
  sendPulse(joint, servoAngleToPulse(*joint.calibration, servoDeg));
}

static bool moveTo(const PointMm& target) {
  JointAngles angles;
  if (!inverseKinematics(ARM, target, angles)) {
    Serial.printf("Point (%.1f ; %.1f) hors d'atteinte : refusé.\n", target.xMm, target.yMm);
    return false;
  }
  moveJointTo(joints[0], angles.shoulderDeg);
  moveJointTo(joints[1], angles.elbowDeg);
  return true;
}

static void printHelp() {
  Serial.println();
  Serial.println("Commandes :");
  Serial.println("  us <n> <us>    impulsion brute au servo n (1 epaule, 2 coude, 3 stylo)");
  Serial.println("                 ex. : us 1 1500   (essai E1, pas de 20 us)");
  Serial.println("  deg <n> <deg>  angle servo de 0 a 180, avec l'etalonnage de config.h");
  Serial.println("  xy <x> <y>     stylo au point (x ; y) en mm, bras monte uniquement");
  Serial.println("  home           stylo au centre de la zone");
  Serial.println("  help           cette aide");
  Serial.println();
}

static Joint* jointFromNumber(int number) {
  if (number < 1 || number > JOINT_COUNT) {
    Serial.println("Numero de servo invalide (1, 2 ou 3).");
    return nullptr;
  }
  return &joints[number - 1];
}

static void handleCommand(const String& line) {
  char command[8] = {0};
  float a = 0.0f;
  float b = 0.0f;
  const int fields = sscanf(line.c_str(), "%7s %f %f", command, &a, &b);
  if (fields < 1) return;

  if (strcmp(command, "us") == 0 && fields == 3) {
    if (Joint* joint = jointFromNumber(static_cast<int>(a))) sendPulse(*joint, static_cast<int>(b));
  } else if (strcmp(command, "deg") == 0 && fields == 3) {
    if (Joint* joint = jointFromNumber(static_cast<int>(a))) {
      sendPulse(*joint, servoAngleToPulse(*joint->calibration, b));
    }
  } else if (strcmp(command, "xy") == 0 && fields == 3) {
    moveTo({a, b});
  } else if (strcmp(command, "home") == 0) {
    moveTo(HOME_POINT);
  } else {
    printHelp();
  }
}

void setup() {
  Serial.begin(115200);
  delay(500);

  // Les servos démarrent un par un : trois démarrages simultanés peuvent faire
  // chuter la tension et redémarrer l'ESP32 (voir Risques dans le dossier).
  for (Joint& joint : joints) {
    joint.servo->setPeriodHertz(50);  // une impulsion toutes les 20 ms
    joint.servo->attach(joint.pin, PULSE_LIMIT_MIN_US, PULSE_LIMIT_MAX_US);
    joint.servo->writeMicroseconds(1500);  // milieu de course, sans forcer
    delay(300);
  }

  Serial.println("Bras qui dessine · test des servos");
  printHelp();
}

void loop() {
  if (Serial.available()) {
    String line = Serial.readStringUntil('\n');
    line.trim();
    if (line.length() > 0) handleCommand(line);
  }
}
