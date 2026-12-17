// Entrada.pde
// Unificación de entradas: lectura por puerto serie (Arduino) y teclado de respaldo.
// Mapeo Modo 2 de dron:
//   Joystick izquierdo: ly = altura (throttle), lx = giro (yaw)
//   Joystick derecho:   ry = adelante/atrás (pitch), rx = lateral (roll)
//   Potenciómetro:      factor de velocidad máxima
//   Botón 1 (b1):       cambiar modo de cámara
//   Botón 2 (b2):       reiniciar posición del dron

import processing.serial.*;

class Entrada {
  Serial puerto;
  String nombrePuerto = "Sin conectar (Teclado)";
  String ultimaTrama = "-";
  boolean conectado = false;
  int ultimoPaqueteMs = -10000;
  final int TIMEOUT_SERIAL_MS = 1200;

  // Valores crudos de Arduino (0..1023 y 0/1)
  int lx = 512, ly = 512, rx = 512, ry = 512;
  int b1 = 0, b2 = 0;
  int b1Anterior = 0, b2Anterior = 0;

  // Salidas normalizadas en [-1, 1]
  float throttle = 0;          // +1 subir, -1 bajar
  float yaw = 0;               // +1 derecha, -1 izquierda
  float pitch = 0;             // +1 adelante, -1 atrás
  float roll = 0;              // +1 derecha, -1 izquierda
  float factorVelocidad = 1.0; // ajustable con +/- en teclado

  // Eventos de flanco ascendente (un solo frame)
  boolean eventoCamara = false;
  boolean eventoReset = false;
  boolean frenoActivo = false;

  // Telemetria enviada al Arduino (LEDs + LCD 16x2 I2C)
  char ledActual = 'G';
  int ultimoEnvioTelemetriaMs = 0;

  // Estado del teclado de respaldo
  boolean teclaW, teclaS, teclaA, teclaD;
  boolean teclaArriba, teclaAbajo, teclaIzq, teclaDer;
  boolean teclaEspacio;

  final float ZONA_MUERTA = 0.08;

  Entrada(PApplet app) {
    conectarSerial(app);
  }

  void conectarSerial(PApplet app) {
    if (puerto != null) {
      try {
        puerto.stop();
      } catch (Exception e) {
      }
      puerto = null;
    }
    conectado = false;
    nombrePuerto = "Sin conectar (Teclado)";

    String[] puertos = Serial.list();
    if (puertos == null || puertos.length == 0) {
      return;
    }

    String candidato = puertos[0];
    for (String p : puertos) {
      if (p.contains("ttyACM") || p.contains("ttyUSB") || p.contains("COM")) {
        candidato = p;
        break;
      }
    }

    try {
      puerto = new Serial(app, candidato, 115200);
      puerto.clear();
      nombrePuerto = candidato;
      conectado = true;
    } catch (Exception e) {
      nombrePuerto = "Error en " + candidato + " (Teclado)";
      puerto = null;
      conectado = false;
    }
  }

  boolean usandoSerial() {
    return conectado && puerto != null && (millis() - ultimoPaqueteMs) < TIMEOUT_SERIAL_MS;
  }

  void actualizar() {
    leerSerial();

    eventoCamara = false;
    eventoReset = false;
    frenoActivo = teclaEspacio;

    if (usandoSerial()) {
      // Modo 2 desde Arduino (ambos joysticks con la misma orientacion en protoboard):
      // Joy Izq: ly = yaw, lx = throttle
      yaw = aplicarZonaMuerta(map(ly, 0, 1023, -1.0, 1.0));
      throttle = aplicarZonaMuerta(map(lx, 0, 1023, -1.0, 1.0));

      // Joy Der: ry = roll (lateral), rx = pitch (adelante/atras)
      roll = aplicarZonaMuerta(map(ry, 0, 1023, -1.0, 1.0));
      pitch = aplicarZonaMuerta(map(rx, 0, 1023, -1.0, 1.0));

      // Detectar flancos de los botones del Arduino
      if (b1 == 1 && b1Anterior == 0) {
        eventoCamara = true;
      }
      if (b2 == 1 && b2Anterior == 0) {
        eventoReset = true;
      }
      b1Anterior = b1;
      b2Anterior = b2;
    } else {
      // Teclado de respaldo en Modo 2:
      // W/S = throttle, A/D = yaw, Flechas = pitch/roll
      throttle = (teclaW ? 1.0 : 0.0) - (teclaS ? 1.0 : 0.0);
      yaw = (teclaD ? 1.0 : 0.0) - (teclaA ? 1.0 : 0.0);
      pitch = (teclaArriba ? 1.0 : 0.0) - (teclaAbajo ? 1.0 : 0.0);
      roll = (teclaDer ? 1.0 : 0.0) - (teclaIzq ? 1.0 : 0.0);

      // Reflejar valores simulados para el HUD de joysticks
      lx = int(map(yaw, -1, 1, 0, 1023));
      ly = int(map(throttle, 1, -1, 0, 1023));
      rx = int(map(roll, -1, 1, 0, 1023));
      ry = int(map(pitch, 1, -1, 0, 1023));
    }
  }

  float aplicarZonaMuerta(float v) {
    if (abs(v) < ZONA_MUERTA) return 0.0;
    float signo = v >= 0 ? 1.0 : -1.0;
    return signo * (abs(v) - ZONA_MUERTA) / (1.0 - ZONA_MUERTA);
  }

  void leerSerial() {
    if (puerto == null) return;
    while (puerto.available() > 0) {
      String linea = puerto.readStringUntil('\n');
      if (linea == null) break;
      linea = trim(linea);
      if (linea.length() == 0) continue;

      String[] partes = split(linea, ',');
      if (partes.length == 6 || partes.length == 7) {
        try {
          lx = constrain(int(partes[0]), 0, 1023);
          ly = constrain(int(partes[1]), 0, 1023);
          rx = constrain(int(partes[2]), 0, 1023);
          ry = constrain(int(partes[3]), 0, 1023);
          int idxBotones = (partes.length == 6) ? 4 : 5;
          b1 = int(partes[idxBotones]) != 0 ? 1 : 0;
          b2 = int(partes[idxBotones + 1]) != 0 ? 1 : 0;
          ultimaTrama = linea;
          ultimoPaqueteMs = millis();
        } catch (Exception e) {
          // Ignorar trama incompleta al iniciar
        }
      }
    }
  }

  void enviarTelemetria(char nuevoLed, float altura, float velocidad) {
    if (nuevoLed != 'G' && nuevoLed != 'Y' && nuevoLed != 'R') return;
    int ahora = millis();
    if (nuevoLed != ledActual || (ahora - ultimoEnvioTelemetriaMs) >= 200) {
      ledActual = nuevoLed;
      ultimoEnvioTelemetriaMs = ahora;
      if (puerto != null && conectado) {
        try {
          int altInt = max(0, round(altura));
          int velInt = max(0, round(velocidad));
          puerto.write(ledActual + "," + altInt + "," + velInt + "\n");
        } catch (Exception e) {
          conectado = false;
        }
      }
    }
  }

  void manejarTeclaPresionada(char k, int kc) {
    char c = Character.toLowerCase(k);
    if (c == 'w') teclaW = true;
    if (c == 's') teclaS = true;
    if (c == 'a') teclaA = true;
    if (c == 'd') teclaD = true;
    if (k == ' ') teclaEspacio = true;

    if (k == CODED) {
      if (kc == UP) teclaArriba = true;
      if (kc == DOWN) teclaAbajo = true;
      if (kc == LEFT) teclaIzq = true;
      if (kc == RIGHT) teclaDer = true;
    }

    if (c == '+' || c == '=') {
      factorVelocidad = constrain(factorVelocidad + 0.15, 0.4, 2.0);
    } else if (c == '-') {
      factorVelocidad = constrain(factorVelocidad - 0.15, 0.4, 2.0);
    }
  }

  void manejarTeclaSoltada(char k, int kc) {
    char c = Character.toLowerCase(k);
    if (c == 'w') teclaW = false;
    if (c == 's') teclaS = false;
    if (c == 'a') teclaA = false;
    if (c == 'd') teclaD = false;
    if (k == ' ') teclaEspacio = false;

    if (k == CODED) {
      if (kc == UP) teclaArriba = false;
      if (kc == DOWN) teclaAbajo = false;
      if (kc == LEFT) teclaIzq = false;
      if (kc == RIGHT) teclaDer = false;
    }
  }
}
