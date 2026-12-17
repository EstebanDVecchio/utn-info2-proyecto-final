#include "alertas.h"
#include "config.h"
#include "pantalla.h"

#include <Arduino.h>
#include <stdlib.h>
#include <string.h>

namespace {

constexpr size_t MAX_LINEA = 32;
char bufferLinea[MAX_LINEA];
size_t indiceLinea = 0;

void establecerLeds(bool verde, bool amarillo, bool rojo) {
  digitalWrite(PIN_LED_VERDE, verde ? HIGH : LOW);
  digitalWrite(PIN_LED_AMARILLO, amarillo ? HIGH : LOW);
  digitalWrite(PIN_LED_ROJO, rojo ? HIGH : LOW);
}

void procesarLineaRecibida(const char* linea) {
  if (linea[0] == '\0') return;

  char comando = linea[0];
  aplicarAlerta(comando);

  // Formato completo desde Processing: "G,altura,velocidad"
  const char* coma1 = strchr(linea, ',');
  if (coma1 != nullptr) {
    const char* coma2 = strchr(coma1 + 1, ',');
    if (coma2 != nullptr) {
      int altura = atoi(coma1 + 1);
      int velocidad = atoi(coma2 + 1);
      actualizarPantalla(altura, velocidad, comando);
    }
  }
}

}  // namespace

void inicializarAlertas() {
  pinMode(PIN_LED_VERDE, OUTPUT);
  pinMode(PIN_LED_AMARILLO, OUTPUT);
  pinMode(PIN_LED_ROJO, OUTPUT);
  establecerLeds(false, false, false);
}

void aplicarAlerta(char comando) {
  switch (comando) {
    case 'G':
      establecerLeds(true, false, false);
      break;
    case 'Y':
      establecerLeds(false, true, false);
      break;
    case 'R':
      establecerLeds(false, false, true);
      break;
    default:
      break;
  }
}

void procesarAlertasSerial() {
  while (Serial.available() > 0) {
    char c = static_cast<char>(Serial.read());

    if (c == '\r') continue;

    if (c == '\n') {
      bufferLinea[indiceLinea] = '\0';
      procesarLineaRecibida(bufferLinea);
      indiceLinea = 0;
    } else if (indiceLinea < MAX_LINEA - 1) {
      bufferLinea[indiceLinea++] = c;
    }
  }
}
