// Mapa.pde
// Campo de pruebas 3D: suelo con grilla, helipuerto, bloques de prueba,
// limites del area y deteccion de colisiones.

class Obstaculo {
  float x, baseY, z;
  float ancho, alto, prof;
  color col;

  Obstaculo(float x, float baseY, float z, float ancho, float alto, float prof, color col) {
    this.x = x;
    this.baseY = baseY;
    this.z = z;
    this.ancho = ancho;
    this.alto = alto;
    this.prof = prof;
    this.col = col;
  }

  float minX() { return x - ancho * 0.5; }
  float maxX() { return x + ancho * 0.5; }
  float minY() { return baseY; }
  float maxY() { return baseY + alto; }
  float minZ() { return z - prof * 0.5; }
  float maxZ() { return z + prof * 0.5; }

  float distanciaA(PVector p) {
    float dx = max(max(minX() - p.x, 0), p.x - maxX());
    float dy = max(max(minY() - p.y, 0), p.y - maxY());
    float dz = max(max(minZ() - p.z, 0), p.z - maxZ());
    return sqrt(dx * dx + dy * dy + dz * dz);
  }

  void dibujar(boolean cerca, boolean peligro) {
    pushMatrix();
    translate(x, -(baseY + alto * 0.5), z);
     if (peligro) {
      stroke(225, 65, 60);    // rojo
      strokeWeight(2.5);
    } else if (cerca) {
      stroke(235, 190, 50);   // amarillo
      strokeWeight(2);
    } else {
      stroke(32, 36, 40);     // gris oscuro
      strokeWeight(1);
    }
    fill(col);
    box(ancho, alto, prof);
    popMatrix();
  }
}

class Mapa {
  float limiteXZ = 460.0;
  float alturaMax = 250.0;
  float distAdvertencia = 50.0;
  float distPeligro = 22.0;

  ArrayList<Obstaculo> obstaculos = new ArrayList<Obstaculo>();
  float distMinima = 9999;

  Mapa() {
    // Bloques simples de prueba distribuidos en el campo
    obstaculos.add(new Obstaculo(-160, 0, -150, 65, 120, 65, color(105, 112, 120)));
    obstaculos.add(new Obstaculo(175, 0, -140, 75, 95, 60, color(112, 118, 126)));
    obstaculos.add(new Obstaculo(-180, 0, 150, 70, 85, 70, color(100, 108, 116)));
    obstaculos.add(new Obstaculo(185, 0, 165, 70, 140, 70, color(108, 115, 122)));
    obstaculos.add(new Obstaculo(0, 0, -270, 110, 70, 50, color(115, 120, 128)));
    obstaculos.add(new Obstaculo(-300, 0, 10, 60, 105, 95, color(102, 108, 115)));
    obstaculos.add(new Obstaculo(300, 0, -10, 60, 115, 95, color(102, 108, 115)));

    // Arco de prueba de vuelo frente al helipuerto
    obstaculos.add(new Obstaculo(-70, 0, -110, 18, 95, 18, color(135, 120, 95)));
    obstaculos.add(new Obstaculo(70, 0, -110, 18, 95, 18, color(135, 120, 95)));
    obstaculos.add(new Obstaculo(0, 82, -110, 158, 14, 22, color(165, 130, 75)));
  }

  void verificarColisiones(Dron d) {
    float r = d.radio;
    float h = d.alturaCaja;

    // Suelo y techo
    if (d.pos.y < h) {
      d.pos.y = h;
      if (d.vel.y < 0) d.vel.y = 0;
    }
    if (d.pos.y > alturaMax - h) {
      d.pos.y = alturaMax - h;
      if (d.vel.y > 0) d.vel.y *= -0.3;
      d.enColision = true;
    }

    // Limites laterales
    if (d.pos.x < -limiteXZ + r) {
      d.pos.x = -limiteXZ + r;
      if (d.vel.x < 0) d.vel.x *= -0.3;
      d.enColision = true;
    } else if (d.pos.x > limiteXZ - r) {
      d.pos.x = limiteXZ - r;
      if (d.vel.x > 0) d.vel.x *= -0.3;
      d.enColision = true;
    }

    if (d.pos.z < -limiteXZ + r) {
      d.pos.z = -limiteXZ + r;
      if (d.vel.z < 0) d.vel.z *= -0.3;
      d.enColision = true;
    } else if (d.pos.z > limiteXZ - r) {
      d.pos.z = limiteXZ - r;
      if (d.vel.z > 0) d.vel.z *= -0.3;
      d.enColision = true;
    }

    // Colisiones contra cada bloque 3D
    for (Obstaculo o : obstaculos) {
      float minX = o.minX() - r;
      float maxX = o.maxX() + r;
      float minY = o.minY() - h;
      float maxY = o.maxY() + h;
      float minZ = o.minZ() - r;
      float maxZ = o.maxZ() + r;

      if (d.pos.x > minX && d.pos.x < maxX &&
          d.pos.y > minY && d.pos.y < maxY &&
          d.pos.z > minZ && d.pos.z < maxZ) {

        float pIzq = d.pos.x - minX;
        float pDer = maxX - d.pos.x;
        float pAba = d.pos.y - minY;
        float pArr = maxY - d.pos.y;
        float pAde = d.pos.z - minZ;
        float pAtr = maxZ - d.pos.z;

        float menor = min(min(pIzq, pDer), min(min(pAba, pArr), min(pAde, pAtr)));

        if (menor == pIzq) {
          d.pos.x = minX;
          if (d.vel.x > 0) d.vel.x *= -0.3;
        } else if (menor == pDer) {
          d.pos.x = maxX;
          if (d.vel.x < 0) d.vel.x *= -0.3;
        } else if (menor == pArr) {
          d.pos.y = maxY;
          if (d.vel.y < 0) d.vel.y = 0;
        } else if (menor == pAba) {
          d.pos.y = minY;
          if (d.vel.y > 0) d.vel.y *= -0.3;
        } else if (menor == pAde) {
          d.pos.z = minZ;
          if (d.vel.z > 0) d.vel.z *= -0.3;
        } else {
          d.pos.z = maxZ;
          if (d.vel.z < 0) d.vel.z *= -0.3;
        }
        d.enColision = true;
      }
    }
  }

  char evaluarAlerta(Dron d) {
    distMinima = min(limiteXZ - abs(d.pos.x), min(limiteXZ - abs(d.pos.z), alturaMax - d.pos.y));

    for (Obstaculo o : obstaculos) {
      float dist = o.distanciaA(d.pos);
      if (dist < distMinima) distMinima = dist;
    }

    if (d.enColision || distMinima < distPeligro) return 'R';
    if (distMinima < distAdvertencia) return 'Y';
    return 'G';
  }

  void dibujar(Dron d) {
    dibujarSuelo();
    dibujarHelipuerto();
    dibujarLimites();

   for (Obstaculo o : obstaculos) {
      float dist = o.distanciaA(d.pos);
      o.dibujar(dist < distAdvertencia, dist < distPeligro);
    }
  }

  void dibujarSuelo() {
    // Piso gris mate tipo pista de pruebas
    pushMatrix();
    translate(0, 0.5, 0);
    noStroke();
    fill(54, 58, 64);
    box(limiteXZ * 2.0, 1, limiteXZ * 2.0);
    popMatrix();

    // Grilla de referencia cada 40 unidades
    strokeWeight(1);
    for (float i = -limiteXZ; i <= limiteXZ; i += 40) {
      stroke(i == 0 ? color(115, 122, 130) : color(76, 82, 88));
      line(i, -0.1, -limiteXZ, i, -0.1, limiteXZ);
      line(-limiteXZ, -0.1, i, limiteXZ, -0.1, i);
    }

    // Ejes de referencia simples (X rojo, Y verde, Z azul)
    strokeWeight(2);
    stroke(210, 75, 70);
    line(0, -0.3, 0, 80, -0.3, 0);
    stroke(75, 200, 95);
    line(0, -0.3, 0, 0, -80, 0);
    stroke(80, 150, 230);
    line(0, -0.3, 0, 0, -0.3, -80);
    strokeWeight(1);
  }

  void dibujarHelipuerto() {
    pushMatrix();
    translate(0, -0.25, 0);
    rotateX(HALF_PI);

    noFill();
    stroke(220, 180, 55);
    strokeWeight(2.5);
    ellipse(0, 0, 68, 68);

    // Letra H
    line(-11, -14, -11, 14);
    line(11, -14, 11, 14);
    line(-11, 0, 11, 0);
    strokeWeight(1);
    popMatrix();
  }

  void dibujarLimites() {
    // Perimetro simple del area de vuelo
    noFill();
    stroke(120, 130, 140, 150);
    strokeWeight(1.5);

    for (int i = 0; i < 2; i++) {
      float y = (i == 0) ? -1 : -alturaMax;
      beginShape();
      vertex(-limiteXZ, y, -limiteXZ);
      vertex( limiteXZ, y, -limiteXZ);
      vertex( limiteXZ, y,  limiteXZ);
      vertex(-limiteXZ, y,  limiteXZ);
      endShape(CLOSE);
    }

    // 4 lineas verticales en las esquinas
    line(-limiteXZ, 0, -limiteXZ, -limiteXZ, -alturaMax, -limiteXZ);
    line( limiteXZ, 0, -limiteXZ,  limiteXZ, -alturaMax, -limiteXZ);
    line( limiteXZ, 0,  limiteXZ,  limiteXZ, -alturaMax,  limiteXZ);
    line(-limiteXZ, 0,  limiteXZ, -limiteXZ, -alturaMax,  limiteXZ);
    strokeWeight(1);
  }
}
