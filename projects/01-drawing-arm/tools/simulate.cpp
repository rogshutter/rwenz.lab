// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Simulation quasi statique, sans accès au matériel.
#include "../firmware/drawing_arm/config.h"

#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {
struct Step {
  PointMm target;
  bool penDown;  // état du stylo pendant le déplacement qui aboutit ici
  bool start;
};

using Stroke = std::vector<PointMm>;

float distanceMm(PointMm a, PointMm b) {
  return std::hypot(a.xMm - b.xMm, a.yMm - b.yMm);
}

// Les traits restent en coordonnées papier, indépendantes de la motorisation.
std::vector<Stroke> readStrokes(std::istream& input) {
  std::vector<Stroke> strokes;
  std::string line;
  bool newStroke = true;
  int lineNumber = 0;
  while (std::getline(input, line)) {
    ++lineNumber;
    std::istringstream data(line);
    if ((data >> std::ws).eof()) {
      newStroke = true;
      continue;
    }
    PointMm p;
    std::string extra;
    if (!(data >> p.xMm >> p.yMm) || data >> extra ||
        !std::isfinite(p.xMm) || !std::isfinite(p.yMm) ||
        std::abs(p.xMm) > 50 || p.yMm < 57 || p.yMm > 122) {
      throw std::runtime_error("Point invalide ou hors zone, ligne " + std::to_string(lineNumber));
    }
    if (newStroke) strokes.emplace_back();
    strokes.back().push_back(p);
    newStroke = false;
  }
  if (strokes.empty()) throw std::runtime_error("Dessin vide");
  return strokes;
}

std::vector<Step> plan(const std::vector<Stroke>& strokes) {
  std::vector<Step> steps;
  PointMm from = HOME_POINT;
  for (const auto& stroke : strokes) {
    bool first = true;
    for (const auto& to : stroke) {
      const int n = static_cast<int>(std::ceil(distanceMm(from, to) / MAX_STEP_MM));
      for (int i = 1; i <= n; ++i) {
        const float t = static_cast<float>(i) / n;
        const PointMm p{from.xMm + t * (to.xMm - from.xMm),
                        from.yMm + t * (to.yMm - from.yMm)};
        steps.push_back({i == n ? to : p, !first, false});
      }
      // Un point isolé est une pose de stylo, même sans déplacement.
      if (first) steps.push_back({to, false, true});
      first = false;
      from = to;
    }
  }
  return steps;
}

struct Axis {
  ServoCalibration cal;
  double previousUs = 0;
  double outputUs = 0;
  int direction = 0;
  bool initialized = false;

  float move(float angleDeg, double widthUs, double correctionUs) {
    const double spanUs = cal.pulseAt180DegUs - cal.pulseAt0DegUs;
    const double servoDeg = angleDeg + cal.mountingOffsetDeg;
    if (spanUs == 0 || servoDeg < 0 || servoDeg > 180)
      throw std::runtime_error("Étalonnage ou angle servo invalide");
    const double targetUs = cal.pulseAt0DegUs + spanUs * servoDeg / 180.0;
    if (initialized && targetUs != previousUs) direction = targetUs > previousUs ? 1 : -1;
    previousUs = targetUs;
    const double commandUs = std::round(targetUs + correctionUs * direction);
    if (commandUs < std::min(cal.pulseAt0DegUs, cal.pulseAt180DegUs) ||
        commandUs > std::max(cal.pulseAt0DegUs, cal.pulseAt180DegUs))
      throw std::runtime_error("Commande corrigée hors étalonnage");
    // Modèle de jeu à mémoire. La sortie reste fixe tant que le jeu le permet.
    const double halfUs = widthUs / 2;
    outputUs = initialized ? std::clamp(outputUs, commandUs - halfUs, commandUs + halfUs)
                           : commandUs;
    initialized = true;
    return static_cast<float>((outputUs - cal.pulseAt0DegUs) * 180 / spanUs - cal.mountingOffsetDeg);
  }
};

struct ArmModel {
  Axis shoulder{SHOULDER_CALIBRATION};
  Axis elbow{ELBOW_CALIBRATION};

  PointMm move(PointMm p, double widthUs, double correctionUs) {
    JointAngles angles;
    if (!inverseKinematics(ARM, p, angles)) throw std::runtime_error("Point inaccessible");
    return forwardKinematics(ARM, {shoulder.move(angles.shoulderDeg, widthUs, correctionUs),
                                   elbow.move(angles.elbowDeg, widthUs, correctionUs)});
  }
};

double parameter(const std::string& value) {
  std::size_t length = 0;
  const double v = std::stod(value, &length);
  if (length != value.size() || !std::isfinite(v) || v < 0)
    throw std::runtime_error("Paramètre positif ou nul attendu");
  return v;
}
}  // namespace

int main(int argc, char** argv) {
  try {
    if (argc != 3) throw std::runtime_error("Usage : simulate largeur_us correction_us < dessin.txt");
    const double widthUs = parameter(argv[1]);
    const double correctionUs = parameter(argv[2]);
    const auto steps = plan(readStrokes(std::cin));
    ArmModel arm;
    arm.move(HOME_POINT, widthUs, correctionUs);
    int stroke = 0;
    double maxMm = 0;
    double sumSquares = 0;
    int samples = 0;
    std::cout << "stroke,event,x_mm,y_mm,sim_x_mm,sim_y_mm,error_mm\n" << std::setprecision(9);
    for (const auto& step : steps) {
      const auto actual = arm.move(step.target, widthUs, correctionUs);
      if (step.start) ++stroke;
      const double errorMm = distanceMm(step.target, actual);
      if (step.start || step.penDown) {
        maxMm = std::max(maxMm, errorMm);
        sumSquares += errorMm * errorMm;
        ++samples;
      }
      const char* event = step.start ? "start" : (step.penDown ? "draw" : "travel");
      std::cout << (!step.start && !step.penDown ? stroke + 1 : stroke) << ',' << event << ','
                << step.target.xMm << ',' << step.target.yMm << ',' << actual.xMm << ','
                << actual.yMm << ',' << errorMm << '\n';
    }
    std::cerr << std::fixed << std::setprecision(3) << "Points sur papier = " << samples
              << " | RMS (mm) = " << std::sqrt(sumSquares / samples)
              << " | maximum (mm) = " << maxMm << '\n';
  } catch (const std::exception& e) {
    std::cerr << "Erreur : " << e.what() << '\n';
    return 1;
  }
}
