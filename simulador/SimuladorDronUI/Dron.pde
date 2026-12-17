// Dron.pde
// Estado fisico 3D y dibujo simple de cuadricoptero.
// Convencion: pos.y es altura hacia arriba (suelo en y = 0).

class Dron {
  PVector pos;
  PVector vel;
  float yaw = 0;
  float velYaw = 0;

  // Inclinacion visual del cuerpo
  float pitchVis = 0;
  float rollVis = 0;
  float angHelices = 0;

  // Parametros fisicos
  float masa = 1.2;
  float fuerzaHoriz = 250.0;
  float fuerzaVert = 210.0;
  float arrastreHoriz = 2.2;
  float arrastreVert = 2.6;
  float acelYaw = 8.0;
  float arrastreYaw = 4.2;

  float radio = 16.0;
  float alturaCaja = 10.0;

  boolean enColision = false;

  // Rastro simple de la trayectoria
  ArrayList<PVector> estela = new ArrayList<PVector>();
  int maxEstela = 60;
  float timerEstela = 0;

  Dron() {
    reiniciar();
  }

  void reiniciar() {
    pos = new PVector(0, 30, 0);
    vel = new PVector(0, 0, 0);
    yaw = 0;
    velYaw = 0;
    pitchVis = 0;
    rollVis = 0;
    enColision = false;
    estela.clear();
  }

  PVector adelante() {
    return new PVector(sin(yaw), 0, -cos(yaw));
  }

  PVector derecha() {
    return new PVector(cos(yaw), 0, sin(yaw));
  }

  PVector calcularAceleracion(Entrada e) {
    PVector f = new PVector(0, 0, 0);

    if (!e.frenoActivo) {
      f.add(PVector.mult(adelante(), e.pitch * fuerzaHoriz * e.factorVelocidad));
      f.add(PVector.mult(derecha(), e.roll * fuerzaHoriz * e.factorVelocidad));
      f.y += e.throttle * fuerzaVert * e.factorVelocidad;
    }

    float kH = e.frenoActivo ? arrastreHoriz * 3.5 : arrastreHoriz;
    float kV = e.frenoActivo ? arrastreVert * 3.5 : arrastreVert;

    f.x -= vel.x * kH * masa;
    f.y -= vel.y * kV * masa;
    f.z -= vel.z * kH * masa;

    return PVector.div(f, masa);
  }

  float calcularAceleracionYaw(Entrada e) {
    float torque = e.frenoActivo ? 0 : e.yaw * acelYaw * constrain(e.factorVelocidad, 0.7, 1.5);
    float k = e.frenoActivo ? arrastreYaw * 3.0 : arrastreYaw;
    return torque - velYaw * k;
  }

  void actualizar(float dt, Entrada e) {
    enColision = false;

    // Integracion numerica: Euler semi-implicito (velocidad -> posicion)
    PVector acc = calcularAceleracion(e);
    vel.add(PVector.mult(acc, dt));
    pos.add(PVector.mult(vel, dt));

    float alfaYaw = calcularAceleracionYaw(e);
    velYaw += alfaYaw * dt;
    yaw = normalizarAngulo(yaw + velYaw * dt);

    // Suavizado de inclinacion
    float pObj = e.frenoActivo ? 0 : e.pitch * radians(20);
    float rObj = e.frenoActivo ? 0 : e.roll * radians(20);
    pitchVis = lerp(pitchVis, pObj, min(1.0, dt * 8.0));
    rollVis = lerp(rollVis, rObj, min(1.0, dt * 8.0));

    // Giro de helices
    float velHelice = 20.0 + abs(e.throttle) * 12.0 + vel.mag() * 0.1;
    if (pos.y <= alturaCaja + 0.5 && e.throttle <= 0 && vel.mag() < 2.0) {
      velHelice = 5.0;
    }
    angHelices = (angHelices + velHelice * dt) % TWO_PI;

    // Guardar puntos para la linea de trayectoria
    timerEstela += dt;
    if (timerEstela >= 0.06) {
      timerEstela = 0;
      if (estela.size() == 0 || PVector.dist(estela.get(estela.size() - 1), pos) > 5.0) {
        estela.add(pos.copy());
        if (estela.size() > maxEstela) {
          estela.remove(0);
        }
      }
    }
  }

  void dibujar(char alerta) {
    dibujarEstela();
    dibujarSombra();

    pushMatrix();
    translate(pos.x, -pos.y, pos.z);
    rotateY(-yaw);
    rotateX(pitchVis);
    rotateZ(rollVis);

    // Chasis central
    stroke(20);
    strokeWeight(1);
    fill(65, 70, 78);
    box(15, 6, 19);

    // Indicador frontal (amarillo/naranja en la trompa, -Z)
    pushMatrix();
    translate(0, 0, -11);
    fill(235, 175, 45);
    box(7, 4, 4);
    popMatrix();

    // LED de estado debajo del chasis (G/Y/R)
    pushMatrix();
    translate(0, -4, 0);
    noStroke();
    fill(colorAlerta(alerta));
    box(5, 2, 5);
    popMatrix();

    // 4 brazos y motores
    float[][] motores = {
      {-14, -14,  1},
      { 14, -14, -1},
      {-14,  14, -1},
      { 14,  14,  1}
    };

    for (int i = 0; i < 4; i++) {
      float mx = motores[i][0];
      float mz = motores[i][1];
      float dir = motores[i][2];
      boolean frente = (mz < 0);

      // Brazo
      pushMatrix();
      translate(mx * 0.5, 0, mz * 0.5);
      rotateY(atan2(mx, mz));
      stroke(25);
      fill(85, 92, 100);
      box(2.6, 2.2, 18);
      popMatrix();

      // Motor y helice
      pushMatrix();
      translate(mx, -1.5, mz);
      stroke(25);
      fill(frente ? color(215, 165, 50) : color(185, 65, 60));
      box(4, 4, 4);

      // Helice giratoria
      translate(0, -3, 0);
      rotateY(angHelices * dir);
      noStroke();
      fill(210);
      box(15, 0.6, 1.5);
      box(1.5, 0.6, 15);
      popMatrix();
    }

    popMatrix();
  }

  void dibujarEstela() {
    if (estela.size() < 2) return;
    noFill();
    stroke(180, 195, 210, 110);
    strokeWeight(1.5);
    beginShape();
    for (PVector p : estela) {
      vertex(p.x, -p.y, p.z);
    }
    endShape();
    strokeWeight(1);
  }

  void dibujarSombra() {
    float r = constrain(map(pos.y, 0, 240, 22, 8), 8, 22);
    pushMatrix();
    translate(pos.x, -0.4, pos.z);
    rotateX(HALF_PI);
    noStroke();
    fill(0, 0, 0, 85);
    ellipse(0, 0, r * 2, r * 2);
    popMatrix();

    // Linea vertical de referencia de altura
    if (pos.y > alturaCaja + 2) {
      stroke(160, 170, 180, 90);
      line(pos.x, -0.5, pos.z, pos.x, -pos.y + 6, pos.z);
    }
  }

  color colorAlerta(char alerta) {
    if (alerta == 'R') return color(225, 65, 60);
    if (alerta == 'Y') return color(235, 190, 50);
    return color(65, 205, 105);
  }

  float normalizarAngulo(float ang) {
    while (ang > PI) ang -= TWO_PI;
    while (ang < -PI) ang += TWO_PI;
    return ang;
  }
}
