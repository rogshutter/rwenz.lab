// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later

#include <unity.h>
#include <initializer_list>
#include "kinematics.cpp"
#include "motion.h"
void setUp() {}
void tearDown() {}
void grid() {
  Plot::State s;
  for(int x=-50;x<=50;x+=2) for(int j=0;j<=33;j++)
    TEST_ASSERT_TRUE(s.move({float(x),57.f+65.f*j/33}));
  TEST_ASSERT_FALSE(s.move({0,NAN}));
  TEST_ASSERT_FALSE(s.move({-51,57}));
  JointAngles a;
  TEST_ASSERT_FALSE(inverseKinematics(ARM,{NAN,10},a));
}
void ramp() {
  for(float len:{0.f,0.001f,1.f,40.f,100.f}) {
    Plot::Segment seg;
    PointMm p={-50,57};
    TEST_ASSERT_TRUE(seg.start(p,{len-50,57}));
    float v=0,dt=STEP_PERIOD_MS*0.001f;
    while(seg.tick<seg.count) {
      PointMm next=seg.next();
      float speed=(next.xMm-p.xMm)/dt;
      TEST_ASSERT_TRUE(speed>=0 && speed<=DRAW_SPEED_MM_S+0.001f);
      TEST_ASSERT_TRUE(fabsf(speed-v)<=ACCEL_MM_S2*dt+0.001f);
      TEST_ASSERT_TRUE(next.xMm-p.xMm<=MAX_STEP_MM);
      v=speed;p=next;
    }
    TEST_ASSERT_TRUE(v<=ACCEL_MM_S2*dt+0.001f);
    TEST_ASSERT_EQUAL_FLOAT(len-50,p.xMm);
  }
}
void preflight() {
  Plot::State s;
  PointMm p[]={{0,90},{-50,57},{50,122},{50,56}};
  TEST_ASSERT_TRUE(Plot::validate(s,p,3));
  TEST_ASSERT_FALSE(Plot::validate(s,p,4));
  TEST_ASSERT_FALSE(Plot::validate(s,p,161));
  TEST_ASSERT_FALSE(Plot::validate(s,nullptr,1));
  TEST_ASSERT_EQUAL_INT(0,s.s1);
}
void calibration() {
  Plot::Axis axis;
  int us;
  ServoCalibration c={2400,600,0};
  TEST_ASSERT_TRUE(axis.convert(90,c,1450,5,us));TEST_ASSERT_EQUAL_INT(1450,us);
  TEST_ASSERT_TRUE(axis.convert(0,c,1450,5,us)==false);
  TEST_ASSERT_FALSE(axis.convert(90,c,2500,0,us));
  Plot::Axis b;
  TEST_ASSERT_TRUE(b.convert(90,c,1450,5,us));
  TEST_ASSERT_TRUE(b.convert(99,c,1450,5,us));TEST_ASSERT_EQUAL_INT(1363,us);
  TEST_ASSERT_TRUE(b.convert(90,c,1450,5,us));TEST_ASSERT_EQUAL_INT(1450,us);
}
void battery() {
  Plot::Battery b;
  b.sample(2200);TEST_ASSERT_FLOAT_WITHIN(0.001,12.2,b.volts);
  b.sample(0);b.sample(0);TEST_ASSERT_FALSE(b.locked);
  b.sample(2200);TEST_ASSERT_EQUAL_UINT(0,b.bad);
  b.sample(2400);b.sample(2400);b.sample(2400);b.sample(2200);
  TEST_ASSERT_TRUE(b.locked);
  Plot::Battery low;
  for(int i=0;i<3;++i)low.sample(1700);
  TEST_ASSERT_TRUE(low.locked);
}
int main() {
  UNITY_BEGIN();
  RUN_TEST(grid);RUN_TEST(ramp);RUN_TEST(preflight);RUN_TEST(calibration);RUN_TEST(battery);
  return UNITY_END();
}
