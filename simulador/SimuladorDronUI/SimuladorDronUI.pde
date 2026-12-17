// SimuladorDronUI.pde
// Simulador 3D de pruebas de vuelo (Processing P3D + Arduino).
// Incluye el bucle principal, la camara 3D y el HUD en pantalla.

Entrada entrada;
Dron dron;
Mapa mapa;
Camara camara;
HUD hud;

int ultimoMs = 0;
char alertaActual = 'G';

void setup() {
  size(1100, 680, P3D);
  surface.setTitle("Simulador Dron 3D - Pruebas de Vuelo");
  surface.setResizable(true);

  entrada = new Entrada(this);
  dron = new Dron();
  mapa = new Mapa();
  camara = new Camara();
  hud = new HUD();

  ultimoMs = millis();
}

void draw() {
  int ahora = millis();
  float dt = constrain((ahora - ultimoMs) / 1000.0, 0.001, 0.05);
  ultimoMs = ahora;

  // Entradas (Arduino serial o teclado)
  entrada.actualizar();
  if (entrada.eventoCamara) camara.siguienteModo();
  if (entrada.eventoReset) dron.reiniciar();

  // Fisica 3D y colisiones
  dron.actualizar(dt, entrada);
  mapa.verificarColisiones(dron);
  alertaActual = mapa.evaluarAlerta(dron);
  entrada.enviarTelemetria(alertaActual, dron.pos.y, dron.vel.mag());

  // Escena 3D
  background(36, 40, 46);
  camara.aplicar(dron, dt);

  ambientLight(125, 128, 132);
  directionalLight(210, 210, 205, -0.4, 0.85, -0.35);

  mapa.dibujar(dron);
  dron.dibujar(alertaActual);

  // HUD 2D
  hud.dibujar(dron, entrada, camara, mapa, alertaActual);
}

void keyPressed() {
  entrada.manejarTeclaPresionada(key, keyCode);

  char c = Character.toLowerCase(key);
  if (c == 'c') camara.siguienteModo();
  else if (c == 'r') dron.reiniciar();
  else if (c == 'p') entrada.conectarSerial(this);
}

void keyReleased() {
  entrada.manejarTeclaSoltada(key, keyCode);
}

void mouseDragged() {
  camara.arrastrar(mouseX - pmouseX, mouseY - pmouseY);
}

void mouseWheel(MouseEvent event) {
  camara.ajustarZoom(event.getCount());
}

// ============================================================================
// Camara 3D (Seguir, Orbital con mouse y Cenital)
// ============================================================================

final int CAM_SEGUIR = 0;
final int CAM_ORBITAL = 1;
final int CAM_CENITAL = 2;

class Camara {
  int modo = CAM_SEGUIR;
  float distancia = 145.0;
  float orbitaYaw = 0.0;
  float orbitaPitch = radians(30);

  PVector posActual = new PVector(0, -90, 170);
  PVector objActual = new PVector(0, -30, 0);
  boolean lista = false;

  String nombreModo() {
    if (modo == CAM_SEGUIR) return "Seguir (3ra persona)";
    if (modo == CAM_ORBITAL) return "Orbital (arrastrar mouse)";
    return "Cenital 3D";
  }

  void siguienteModo() {
    modo = (modo + 1) % 3;
  }

  void ajustarZoom(float delta) {
    distancia = constrain(distancia + delta * 14.0, 60.0, 400.0);
  }

  void arrastrar(float dx, float dy) {
    if (modo == CAM_ORBITAL) {
      orbitaYaw += dx * 0.008;
      orbitaPitch = constrain(orbitaPitch + dy * 0.006, radians(10), radians(80));
    }
  }

  void aplicar(Dron d, float dt) {
    perspective(radians(58), float(width) / float(height), 1.0, 3000.0);

    PVector posDeseada;
    PVector objDeseado;

    if (modo == CAM_CENITAL) {
      float alto = max(210, distancia * 2.1);
      posDeseada = new PVector(d.pos.x, -(d.pos.y + alto), d.pos.z + 25);
      objDeseado = new PVector(d.pos.x, -d.pos.y, d.pos.z);
    } else if (modo == CAM_ORBITAL) {
      float h = cos(orbitaPitch) * distancia;
      float v = sin(orbitaPitch) * distancia;
      posDeseada = new PVector(
        d.pos.x + sin(orbitaYaw) * h,
        -(d.pos.y + v),
        d.pos.z + cos(orbitaYaw) * h
      );
      objDeseado = new PVector(d.pos.x, -d.pos.y, d.pos.z);
    } else {
      PVector frente = d.adelante();
      posDeseada = new PVector(
        d.pos.x - frente.x * distancia,
        -(d.pos.y + distancia * 0.42),
        d.pos.z - frente.z * distancia
      );
      objDeseado = new PVector(
        d.pos.x + frente.x * 30,
        -(d.pos.y + 8),
        d.pos.z + frente.z * 30
      );
    }

    posDeseada.y = min(posDeseada.y, -8.0);

    if (!lista) {
      posActual.set(posDeseada);
      objActual.set(objDeseado);
      lista = true;
    } else {
      posActual.lerp(posDeseada, min(1.0, dt * 6.5));
      objActual.lerp(objDeseado, min(1.0, dt * 9.0));
    }

    camera(
      posActual.x, posActual.y, posActual.z,
      objActual.x, objActual.y, objActual.z,
      0, 1, 0
    );
  }
}

// ============================================================================
// HUD 2D sobre la escena 3D
// ============================================================================

class HUD {
  void dibujar(Dron dron, Entrada entrada, Camara camara, Mapa mapa, char alerta) {
    hint(DISABLE_DEPTH_TEST);
    noLights();
    camera();
    perspective();

    pushStyle();
    dibujarTelemetria(dron, camara);
    dibujarControlesYEstado(entrada, mapa, alerta);
    dibujarBarraInferior();
    popStyle();

    hint(ENABLE_DEPTH_TEST);
  }

  void dibujarTelemetria(Dron dron, Camara camara) {
    noStroke();
    fill(18, 20, 24, 185);
    rect(14, 14, 275, 134);
    stroke(90);
    noFill();
    rect(14, 14, 275, 134);

    fill(235);
    textAlign(LEFT, TOP);
    textSize(13);
    text("PRUEBA DE VUELO 3D", 24, 22);

    textSize(12);
    fill(210);
    float yawDeg = (degrees(dron.yaw) % 360 + 360) % 360;
    text("Pos:  X=" + nf(dron.pos.x, 1, 1) + "  Y=" + nf(dron.pos.y, 1, 1) + "  Z=" + nf(dron.pos.z, 1, 1) + " m", 24, 46);
    text("Vel:  " + nf(dron.vel.mag(), 1, 1) + " m/s   |   Rumbo: " + nf(yawDeg, 1, 0) + "°", 24, 66);
    text("Integrador: Euler semi-implicito", 24, 86);
    text("Camara [C]: " + camara.nombreModo(), 24, 106);
    fill(155);
    text("FPS: " + nf(frameRate, 1, 0), 24, 126);
  }

  void dibujarControlesYEstado(Entrada entrada, Mapa mapa, char alerta) {
    float w = 250;
    float h = 152;
    float x = width - w - 14;
    float y = 14;

    noStroke();
    fill(18, 20, 24, 185);
    rect(x, y, w, h);
    stroke(90);
    noFill();
    rect(x, y, w, h);

    textAlign(LEFT, TOP);
    textSize(12);
    fill(220);
    String fuente = entrada.usandoSerial() ? "Serial (" + entrada.nombrePuerto + ")" : "Teclado";
    text("Entrada: " + fuente, x + 12, y + 10);

    color cAlerta = colorDeAlerta(alerta);
    String estado = (alerta == 'R') ? "LED R - Colision / Muy cerca"
                  : (alerta == 'Y') ? "LED Y - Precaucion"
                                    : "LED G - Normal";
    noStroke();
    fill(cAlerta);
    rect(x + 12, y + 32, 11, 11);
    fill(230);
    text(estado, x + 30, y + 30);

    fill(170);
    text("Dist. obstaculo: " + nf(max(0, mapa.distMinima), 1, 1) + " m  |  Vel: " + nf(entrada.factorVelocidad, 1, 1) + "x", x + 12, y + 48);

    dibujarStick(x + 42, y + 72, 58, entrada.yaw, entrada.throttle, "IZQ");
    dibujarStick(x + 148, y + 72, 58, entrada.roll, entrada.pitch, "DER");
  }

  void dibujarStick(float x, float y, float tam, float ex, float ey, String nombre) {
    stroke(95);
    noFill();
    rect(x, y, tam, tam);

    stroke(60);
    line(x + tam * 0.5, y, x + tam * 0.5, y + tam);
    line(x, y + tam * 0.5, x + tam, y + tam * 0.5);

    float px = x + tam * 0.5 + ex * (tam * 0.42);
    float py = y + tam * 0.5 - ey * (tam * 0.42);
    noStroke();
    fill(235, 185, 55);
    ellipse(px, py, 9, 9);

    fill(185);
    textAlign(CENTER, TOP);
    textSize(10);
    text(nombre, x + tam * 0.5, y + tam + 5);
  }

  void dibujarBarraInferior() {
    noStroke();
    fill(18, 20, 24, 175);
    rect(0, height - 28, width, 28);

    fill(205);
    textAlign(LEFT, CENTER);
    textSize(12);
    text("W/S: Altura  |  A/D: Giro  |  Flechas: Mover  |  +/-: Vel  |  Espacio: Freno  |  C/Btn1: Camara  |  R/Btn2: Reset  |  P: Serial", 14, height - 14);
  }

  color colorDeAlerta(char alerta) {
    if (alerta == 'R') return color(225, 65, 60);
    if (alerta == 'Y') return color(235, 190, 50);
    return color(65, 205, 105);
  }
}
