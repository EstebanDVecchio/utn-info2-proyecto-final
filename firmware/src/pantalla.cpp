#include "pantalla.h"
#include "config.h"

#include <Arduino.h>
#include <LiquidCrystal_I2C.h>
#include <Wire.h>
#include <stdio.h>

namespace {

LiquidCrystal_I2C* lcd = nullptr;
int ultimaAltura = -1;
int ultimaVelocidad = -1;
char ultimaAlerta = '\0';

bool existeDispositivoI2C(uint8_t direccion) {
  Wire.beginTransmission(direccion);
  return (Wire.endTransmission() == 0);
}

const char* textoAlerta(char alerta) {
  if (alerta == 'R') return "[COL!]";
  if (alerta == 'Y') return "[WARN]";
  return "[OK]  ";
}

}  // namespace

void inicializarPantalla() {
  Wire.begin();

  uint8_t direccion = 0;
  if (existeDispositivoI2C(LCD_DIR_PRINCIPAL)) {
    direccion = LCD_DIR_PRINCIPAL;
  } else if (existeDispositivoI2C(LCD_DIR_ALTERNATIVA)) {
    direccion = LCD_DIR_ALTERNATIVA;
  } else {
    // Si todavia no esta conectado el LCD, el firmware sigue funcionando sin bloquearse
    return;
  }

  lcd = new LiquidCrystal_I2C(direccion, LCD_COLUMNAS, LCD_FILAS);
  lcd->init();
  lcd->backlight();

  lcd->setCursor(0, 0);
  lcd->print("Dron 3D - Listo ");
  lcd->setCursor(0, 1);
  lcd->print("Esperando PC... ");
}

void actualizarPantalla(int altura, int velocidad, char alerta) {
  if (lcd == nullptr) return;

  altura = constrain(altura, 0, 999);
  velocidad = constrain(velocidad, 0, 999);

  if (altura == ultimaAltura && velocidad == ultimaVelocidad && alerta == ultimaAlerta) {
    return;
  }
  ultimaAltura = altura;
  ultimaVelocidad = velocidad;
  ultimaAlerta = alerta;

  char fila0[17];
  char fila1[17];
  snprintf(fila0, sizeof(fila0), "ALT:%3dm  %-6s", altura, textoAlerta(alerta));
  snprintf(fila1, sizeof(fila1), "VEL:%3d m/s     ", velocidad);

  lcd->setCursor(0, 0);
  lcd->print(fila0);
  lcd->setCursor(0, 1);
  lcd->print(fila1);
}
