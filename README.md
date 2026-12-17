# Controlador de Dron + Simulador 3D

Proyecto con dos partes:

| Carpeta | Herramienta | Descripción |
|---|---|---|
| `firmware/` | PlatformIO (Arduino Uno) | Lectura de joysticks/botones, LEDs de alerta y display LCD 16x2 I2C |
| `simulador/SimuladorDronUI/` | Processing 4 (`P3D`) | Simulador de pruebas de vuelo 3D en PC |

## Estructura

```
.
├── platformio.ini          # Config PlatformIO (apunta a firmware/, incluye LiquidCrystal_I2C)
├── wokwi.toml              # Config de simulación en Wokwi
├── diagram.json            # Diagrama del circuito para Wokwi
├── firmware/
│   ├── include/            # Headers (.h): config, controladorDron, alertas, pantalla
│   ├── src/                # main.cpp y fuentes (.cpp)
│   ├── lib/                # Librerías privadas
│   └── test/               # Tests unitarios
├── simulador/
│   └── SimuladorDronUI/
│       ├── SimuladorDronUI.pde   # bucle principal P3D, cámara 3D y HUD
│       ├── Dron.pde              # física 3D (Euler semi-implícito) y modelo del cuadricóptero
│       ├── Mapa.pde              # pista 3D, grilla, obstáculos, colisiones y alertas
│       └── Entrada.pde           # protocolo serial (Arduino/LCD) + teclado de respaldo (Modo 2)
└── docs/                   # Informe, diagramas y capturas
```

## Conexiones (Arduino UNO)

| Componente | Pin |
|---|---|
| Joystick izq. X / Y / botón | A1 / A0 / D2 |
| Joystick der. X / Y / botón | A3 / A2 / D3 |
| Display LCD 16x2 I2C (SDA / SCL) | A4 / A5 |
| LED verde / amarillo / rojo (220 Ω) | D9 / D10 / D11 |

> El firmware detecta automáticamente la dirección I2C del LCD (`0x27` o `0x3F`). Si el display no está conectado, el controlador sigue funcionando normalmente.

## Controles (Modo 2)

- **Arduino**:
  - Joystick izquierdo: altura (arriba/abajo) + giro *yaw* (izquierda/derecha)
  - Joystick derecho: avanzar/retroceder (*pitch*) + lateral (*roll*)
  - Botón izquierdo (`D2`): cambiar modo de cámara
  - Botón derecho (`D3`): reiniciar posición del dron
- **Teclado de respaldo** (cuando no hay Arduino conectado):
  - `W` / `S`: subir / bajar
  - `A` / `D`: girar izquierda / derecha
  - `Flechas`: avanzar, retroceder y mover lateralmente
  - `+` / `-`: ajustar multiplicador de velocidad
  - `Espacio`: freno / estabilización rápida
  - `C`: cambiar cámara (`Seguir`, `Orbital` con mouse, `Cenital 3D`) · rueda del mouse: zoom
  - `R`: reiniciar dron · `P`: reconectar puerto serie

## Protocolo serial (115200 baudios)

- **Arduino → PC**: `lx,ly,rx,ry,b1,b2\n` (valores de 0 a 1023, botones 0 o 1) a 50 Hz
- **PC → Arduino**: `G,altura,velocidad\n` | `Y,altura,velocidad\n` | `R,altura,velocidad\n` (actualiza LEDs y display LCD 16x2 I2C cada ~200 ms o ante cambio de alerta)

> El monitor serie y el simulador no pueden usar el puerto a la vez: cerrá uno antes de abrir el otro.
> En Linux, el usuario debe pertenecer al grupo `dialout`: `sudo usermod -aG dialout $USER`

## Uso en VS Code

Extensiones recomendadas (VS Code las sugiere al abrir la carpeta):
PlatformIO IDE, Processing, Wokwi Simulator (para simular el circuito definido en `diagram.json` y `wokwi.toml`).

Tareas (`Ctrl+Shift+P` → *Tasks: Run Task*):

- **Firmware: Compilar**
- **Firmware: Subir al Arduino**
- **Firmware: Monitor serie**
- **Simulador: Ejecutar (Processing)**
- **Simulador: Abrir en Processing IDE**

También funcionan los botones de la barra de PlatformIO y el botón ▶ de la extensión Processing al abrir el `.pde`.
