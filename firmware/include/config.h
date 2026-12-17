#ifndef CONFIG_H
#define CONFIG_H

#include <Arduino.h>

constexpr unsigned long BAUDIOS = 115200;
constexpr unsigned long PERIODO_ENVIO_MS = 20;  // 50 Hz

// Ejes X/Y intercambiados por orientación física de los módulos en protoboard
constexpr uint8_t PIN_JOY_IZQ_X = A1;
constexpr uint8_t PIN_JOY_IZQ_Y = A0;
constexpr uint8_t PIN_JOY_DER_X = A3;
constexpr uint8_t PIN_JOY_DER_Y = A2;

// A4 (SDA) y A5 (SCL) quedan libres para el display LCD 16x2 I2C
constexpr uint8_t LCD_COLUMNAS = 16;
constexpr uint8_t LCD_FILAS = 2;
constexpr uint8_t LCD_DIR_PRINCIPAL = 0x27;
constexpr uint8_t LCD_DIR_ALTERNATIVA = 0x3F;

constexpr uint8_t PIN_BTN_IZQ = 2;
constexpr uint8_t PIN_BTN_DER = 3;

constexpr uint8_t PIN_LED_VERDE = 9;
constexpr uint8_t PIN_LED_AMARILLO = 10;
constexpr uint8_t PIN_LED_ROJO = 11;

#endif
