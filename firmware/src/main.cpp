#include <Arduino.h>

#include "alertas.h"
#include "config.h"
#include "controladorDron.h"
#include "pantalla.h"

namespace {
unsigned long ultimoEnvioMs = 0;
}

void setup() {
  Serial.begin(BAUDIOS);
  inicializarControles();
  inicializarAlertas();
  inicializarPantalla();
}

void loop() {
  procesarAlertasSerial();

  const unsigned long ahoraMs = millis();
  if (ahoraMs - ultimoEnvioMs >= PERIODO_ENVIO_MS) {
    ultimoEnvioMs = ahoraMs;
    const EstadoControles estado = leerControles();
    enviarControlesSerial(estado);
  }
}
