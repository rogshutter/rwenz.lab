// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later

#include "../firmware/drawing_arm/motion.h"
#include <cstdio>
#include <cstdlib>

// Comparaison reproductible à cadence identique, sans dynamique de moteur.
// Pour les paramètres nominaux (conversion linéaire, compensation nulle).
static float decode(int us, ServoCalibration cal) {
  return 180.f*(us-cal.pulseAt0DegUs)/(cal.pulseAt180DegUs-cal.pulseAt0DegUs)-cal.mountingOffsetDeg;
}
static void compare(PointMm a,PointMm b) {
  Plot::State start,end;
  Plot::Segment seg;
  if (!seg.start(a,b)||!start.move(a)||!end.move(b)||seg.length==0) std::exit(1);
  auto state=start;
  float peak[2]={},square[2]={};
  int jump[2]={},last[2][2]={{start.s1,start.s2},{start.s1,start.s2}};
  for (unsigned i=0;i<=seg.count;i++) {
    if(i && !state.move(seg.next())) std::exit(1);
    float k=hypotf(state.point.xMm-a.xMm,state.point.yMm-a.yMm)/seg.length;
    for (int j=0;j<2;j++) {
      int u=j?state.s1:lroundf(start.s1+k*(end.s1-start.s1));
      int v=j?state.s2:lroundf(start.s2+k*(end.s2-start.s2));
      PointMm p=forwardKinematics(ARM,{decode(u,SHOULDER_CALIBRATION),decode(v,ELBOW_CALIBRATION)});
      float e=fabsf((p.xMm-a.xMm)*(b.yMm-a.yMm)-(p.yMm-a.yMm)*(b.xMm-a.xMm))/seg.length;
      peak[j]=fmaxf(peak[j],e);square[j]+=e*e;
      jump[j]=fmaxf(jump[j],fmaxf(abs(last[j][0]-u),abs(last[j][1]-v)));
      last[j][0]=u;last[j][1]=v;
      printf("%g,%g,%g,%g,%u,%d,%.6f,%.6f,%.6f\n",a.xMm,a.yMm,b.xMm,b.yMm,i,j,p.xMm,p.yMm,e);
    }
  }
  for(int j=0;j<2;j++) fprintf(stderr,"%g,%g -> %g,%g %s N=%u max=%.4f rms=%.4f jump=%d\n",
    a.xMm,a.yMm,b.xMm,b.yMm,j?"XY":"PWM",seg.count+1,peak[j],sqrtf(square[j]/(seg.count+1)),jump[j]);
}
int main() {
  if(SHOULDER_MID_US || ELBOW_MID_US || SHOULDER_TRIM_US || ELBOW_TRIM_US) return 2;
  puts("x0,y0,x1,y1,tick,xy_mode,x,y,normal_error_mm");
  PointMm sq[]={{-20,70},{20,70},{20,110},{-20,110},{-20,70}};
  for(int i=0;i<4;i++)compare(sq[i],sq[i+1]);
  compare({-50,57},{50,57});
  compare({-50,57},{50,122});
}
