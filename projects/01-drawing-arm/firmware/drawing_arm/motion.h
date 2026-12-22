// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once
#include <cmath>
#include "config.h"

namespace Plot {
inline bool inside(PointMm p) {
  return std::isfinite(p.xMm) && std::isfinite(p.yMm) &&
         fabsf(p.xMm) <= 50 && p.yMm >= 57 && p.yMm <= 122;
}

struct Axis {
  float previous = 0;
  int direction = 0;
  float offset = 0;
  bool known = false;

  bool convert(float angle, ServoCalibration cal, int mid, float trim, int& us) {
    const float a = angle + cal.mountingOffsetDeg;
    const float lo = cal.pulseAt0DegUs, hi = cal.pulseAt180DegUs;
    const float m = mid ? mid : (lo + hi) * 0.5f;
    if (!std::isfinite(a) || a < 0 || a > 180 || (m-lo)*(hi-m) <= 0 ||
        !std::isfinite(trim) || trim < 0 || trim > 30 ||
        fminf(lo,hi) < SAFE_MIN_US || fmaxf(lo,hi) > SAFE_MAX_US) return false;
    const float nominal = a < 90 ? lo + (m-lo)*a/90 : m + (hi-m)*(a-90)/90;
    // Seuil cumulé contre le bruit numérique au voisinage d'un extremum.
    if (!known || fabsf(nominal-previous) >= 0.5f) {
      if (known) direction = nominal > previous ? 1 : -1;
      previous = nominal;
      known = true;
    }
    // Limiter le changement de correction à 2 µs par période.
    offset += fmaxf(-2, fminf(2, direction*trim-offset));
    const float value = nominal + offset;
    if (value < fminf(lo,hi) || value > fmaxf(lo,hi)) return false;
    us = lroundf(value);
    return true;
  }
};

struct State {
  Axis shoulder, elbow;
  PointMm point = HOME_POINT;
  int s1 = 0, s2 = 0;
  bool move(PointMm p) {
    JointAngles angles;
    if (!inside(p) || !inverseKinematics(ARM,p,angles)) return false;
    Axis a = shoulder, b = elbow;
    int x, y;
    if (!a.convert(angles.shoulderDeg,SHOULDER_CALIBRATION,SHOULDER_MID_US,SHOULDER_TRIM_US,x) ||
        !b.convert(angles.elbowDeg,ELBOW_CALIBRATION,ELBOW_MID_US,ELBOW_TRIM_US,y)) return false;
    shoulder=a; elbow=b; s1=x; s2=y; point=p;
    return true;
  }
};

// Profil de vitesse trapézoïdal, triangulaire sur les traits courts.
// On termine un segment au repos pour ne pas arrondir un angle vif.
struct Segment {
  PointMm from, to;
  float length, ramp, total;
  unsigned count, tick;
  bool start(PointMm p, PointMm q) {
    if (!inside(p) || !inside(q) || DRAW_SPEED_MM_S<=0 || ACCEL_MM_S2<=0 ||
        STEP_PERIOD_MS==0 || MAX_STEP_MM<=0) return false;
    from=p; to=q; tick=0;
    length=hypotf(q.xMm-p.xMm,q.yMm-p.yMm);
    float speed = fminf(DRAW_SPEED_MM_S,1000*MAX_STEP_MM/STEP_PERIOD_MS);
    ramp=fminf(speed/ACCEL_MM_S2,sqrtf(length/ACCEL_MM_S2));
    total=length>0 ? ramp+length/(ACCEL_MM_S2*ramp) : 0;
    count=static_cast<unsigned>(ceilf(total*1000/STEP_PERIOD_MS));
    return true;
  }
  PointMm next() {
    if (++tick>=count) return to;
    const float t = total*tick/count;
    float d;
    if (t<ramp) d=0.5f*ACCEL_MM_S2*t*t;
    else if (t>total-ramp) d=length-0.5f*ACCEL_MM_S2*(total-t)*(total-t);
    else d=ACCEL_MM_S2*ramp*(t-ramp/2);
    const float k=fminf(1,fmaxf(0,d/length));
    return {from.xMm+(to.xMm-from.xMm)*k,from.yMm+(to.yMm-from.yMm)*k};
  }
};

inline bool validate(State state, const PointMm* points, unsigned count) {
  if (!points || !count || count>160) return false;
  for (unsigned i=0;i<count;i++) {
    Segment seg;
    if (!seg.start(state.point,points[i])) return false;
    while (seg.tick<seg.count) if (!state.move(seg.next())) return false;
  }
  return true;
}

struct Battery {
  unsigned bad=0;
  bool locked=false;
  float volts=0;
  void sample(float mv) {
    volts=mv*0.001f*ADC_GAIN*(DIVIDER_R1_OHM+DIVIDER_R2_OHM)/DIVIDER_R2_OHM;
    if (!std::isfinite(volts) || volts<BATTERY_CUTOFF_V || volts>12.9f) {
      if (bad<3) ++bad;
      if (bad>=3) locked=true;
    } else bad=0;
  }
};
}  // namespace Plot
