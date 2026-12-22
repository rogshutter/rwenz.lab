// SPDX-FileCopyrightText: 2026 Rodrigue GASORE
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include <Arduino.h>
#include <ESP32Servo.h>
#include "motion.h"
#if __has_include("secrets.h")
#include "secrets.h"
#include <WiFi.h>
#include <WebServer.h>
#include "page.h"
#define RWENZ_LOCAL_AP
#endif

namespace Controller {
enum Phase { IDLE, INITIALIZING, LIFT, MOVE, LOWER, DRAW, FINISH, FAULT };
static Servo motor[3];
static const int pins[] = {SHOULDER_SERVO_PIN, ELBOW_SERVO_PIN, PEN_SERVO_PIN};
static const ServoCalibration cal[] = {SHOULDER_CALIBRATION, ELBOW_CALIBRATION, PEN_CALIBRATION};
static Plot::State state;
static Plot::Battery battery;
static Plot::Segment segment;
static PointMm path[160];
static unsigned size=0, index=0, initStage=0;
static bool referenced=false, draw=false;
static Phase phase=IDLE;
static uint32_t due=0,lastSample=0;
static SemaphoreHandle_t mutex;

static void release(bool fault) {
  for (Servo& m : motor) if (m.attached()) m.detach();
  referenced=false;
  phase=fault ? FAULT : IDLE;
}
static bool pulse(unsigned joint,int us) {
  if (joint>=3 || us<SAFE_MIN_US || us>SAFE_MAX_US || battery.locked) return false;
  Servo& m=motor[joint];
  if (!m.attached()) {
    m.setPeriodHertz(50);
    m.attach(pins[joint],500,2500);
    if (!m.attached()) return false;
  }
  m.writeMicroseconds(us);
  return true;
}
static bool lift(bool up) {
  return pulse(2,up ? PEN_UP_US : PEN_DOWN_US);
}
static void stop() {
  size=0;
  if (phase==FAULT) return;
  if (!referenced) {release(false);return;}
  if (!lift(true)) {release(true);return;}
  phase=FINISH;
  due=millis()+PEN_SETTLE_MS;
}
static bool startSegment() {
  if (!segment.start(state.point,path[index])) return false;
  phase=index==0 ? MOVE : DRAW;
  return true;
}
static void advance(uint32_t now) {
  if (MONITOR_3S && now-lastSample>=50) {
    lastSample=now;
    uint32_t mv=0;
    for (int i=0;i<8;i++) mv+=analogReadMilliVolts(BATTERY_SENSE_PIN);
    battery.sample(mv/8.0f);
    if (battery.locked && phase!=FAULT) release(true);
  }
  if (phase==FAULT || phase==IDLE || int32_t(now-due)<0) return;
  due=now+STEP_PERIOD_MS;
  switch (phase) {
    case INITIALIZING:
      if (initStage==2) {referenced=true; phase=IDLE; return;}
      if (!pulse(initStage,initStage==0?state.s1:state.s2)) {release(true);return;}
      initStage++;
      due=now+400;
      return;
    case LIFT: case LOWER:
      if (!startSegment()) release(true);
      return;
    case MOVE: case DRAW:
      if (segment.tick<segment.count) {
        if (!state.move(segment.next()) || !pulse(0,state.s1) || !pulse(1,state.s2)) {
          release(true);return;
        }
        return;
      }
      if (++index>=size) {
        if (!lift(true)) { release(true);return; }
        phase=FINISH;due=now+PEN_SETTLE_MS;
      } else if (phase==MOVE && draw) {
        if (!lift(false)) {release(true);return;}
        phase=LOWER;due=now+PEN_SETTLE_MS;
      } else if (!startSegment()) release(true);
      return;
    case FINISH: phase=IDLE;return;
    default: return;
  }
}
static void task(void*) {
  for (;;) {
    if (xSemaphoreTake(mutex,portMAX_DELAY)==pdTRUE) {
      advance(millis());
      xSemaphoreGive(mutex);
    }
    vTaskDelay(pdMS_TO_TICKS(2)+1);
  }
}
static String status() {
  String s=phase==FAULT?"VERROUILLÉ":phase!=IDLE?"En mouvement":referenced?"Prêt":"Non initialisé";
  if (MONITOR_3S) {
    s+=" / ";s+=String(battery.volts,2);s+=" V";
    if (battery.volts<BATTERY_WARNING_V) s+=" / BATTERIE BASSE";
  } else s+=" / Banc 5 V";
  return s;
}
static bool number(const char*& p,float& out) {
  char* end=nullptr;
  out=strtof(p,&end);
  if (p==end || !isfinite(out) || (*end && *end!=' ')) return false;
  p=end;
  while (*p==' ') ++p;
  return true;
}
static String execute(String cmd,bool remote) {
  cmd.trim();
  if (cmd=="status") return status();
  if (cmd=="help") return "status | us n valeur | deg n angle | home | xy x y | path x y x y ... | square | stop | off";
  if (cmd=="stop") {stop();return "Arrêt demandé";}
  if (cmd=="off" && !remote && phase!=FAULT) {release(false);return "Servos libres";}
  if (phase!=IDLE) return status();
  if (MONITOR_3S && (!lastSample || battery.bad || battery.volts<BATTERY_WARNING_V))
    return "Alimentation à vérifier";
  const bool raw=cmd.startsWith("us ");
  if (!remote && (raw || cmd.startsWith("deg "))) {
    float n,x;
    const char* p=cmd.c_str()+(raw?3:4);
    if (!number(p,n)||!number(p,x)||*p||n<1||n>3||floorf(n)!=n) return "Argument invalide";
    int j=int(n)-1;
    if (raw ? (x<500||x>2500) : (x<0||x>180)) return "Hors limites";
    int value=raw?lroundf(x):lroundf(cal[j].pulseAt0DegUs+
        (cal[j].pulseAt180DegUs-cal[j].pulseAt0DegUs)*x/180);
    referenced=false;
    return pulse(j,value)?"Commande manuelle, refaire home":"Servo refusé";
  }
  if (!MECHANICS_VERIFIED) return "Étalonner puis activer MECHANICS_VERIFIED";
  draw=false;
  if (cmd=="home") {
    if (!referenced) {
      state=Plot::State();
      if (!state.move(HOME_POINT) || !lift(true)) {release(true);return "Origine refusée";}
      initStage=0;phase=INITIALIZING;due=millis()+400;
      return "Initialisation";
    }
    path[0]=HOME_POINT;size=1;
  } else {
    if (!referenced) return "Faire home";
    if (cmd=="square") {
      const PointMm sq[]={{-20,70},{20,70},{20,110},{-20,110},{-20,70}};
      memcpy(path,sq,sizeof(sq));size=5;draw=true;
    } else if (cmd.startsWith("path ") || cmd.startsWith("xy ")) {
      draw=cmd.startsWith("path ");
      const char* p=cmd.c_str()+(draw?5:3);
      size=0;
      while (*p) {
        if (size>=160 || !number(p,path[size].xMm) || !number(p,path[size].yMm))
          return "Trait invalide";
        ++size;
      }
      if (draw ? size<2 : size!=1) return "Nombre de points invalide";
    } else return "Commande inconnue";
  }
  if (!Plot::validate(state,path,size)) return "Trajet refusé";
  if (!lift(true)) {release(true);return "Levée impossible";}
  index=0;phase=LIFT;due=millis()+PEN_SETTLE_MS;
  return "Trajet accepté";
}
static String command(String text,bool remote) {
  if (xSemaphoreTake(mutex,pdMS_TO_TICKS(150))!=pdTRUE) return "Occupé";
  String result=execute(text,remote);
  xSemaphoreGive(mutex);
  return result;
}
#ifdef RWENZ_LOCAL_AP
static WebServer web(80);
static bool serving=false;
static void network() {
  if (!MECHANICS_VERIFIED || strlen(RWENZ_PASSWORD)<12 || strlen(RWENZ_PASSWORD)>63) return;
  WiFi.mode(WIFI_AP);
  if (!WiFi.softAP("Rwenz-01",RWENZ_PASSWORD,1,false,1)) return;
  const char* headers[]={"X-Rwenz"};
  web.collectHeaders(headers,1);
  web.on("/",HTTP_GET,[]{web.send_P(200,"text/html; charset=utf-8",PAGE);});
  web.on("/state",HTTP_GET,[]{web.send(200,"text/plain; charset=utf-8",command("status",true));});
  web.on("/cmd",HTTP_POST,[]{
    if (web.header("X-Rwenz")!="1" || !web.hasArg("plain") || web.arg("plain").length()>3200) {
      web.send(400,"text/plain","Requete refusee");return;
    }
    web.send(200,"text/plain; charset=utf-8",command(web.arg("plain"),true));
  });
  web.begin();
  serving=true;
  Serial.println(WiFi.softAPIP());
}
#endif
static void begin() {
  Serial.begin(115200);
  analogReadResolution(12);
  analogSetPinAttenuation(BATTERY_SENSE_PIN,ADC_11db);
  mutex=xSemaphoreCreateMutex();
  if (!mutex || xTaskCreate(task,"motion",6144,nullptr,2,nullptr)!=pdPASS) {
    Serial.println("Initialisation impossible");
    for (;;) delay(1000);
  }
  Serial.println("Rwenz 01 | help");
#ifdef RWENZ_LOCAL_AP
  network();
#endif
}
static void poll() {
  static String line;
  static bool overflow=false;
  while (Serial.available()) {
    const char ch=Serial.read();
    if (ch=='\n') {
      if (overflow) Serial.println("Commande trop longue");
      else Serial.println(command(line,false));
      line="";overflow=false;
    } else if (ch!='\r') {
      if (line.length()<3200) line+=ch; else overflow=true;
    }
  }
#ifdef RWENZ_LOCAL_AP
  if (serving) web.handleClient();
#endif
  delay(1);
}
}  // namespace Controller
