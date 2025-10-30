// === Processing → OSC: envia graves/medios/agudos ===
// Requiere: Sound (incluida) + oscP5 (Contrib Manager)

import processing.sound.*;
import oscP5.*;
import netP5.*;

AudioIn mic;
FFT fft;

int BANDS = 512;
float sampleRate = 44100;

// Rango de frecuencias (Hz)
float BASS_LO = 20,   BASS_HI = 150;
float MID_LO  = 150,  MID_HI  = 2000;
float TRE_LO  = 2000, TRE_HI  = 8000;

// OSC
OscP5 oscP5;
NetAddress dest;
String OSC_ADDR = "/uv/eq";
String OSC_ADDR_DOM = "/uv/dominant";
String BRIDGE_HOST = "127.0.0.1"; // cambia si el bridge está en otra máquina
int    BRIDGE_OSC_PORT = 8000;    // debe coincidir con bridge.js

// Suavizado
float sBass = 0, sMid = 0, sTre = 0;
float SMOOTH = 0.3; // 0 = sin suavizado, 1 = muy lento

void setup() {
  size(600, 200);
  mic = new AudioIn(this, 0);
  mic.start();
  fft = new FFT(this, BANDS);
  fft.input(mic);

  oscP5 = new OscP5(this, 0); // no recibimos; solo enviamos
  dest = new NetAddress(BRIDGE_HOST, BRIDGE_OSC_PORT);

  textFont(createFont("Arial", 14));
  fill(255);
}

void draw() {
  background(0);
  fft.analyze();

  float bass = bandEnergy(BASS_LO, BASS_HI);
  float mid  = bandEnergy(MID_LO,  MID_HI);
  float tre  = bandEnergy(TRE_LO,  TRE_HI);

  // Normalización sencilla (clamp a 0..1)
  bass = constrain(bass, 0, 1);
  mid  = constrain(mid,  0, 1);
  tre  = constrain(tre,  0, 1);

  // Suavizado
  sBass = lerp(sBass, bass, 1.0 - SMOOTH);
  sMid  = lerp(sMid,  mid,  1.0 - SMOOTH);
  sTre  = lerp(sTre,  tre,  1.0 - SMOOTH);

  // Enviar OSC: /uv/eq [bass, mid, tre]
  OscMessage m = new OscMessage(OSC_ADDR);
  m.add(sBass);
  m.add(sMid);
  m.add(sTre);
  oscP5.send(m, dest);

  // Dominante: 0=bass, 1=mid, 2=tre
  int dom = 0;
  float maxv = sBass;
  if (sMid > maxv) { maxv = sMid; dom = 1; }
  if (sTre > maxv) { maxv = sTre; dom = 2; }
  OscMessage d = new OscMessage(OSC_ADDR_DOM);
  d.add(dom);
  d.add(maxv);
  oscP5.send(d, dest);

  // Debug visual
  text("bass: " + nf(sBass,1,3) + "   mid: " + nf(sMid,1,3) + "   tre: " + nf(sTre,1,3), 10, 30);
}

// Suma de energía de bins entre fLo..fHi, con pequeña ganancia log.
float bandEnergy(float fLo, float fHi) {
  int iLo = freqToBin(fLo);
  int iHi = freqToBin(fHi);
  iLo = constrain(iLo, 0, BANDS-1);
  iHi = constrain(iHi, 0, BANDS-1);
  float sum = 0;
  for (int i = iLo; i <= iHi; i++) sum += fft.spectrum[i];
  // Escala aproximada para obtener 0..1 (ajusta si hace falta)
  return sum * 8.0;
}

int freqToBin(float f) {
  // bins cubren 0..sampleRate/2
  return round(f * BANDS / (sampleRate/2.0));
}
