#ifndef CONTROLADOR_DRON_H
#define CONTROLADOR_DRON_H

#include <stdint.h>

struct EstadoControles {
  int lx;
  int ly;
  int rx;
  int ry;
  uint8_t b1;
  uint8_t b2;
};

void inicializarControles();
EstadoControles leerControles();

// Formato: lx,ly,rx,ry,b1,b2\n
void enviarControlesSerial(const EstadoControles& estado);

#endif
