"""Modela la cabina de pintura, hornea su luz con Cycles y exporta los .glb del simulador (PC y Pico).

Uso (en el Mac, desde la carpeta del proyecto; tarda unos minutos con la GPU):

    /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender/crear_cabina.py

Opciones (después de «--»):
    --solo pico|pc        genera solo esa versión
    --sin-panoramica      no renderiza la panorámica de reflejos
    --muestras N          muestras del horneado (por defecto, las de la ficha)
    --vista-previa        atlas a 1/4 de lado y pocas muestras (para comprobar la geometría rápido)

Lee data/cabina/por_defecto.tres y:
  1. Modela la cabina (industrial de TIRO DESCENDENTE, 7 × 4 × 2,8 m): paredes de chapa blanca con
     juntas, techo con chaflanes en las aristas largas y una fila de luminarias con difusor en cada
     chaflán, filtro plenum en el techo plano, foso con rejilla bajo la pieza, puerta doble
     delantera con ventanas verticales y marco verde azulado, puerta de personal con ventana en un
     lateral, panel de mandos y manómetro junto a ella, zócalo de inox y dos luminarias verticales
     junto a la puerta doble (las que refleja el barniz mirando la pieza de frente). Sin marcas ni
     textos. Sin ventiladores ni grupo de aire: desde dentro no se ven.
  2. Desenvuelve (UV) todo en un único atlas y HORNEA con Cycles la luz completa (directa e
     indirecta, con el color de cada material) de las luminarias. El resultado se lleva a un brillo
     medio fijo (exposicion_media_atlas) y se guarda en sRGB. En Godot la cabina va SIN sombreado
     con ese atlas: ninguna luz en tiempo real la ilumina.
  3. Exporta assets/cabina/cabina_pc.glb (atlas 4096) y cabina_pico.glb (atlas 2048) con dos
     materiales: «cabina» (el atlas) y «luminaria» (los difusores, que Godot pinta muy brillantes).
  4. Renderiza desde la pieza una panorámica 360° (assets/cabina/panoramica_pieza.exr) para los
     reflejos del barniz, y capturas en docs/capturas/cabina-*.png.

Ejes: se modela en ejes de Godot (X largo, Y alto, Z ancho) y se pasa a los de Blender (Z arriba)
al crear cada vértice; el exportador de glTF lo devuelve a Godot.

ATENCIÓN: vacía la escena abierta en Blender. Con --background no afecta a nada guardado.
"""
import math
import re
import sys
import time
from contextlib import nullcontext
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector

# --- Rutas -------------------------------------------------------------------------------------

def _raiz():
    """Carpeta del proyecto. Se puede forzar con la variable global RAIZ_CABINA (p. ej. si el
    script se ejecuta desde la consola de Blender o por MCP)."""
    forzada = globals().get("RAIZ_CABINA")
    if forzada:
        return Path(forzada)
    return Path(__file__).resolve().parents[2]


RAIZ = _raiz()
FICHA = RAIZ / "data/cabina/por_defecto.tres"
CAPTURAS = RAIZ / "docs/capturas"

# --- Constantes de modelado (detalle constructivo, no medidas de la cabina) ---------------------

SEPARACION_JUNTAS_M = 1.0      # paneles de chapa de 1 m de ancho
ANCHO_JUNTA_M = 0.008          # junta entre paneles
PROFUNDIDAD_JUNTA_M = 0.005
FONDO_HUECO_PUERTA_M = 0.07    # la hoja queda metida en el hueco
ANCHO_MARCO_M = 0.09           # marco verde azulado alrededor de las puertas (booth/ficha_cabina.gd: huella_puerta_personal)
RESALTE_MARCO_M = 0.035
BISEL_M = 0.006                # bisel de los cantos vistos (solo PC)
ALTO_ZOCALO_M = 0.15
RESALTE_ZOCALO_M = 0.012
FONDO_LUMINARIA_M = 0.045
MARCO_LUMINARIA_M = 0.03
SEGMENTOS = {"pc": 32, "pico": 12}   # lados de los cilindros (tiradores, manómetro, tubos)

# Colores (lineales) de los materiales con los que se hornea. Después todo queda en el atlas.
COLORES = {
    "chapa": (0.78, 0.79, 0.79),
    "verde": (0.025, 0.20, 0.20),
    "suelo": (0.30, 0.31, 0.32),
    "inox": (0.48, 0.49, 0.50),
    "aluminio": (0.55, 0.57, 0.59),
    "filtro": (0.80, 0.80, 0.76),
    "vidrio": (0.012, 0.016, 0.02),
    "goma": (0.02, 0.02, 0.022),
    "junta": (0.22, 0.22, 0.22),
    "gris_panel": (0.36, 0.38, 0.40),
    "boton_verde": (0.03, 0.30, 0.06),
    "boton_rojo": (0.45, 0.02, 0.02),
    "boton_amarillo": (0.60, 0.42, 0.02),
    "esfera": (0.85, 0.85, 0.82),
    "luminaria": (1.0, 1.0, 1.0),
}
# Temperatura de color de las luminarias (luz de día, ~6000 K).
COLOR_LUZ = (1.0, 0.98, 0.96)


# --- Ficha (.tres de texto) --------------------------------------------------------------------

def _numeros(texto):
    return [float(n) for n in re.findall(r"-?\d+(?:\.\d+)?(?:e-?\d+)?", texto)]


def leer_ficha(ruta):
    datos = {}
    en_recurso = False
    for linea in ruta.read_text(encoding="utf-8").splitlines():
        linea = linea.strip()
        if linea == "[resource]":
            en_recurso = True
            continue
        if not en_recurso or not linea or linea.startswith(";") or "=" not in linea:
            continue
        clave, valor = (p.strip() for p in linea.split("=", 1))
        if clave == "script":
            continue
        if valor.startswith(("Vector3(", "Vector2(")):
            datos[clave] = np.array(_numeros(valor[8:]))
        elif valor in ("true", "false"):
            datos[clave] = valor == "true"
        elif valor.startswith('"'):
            datos[clave] = valor.strip('"')
        elif re.fullmatch(r"-?\d+", valor):
            datos[clave] = int(valor)
        else:
            datos[clave] = float(valor)
    return datos


def ruta_res(ruta):
    return RAIZ / ruta.replace("res://", "")


# --- Utilidades de Blender ---------------------------------------------------------------------

def _contexto():
    """Contexto con ventana y vista 3D si Blender tiene interfaz (para los operadores)."""
    wm = bpy.context.window_manager
    if not wm.windows:
        return nullcontext()
    ventana = wm.windows[0]
    areas = [a for a in ventana.screen.areas if a.type == "VIEW_3D"]
    if not areas:
        return bpy.context.temp_override(window=ventana)
    region = next(r for r in areas[0].regions if r.type == "WINDOW")
    return bpy.context.temp_override(window=ventana, area=areas[0], region=region)


def vaciar_escena():
    if bpy.context.object is not None and bpy.context.object.mode != "OBJECT":
        with _contexto():
            bpy.ops.object.mode_set(mode="OBJECT")
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for coleccion in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.cameras,
                      bpy.data.lights, bpy.data.worlds, bpy.data.node_groups):
        for dato in list(coleccion):
            if dato.users == 0:
                coleccion.remove(dato)


def seleccionar(objetos, activo):
    for ob in bpy.context.scene.objects:
        ob.select_set(False)
    for ob in objetos:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = activo


def g2b(p):
    """Punto en ejes de Godot → ejes de Blender."""
    return Vector((p[0], -p[2], p[1]))


# --- Constructor de malla ----------------------------------------------------------------------

class Plano:
    """Sistema de coordenadas local de una superficie: punto = o + u·U + v·V + n·N (N hacia el
    interior de la cabina, que es desde donde se ve)."""

    def __init__(self, o, u, v, n):
        self.o, self.u, self.v, self.n = (Vector(x) for x in (o, u, v, n))

    def punto(self, u, v, n=0.0):
        return self.o + self.u * u + self.v * v + self.n * n


class Constructor:
    def __init__(self, nivel):
        self.nivel = nivel
        self.bm = bmesh.new()
        self.materiales = []
        self.capa_densidad = self.bm.faces.layers.float.new("densidad")
        self.vertices = {}

    def _mat(self, nombre):
        if nombre not in self.materiales:
            self.materiales.append(nombre)
        return self.materiales.index(nombre)

    def _vertice(self, p):
        b = g2b(p)
        clave = (round(b.x, 5), round(b.y, 5), round(b.z, 5))
        v = self.vertices.get(clave)
        if v is None:
            v = self.bm.verts.new(b)
            self.vertices[clave] = v
        return v

    def cara(self, puntos, material, hacia, densidad=1.0, suave=False):
        """Cara con sus vértices en ejes de Godot, orientada para que se vea desde «hacia»."""
        puntos = [Vector(p) for p in puntos]
        normal = (puntos[1] - puntos[0]).cross(puntos[2] - puntos[0])
        if len(puntos) == 4:
            normal += (puntos[2] - puntos[0]).cross(puntos[3] - puntos[0])
        if normal.length < 1e-12:
            return None
        if normal.dot(Vector(hacia)) < 0:
            puntos.reverse()
        verts = [self._vertice(p) for p in puntos]
        if len(set(verts)) < len(verts):
            return None
        try:
            cara = self.bm.faces.new(verts)
        except ValueError:  # ya existe
            return None
        # Godot → Blender cambia la orientación (x, y, z) → (x, −z, y) es un giro: no invierte.
        cara.material_index = self._mat(material)
        cara[self.capa_densidad] = densidad
        cara.smooth = suave
        return cara

    def rect(self, plano, u0, u1, v0, v1, n, material, densidad=1.0):
        return self.cara([plano.punto(u0, v0, n), plano.punto(u1, v0, n), plano.punto(u1, v1, n),
                          plano.punto(u0, v1, n)], material, plano.n, densidad)

    def caja(self, plano, u0, u1, v0, v1, n0, n1, material, omitir=("atras",), bisel=0.0):
        """Caja en el sistema del plano, de n0 (atrás) a n1 (delante). Caras hacia fuera.
        Con bisel > 0, los cantos delanteros llevan un chaflán de 45° (solo se ve en PC)."""
        b = bisel if self.nivel == "pc" else 0.0
        b = min(b, (u1 - u0) / 3, (v1 - v0) / 3, (n1 - n0) / 2)
        p = plano.punto
        nf = n1 - b
        if "delante" not in omitir:
            self.rect(plano, u0 + b, u1 - b, v0 + b, v1 - b, n1, material)
        if b > 0:
            self.cara([p(u0, v0, nf), p(u0 + b, v0 + b, n1), p(u0 + b, v1 - b, n1), p(u0, v1, nf)], material, -plano.u)
            self.cara([p(u1, v0, nf), p(u1 - b, v0 + b, n1), p(u1 - b, v1 - b, n1), p(u1, v1, nf)], material, plano.u)
            self.cara([p(u0, v0, nf), p(u1, v0, nf), p(u1 - b, v0 + b, n1), p(u0 + b, v0 + b, n1)], material, -plano.v)
            self.cara([p(u0, v1, nf), p(u1, v1, nf), p(u1 - b, v1 - b, n1), p(u0 + b, v1 - b, n1)], material, plano.v)
        lados = {
            "izq": ([p(u0, v0, n0), p(u0, v1, n0), p(u0, v1, nf), p(u0, v0, nf)], -plano.u),
            "der": ([p(u1, v0, n0), p(u1, v1, n0), p(u1, v1, nf), p(u1, v0, nf)], plano.u),
            "abajo": ([p(u0, v0, n0), p(u1, v0, n0), p(u1, v0, nf), p(u0, v0, nf)], -plano.v),
            "arriba": ([p(u0, v1, n0), p(u1, v1, n0), p(u1, v1, nf), p(u0, v1, nf)], plano.v),
        }
        for nombre, (pts, hacia) in lados.items():
            if nombre not in omitir and nf > n0 + 1e-6:
                self.cara(pts, material, hacia)
        if "atras" not in omitir:
            self.rect(plano, u0, u1, v0, v1, n0, material)  # (orientada hacia N: no se usa atrás)

    def marco(self, plano, u0, u1, v0, v1, ancho, n0, n1, material, bisel=0.0, abajo=True):
        """Marco rectangular alrededor del rectángulo (u0..u1, v0..v1), por fuera de él. Sin
        travesaño de abajo (abajo=False), los largueros bajan hasta v0 (puertas: llegan al suelo)."""
        self.caja(plano, u0 - ancho, u1 + ancho, v1, v1 + ancho, n0, n1, material, bisel=bisel)
        if abajo:
            self.caja(plano, u0 - ancho, u1 + ancho, v0 - ancho, v0, n0, n1, material, bisel=bisel)
        self.caja(plano, u0 - ancho, u0, v0, v1, n0, n1, material,
                  omitir=("atras", "abajo", "arriba") if abajo else ("atras", "arriba"), bisel=bisel)
        self.caja(plano, u1, u1 + ancho, v0, v1, n0, n1, material,
                  omitir=("atras", "abajo", "arriba") if abajo else ("atras", "arriba"), bisel=bisel)

    def jambas(self, plano, u0, u1, v0, v1, n0, n1, material):
        """Las cuatro caras interiores de un hueco (de n0 atrás a n1 delante), mirando al hueco."""
        p = plano.punto
        self.cara([p(u0, v0, n0), p(u0, v1, n0), p(u0, v1, n1), p(u0, v0, n1)], material, plano.u)
        self.cara([p(u1, v0, n0), p(u1, v1, n0), p(u1, v1, n1), p(u1, v0, n1)], material, -plano.u)
        self.cara([p(u0, v0, n0), p(u1, v0, n0), p(u1, v0, n1), p(u0, v0, n1)], material, plano.v)
        self.cara([p(u0, v1, n0), p(u1, v1, n0), p(u1, v1, n1), p(u0, v1, n1)], material, -plano.v)

    def pared(self, plano, u0, u1, v0, v1, material, huecos=(), juntas_u=(), juntas_v=(), densidad=1.0):
        """Superficie rectangular con huecos (rectángulos que no se rellenan) y juntas entre
        paneles (ranuras de ANCHO_JUNTA_M × PROFUNDIDAD_JUNTA_M). Se trocea en una rejilla para que
        las caras compartan aristas (sin uniones en T)."""
        mitad = ANCHO_JUNTA_M / 2
        us = {u0, u1}
        vs = {v0, v1}
        for h in huecos:
            us.update(x for x in (h[0], h[1]) if u0 < x < u1)
            vs.update(x for x in (h[2], h[3]) if v0 < x < v1)
        tiras_u = [(j - mitad, j + mitad) for j in juntas_u if u0 < j < u1]
        tiras_v = [(j - mitad, j + mitad) for j in juntas_v if v0 < j < v1]
        for a, b in tiras_u:
            us.update((a, b))
        for a, b in tiras_v:
            vs.update((a, b))
        us, vs = sorted(us), sorted(vs)

        def en(x, tiras):
            return any(a <= x <= b for a, b in tiras)

        celdas = {}
        for i in range(len(us) - 1):
            for j in range(len(vs) - 1):
                cu, cv = (us[i] + us[i + 1]) / 2, (vs[j] + vs[j + 1]) / 2
                if any(h[0] < cu < h[1] and h[2] < cv < h[3] for h in huecos):
                    continue
                n = -PROFUNDIDAD_JUNTA_M if (en(cu, tiras_u) or en(cv, tiras_v)) else 0.0
                celdas[(i, j)] = n
                self.rect(plano, us[i], us[i + 1], vs[j], vs[j + 1], n,
                          "junta" if n < 0 and material == "chapa" else material, densidad)
        # Paredes de las ranuras: entre celdas vecinas de distinta profundidad.
        p = plano.punto
        for (i, j), n in celdas.items():
            for di, dj in ((1, 0), (0, 1)):
                vecina = celdas.get((i + di, j + dj))
                if vecina is None or vecina == n:
                    continue
                hacia = (plano.u if di else plano.v) * (1 if n > vecina else -1)
                if di:
                    u = us[i + 1]
                    pts = [p(u, vs[j], vecina), p(u, vs[j + 1], vecina), p(u, vs[j + 1], n), p(u, vs[j], n)]
                else:
                    v = vs[j + 1]
                    pts = [p(us[i], v, vecina), p(us[i + 1], v, vecina), p(us[i + 1], v, n), p(us[i], v, n)]
                self.cara(pts, material, hacia)

    def cilindro(self, plano, u, v, radio, n0, n1, material, tapa="esfera", segmentos=None):
        """Cilindro con el eje según N (de n0 a n1), con la tapa delantera de otro material."""
        s = segmentos or SEGMENTOS[self.nivel]
        anillo = [(u + radio * math.cos(2 * math.pi * k / s), v + radio * math.sin(2 * math.pi * k / s)) for k in range(s)]
        p = plano.punto
        centro = p(u, v, (n0 + n1) / 2)
        for k in range(s):
            a, b = anillo[k], anillo[(k + 1) % s]
            pts = [p(a[0], a[1], n0), p(b[0], b[1], n0), p(b[0], b[1], n1), p(a[0], a[1], n1)]
            medio = (pts[0] + pts[1]) / 2
            self.cara(pts, material, medio - centro, suave=True)
        if tapa:
            self.cara([p(x, y, n1) for x, y in anillo], tapa, plano.n)

    def tubo(self, a, b, radio, material, segmentos=None):
        """Tubo entre dos puntos (ejes de Godot), sin tapas."""
        a, b = Vector(a), Vector(b)
        eje = (b - a).normalized()
        aux = Vector((0, 1, 0)) if abs(eje.y) < 0.9 else Vector((1, 0, 0))
        e1 = eje.cross(aux).normalized()
        e2 = eje.cross(e1)
        s = segmentos or max(8, SEGMENTOS[self.nivel] // 2)
        for k in range(s):
            t0, t1 = 2 * math.pi * k / s, 2 * math.pi * (k + 1) / s
            d0 = e1 * math.cos(t0) + e2 * math.sin(t0)
            d1 = e1 * math.cos(t1) + e2 * math.sin(t1)
            self.cara([a + d0 * radio, a + d1 * radio, b + d1 * radio, b + d0 * radio], material,
                      (d0 + d1), suave=True)

    def objeto(self, nombre):
        malla = bpy.data.meshes.new(nombre)
        self.bm.to_mesh(malla)
        self.bm.free()
        for m in self.materiales:
            malla.materials.append(material_horneado(m))
        objeto = bpy.data.objects.new(nombre, malla)
        bpy.context.scene.collection.objects.link(objeto)
        return objeto


# --- La cabina ---------------------------------------------------------------------------------

def modelar(f, nivel):
    """Devuelve (objeto de la cabina, objeto de los difusores, lista de luminarias) en ejes de
    Blender. Cada luminaria: (centro, normal, ancho, alto, eje_largo) en ejes de Godot."""
    c = Constructor(nivel)
    L, H, A = f["dimensiones_m"]
    x0, x1, z0, z1 = -L / 2, L / 2, -A / 2, A / 2
    hc, ec = f["altura_chaflan_m"], f["entrada_chaflan_m"]
    juntas_x = [x0 + SEPARACION_JUNTAS_M * k for k in range(1, int(L / SEPARACION_JUNTAS_M) + 1)]
    juntas_x = [j for j in juntas_x if j < x1 - 0.2]
    luminarias = []

    # Suelo (y = 0): chapa gris con juntas y el foso con rejilla.
    suelo = Plano((0, 0, 0), (1, 0, 0), (0, 0, 1), (0, 1, 0))
    fx, fz = f["foso_centro_m"]
    tx, tz = f["foso_tamano_m"]
    foso = (fx - tx / 2, fx + tx / 2, fz - tz / 2, fz + tz / 2)
    marco_foso = 0.05
    hueco_foso = (foso[0] - marco_foso, foso[1] + marco_foso, foso[2] - marco_foso, foso[3] + marco_foso)
    c.pared(suelo, x0, x1, z0, z1, "suelo", huecos=[hueco_foso],
            juntas_u=[x0 + 1.25 * k for k in range(1, 6)], juntas_v=[-1.25, 1.25])
    # Marco del foso (angular galvanizado, enrasado) y la rejilla (más densidad de atlas: se ve de cerca).
    c.pared(suelo, hueco_foso[0], hueco_foso[1], hueco_foso[2], hueco_foso[3], "aluminio", huecos=[foso])
    c.rect(suelo, foso[0], foso[1], foso[2], foso[3], 0.0, "rejilla", densidad=3.0)

    # Paredes laterales (z = ±A/2) hasta el chaflán.
    pp_ancho, pp_alto = f["puerta_personal_m"]
    pp_x = f["puerta_personal_x_m"]
    puerta_personal = (pp_x - pp_ancho / 2, pp_x + pp_ancho / 2, 0.0, pp_alto)
    for signo in (-1, 1):
        lado = Plano((0, 0, signo * A / 2), (1, 0, 0), (0, 1, 0), (0, 0, -signo))
        huecos = [puerta_personal] if signo < 0 else []
        c.pared(lado, x0, x1, ALTO_ZOCALO_M, hc, "chapa", huecos=huecos, juntas_u=juntas_x)
        # Zócalo de inox (una pieza por tramo, sin cubrir la puerta).
        tramos = [(x0, puerta_personal[0] - ANCHO_MARCO_M), (puerta_personal[1] + ANCHO_MARCO_M, x1)] if signo < 0 else [(x0, x1)]
        for a, b in tramos:
            c.rect(lado, a, b, 0.0, ALTO_ZOCALO_M, -0.0001, "chapa")  # fondo tapado por el zócalo
            c.caja(lado, a, b, 0.0, ALTO_ZOCALO_M, 0.0, RESALTE_ZOCALO_M, "inox", omitir=("atras", "abajo", "izq", "der"), bisel=0.003)
        if signo < 0:
            puerta(c, lado, puerta_personal, hojas=1, ventana=(0.25, 0.55, 1.0, 1.85))
        # Chaflán con una fila de luminarias.
        largo_chaflan = math.hypot(ec, H - hc)
        v_dir = Vector((0, H - hc, -signo * ec)).normalized()
        chaflan = Plano((0, hc, signo * A / 2), (1, 0, 0), v_dir, Vector((0, -ec, -signo * (H - hc))).normalized())
        n_lum = f["luminarias_por_fila"]
        paso = L / n_lum
        largo_l, ancho_l = f["largo_luminaria_m"], f["ancho_luminaria_m"]
        vc = largo_chaflan / 2
        huecos_l = []
        for k in range(n_lum):
            xc = x0 + paso * (k + 0.5)
            huecos_l.append((xc - largo_l / 2, xc + largo_l / 2, vc - ancho_l / 2, vc + ancho_l / 2))
        c.pared(chaflan, x0, x1, 0.0, largo_chaflan, "chapa", huecos=huecos_l,
                juntas_u=[x0 + paso * k for k in range(1, n_lum)])
        for h in huecos_l:
            luminaria(c, chaflan, h, luminarias)

    # Paredes delantera (x = x0, con la puerta doble) y trasera (x = x1): rectángulo con las dos
    # esquinas de arriba cortadas por los chaflanes.
    pd_ancho, pd_alto = f["puerta_doble_m"]
    for signo in (-1, 1):
        # u = z, v = y. Delantera: N = +x; trasera: N = −x.
        pared_f = Plano((signo * L / 2, 0, 0), (0, 0, 1), (0, 1, 0), (-signo, 0, 0))
        juntas_z = [z0 + SEPARACION_JUNTAS_M * k for k in range(1, int(A / SEPARACION_JUNTAS_M))]
        huecos = []
        if signo < 0:
            hueco_puerta = (-pd_ancho / 2, pd_ancho / 2, 0.0, pd_alto)
            huecos.append(hueco_puerta)
            juntas_z = [j for j in juntas_z if not (-pd_ancho / 2 - ANCHO_MARCO_M <= j <= pd_ancho / 2 + ANCHO_MARCO_M)]
            # Luminarias verticales a los lados de la puerta: las refleja el barniz al mirar la pieza.
            u_lum = (pd_ancho / 2 + ANCHO_MARCO_M + A / 2) / 2
            for s in (-1, 1):
                ancho_v = 0.24
                hueco = (s * u_lum - ancho_v / 2, s * u_lum + ancho_v / 2, 0.55, 2.0)
                huecos.append(hueco)
                luminaria(c, pared_f, hueco, luminarias, vertical=True)
            juntas_z = []  # las luminarias ya parten esa pared en paneles
        c.pared(pared_f, z0, z1, ALTO_ZOCALO_M, hc, "chapa", huecos=huecos, juntas_u=juntas_z)
        c.pared(pared_f, z0 + ec, z1 - ec, hc, H, "chapa", huecos=huecos,
                juntas_u=[j for j in juntas_z if z0 + ec < j < z1 - ec])
        for s in (-1, 1):  # triángulos de las esquinas cortadas
            borde = s * A / 2
            c.cara([pared_f.punto(borde, hc), pared_f.punto(borde - s * ec, hc), pared_f.punto(borde - s * ec, H)],
                   "chapa", pared_f.n)
        tramos = [(z0, -pd_ancho / 2 - ANCHO_MARCO_M), (pd_ancho / 2 + ANCHO_MARCO_M, z1)] if signo < 0 else [(z0, z1)]
        for a, b in tramos:
            c.rect(pared_f, a, b, 0.0, ALTO_ZOCALO_M, -0.0001, "chapa")
            c.caja(pared_f, a, b, 0.0, ALTO_ZOCALO_M, 0.0, RESALTE_ZOCALO_M, "inox", omitir=("atras", "abajo", "izq", "der"), bisel=0.003)
        if signo < 0:
            # Bajo el zócalo, en el hueco de la puerta, no hay pared: la puerta llega al suelo.
            puerta(c, pared_f, (-pd_ancho / 2, pd_ancho / 2, 0.0, pd_alto), hojas=2, ventana=(0.30, 0.62, 0.95, 2.05))

    # Techo plano: filtro plenum con perfiles de aluminio.
    techo = Plano((0, H, 0), (1, 0, 0), (0, 0, 1), (0, -1, 0))
    zt0, zt1 = z0 + ec, z1 - ec
    borde = 0.12
    c.pared(techo, x0, x1, zt0, zt1, "chapa", huecos=[(x0 + borde, x1 - borde, zt0 + borde, zt1 - borde)])
    c.jambas(techo, x0 + borde, x1 - borde, zt0 + borde, zt1 - borde, -0.02, 0.0, "aluminio")
    c.rect(techo, x0 + borde, x1 - borde, zt0 + borde, zt1 - borde, -0.02, "filtro")
    filas, columnas = 3, 7
    perfil = 0.045
    us = np.linspace(x0 + borde, x1 - borde, columnas + 1)
    vs = np.linspace(zt0 + borde, zt1 - borde, filas + 1)
    for v in vs:  # perfiles largos (de punta a punta)
        c.caja(techo, us[0], us[-1], v - perfil / 2, v + perfil / 2, 0.0, 0.03, "aluminio", bisel=BISEL_M)
    for u in us:  # travesaños entre perfiles largos
        for j in range(filas):
            c.caja(techo, u - perfil / 2, u + perfil / 2, vs[j] + perfil / 2, vs[j + 1] - perfil / 2, 0.0, 0.03,
                   "aluminio", omitir=("atras", "abajo", "arriba"), bisel=BISEL_M)

    # Panel de mandos y manómetro, en el lateral de la puerta de personal, a su lado.
    lado = Plano((0, 0, -A / 2), (1, 0, 0), (0, 1, 0), (0, 0, 1))
    pu = puerta_personal[1] + ANCHO_MARCO_M + 0.45
    panel_mandos(c, lado, pu)

    cabina = c.objeto("cabina")
    return cabina, luminarias


def puerta(c, plano, hueco, hojas, ventana):
    """Hueco con jambas, marco verde azulado y hoja(s) de chapa metidas en el hueco, cada una con
    su ventana vertical (u0, u1 en fracción del ancho de la hoja; v0, v1 en metros). En la puerta
    doble, las ventanas quedan simétricas hacia el centro."""
    u0, u1, v0, v1 = hueco
    c.jambas(plano, u0, u1, v0, v1, -FONDO_HUECO_PUERTA_M, 0.0, "verde")
    c.marco(plano, u0, u1, v0, v1, ANCHO_MARCO_M, 0.0, RESALTE_MARCO_M, "verde", bisel=BISEL_M, abajo=False)
    hoja = Plano(plano.punto(0, 0, -FONDO_HUECO_PUERTA_M), plano.u, plano.v, plano.n)
    ancho_hoja = (u1 - u0) / hojas
    ventanas, tiradores = [], []
    for k in range(hojas):
        a = u0 + ancho_hoja * k
        b = a + ancho_hoja
        if hojas == 2 and k == 0:
            w0, w1 = b - ancho_hoja * ventana[1], b - ancho_hoja * ventana[0]
            tiradores.append(b - 0.09)
        elif hojas == 2:
            w0, w1 = a + ancho_hoja * ventana[0], a + ancho_hoja * ventana[1]
            tiradores.append(a + 0.09)
        else:
            w0, w1 = a + ancho_hoja * ventana[0], a + ancho_hoja * ventana[1]
            tiradores.append(b - 0.09)
        ventanas.append((w0, w1, ventana[2], ventana[3]))
    c.pared(hoja, u0, u1, v0, v1, "chapa", huecos=ventanas,
            juntas_u=[u0 + ancho_hoja * k for k in range(1, hojas)], juntas_v=[v0 + 0.25])
    for w0, w1, wv0, wv1 in ventanas:  # junta de goma, jambas y vidrio
        c.jambas(hoja, w0, w1, wv0, wv1, -0.03, 0.0, "goma")
        c.rect(hoja, w0, w1, wv0, wv1, -0.03, "vidrio")
        c.marco(hoja, w0, w1, wv0, wv1, 0.022, 0.0, 0.012, "goma", bisel=0.004)
    vt0, vt1 = (0.85, 1.35) if hojas == 2 else (0.95, 1.15)
    for ut in tiradores:  # tirador vertical junto al canto de cierre
        c.tubo(hoja.punto(ut, vt0, 0.06), hoja.punto(ut, vt1, 0.06), 0.014, "inox")
        for vt in (vt0, vt1):
            c.cilindro(hoja, ut, vt, 0.012, 0.0, 0.06, "inox", tapa=None)
    if hojas == 2:  # pasadores de la hoja izquierda, arriba y abajo
        for vt in (0.12, v1 - 0.12):
            c.caja(hoja, -0.07, -0.03, vt - 0.06, vt + 0.06, 0.0, 0.02, "inox", bisel=0.002)


def luminaria(c, plano, hueco, luminarias, vertical=False):
    """Luminaria empotrada: caja con fondo, marco de aluminio y difusor (material «luminaria»)."""
    u0, u1, v0, v1 = hueco
    c.jambas(plano, u0, u1, v0, v1, -FONDO_LUMINARIA_M, 0.0, "chapa")
    c.marco(plano, u0, u1, v0, v1, MARCO_LUMINARIA_M, 0.0, 0.015, "aluminio", bisel=0.004)
    # El difusor no se hornea (Godot lo pinta de un color): casi sin sitio en el atlas.
    c.rect(plano, u0, u1, v0, v1, -FONDO_LUMINARIA_M, "luminaria", densidad=0.02)
    centro = plano.punto((u0 + u1) / 2, (v0 + v1) / 2, -FONDO_LUMINARIA_M + 0.002)
    luminarias.append(dict(centro=centro, normal=Vector(plano.n), largo=u1 - u0, ancho=v1 - v0,
                           eje_u=Vector(plano.u), eje_v=Vector(plano.v), vertical=vertical))


def panel_mandos(c, plano, u):
    """Armario de mandos con botones, pilotos, selector y pantalla, manómetro encima y los tubos
    que suben al techo. Sin textos ni marcas."""
    # El ancho, la altura de arranque (1,0 m) y la separación a la puerta (0,45 m, arriba) los usa booth/ficha_cabina.gd
    # (huella_panel_mandos) para que el cartel y el puesto de preparación no tapen nada: si cambian aquí, cambiar allí.
    ancho, v0, v1, fondo = 0.42, 1.0, 1.58, 0.16
    c.caja(plano, u - ancho / 2, u + ancho / 2, v0, v1, 0.0, fondo, "gris_panel", bisel=0.008)
    frente = Plano(plano.punto(0, 0, fondo), plano.u, plano.v, plano.n)
    # Pantalla (negra) y pilotos.
    c.caja(frente, u - 0.12, u + 0.12, 1.38, 1.5, 0.0, 0.006, "vidrio", bisel=0.002)
    for i, (color, du) in enumerate((("boton_verde", -0.12), ("boton_amarillo", 0.0), ("boton_rojo", 0.12))):
        c.cilindro(frente, u + du, 1.27, 0.022, 0.0, 0.025, "inox", tapa=color)
    # Seta de emergencia, selector y pulsador de marcha.
    c.cilindro(frente, u + 0.11, 1.12, 0.035, 0.0, 0.045, "boton_rojo", tapa="boton_rojo")
    c.cilindro(frente, u - 0.1, 1.12, 0.026, 0.0, 0.02, "goma", tapa="goma")
    c.caja(frente, u - 0.108, u - 0.092, 1.10, 1.14, 0.02, 0.04, "goma", bisel=0.002)
    c.cilindro(frente, u, 1.12, 0.022, 0.0, 0.02, "inox", tapa="boton_verde")
    # Manómetro: caja redonda, esfera blanca y aguja.
    vm = v1 + 0.16
    c.cilindro(plano, u - 0.08, vm, 0.075, 0.0, 0.055, "goma", tapa="esfera")
    esfera = Plano(plano.punto(0, 0, 0.0555), plano.u, plano.v, plano.n)
    c.cara([esfera.punto(u - 0.08 - 0.004, vm), esfera.punto(u - 0.08 + 0.004, vm),
            esfera.punto(u - 0.08 + 0.045, vm + 0.04)], "goma", plano.n)
    c.cilindro(plano, u - 0.08, vm - 0.075, 0.012, 0.0, 0.02, "inox", tapa=None)
    # Tubos: del manómetro y del armario al techo (canalización por el chaflán).
    for du in (-0.08, 0.12):
        c.tubo(plano.punto(u + du, vm if du < 0 else v1, 0.03), plano.punto(u + du, 2.2, 0.03), 0.011, "inox")


# --- Materiales del horneado --------------------------------------------------------------------

def _nodos(mat):
    mat.use_nodes = True
    nodos, enlaces = mat.node_tree.nodes, mat.node_tree.links
    # Por tipo y no por nombre: con Blender en español el nodo se llama de otra forma.
    bsdf = next((n for n in nodos if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        bsdf = nodos.new("ShaderNodeBsdfPrincipled")
        salida = next((n for n in nodos if n.type == "OUTPUT_MATERIAL"), None) or nodos.new("ShaderNodeOutputMaterial")
        enlaces.new(bsdf.outputs["BSDF"], salida.inputs["Surface"])
    return nodos, enlaces, bsdf


def _ruido(nodos, enlaces, escala, detalle=4.0):
    coord = nodos.new("ShaderNodeTexCoord")
    ruido = nodos.new("ShaderNodeTexNoise")
    ruido.inputs["Scale"].default_value = escala
    ruido.inputs["Detail"].default_value = detalle
    enlaces.new(coord.outputs["Object"], ruido.inputs["Vector"])
    return ruido, coord


def _mezcla(nodos, enlaces, factor, a, b):
    mezcla = nodos.new("ShaderNodeMix")
    mezcla.data_type = "RGBA"
    if isinstance(factor, float):
        mezcla.inputs[0].default_value = factor
    else:
        enlaces.new(factor, mezcla.inputs[0])
    for entrada, valor in ((mezcla.inputs[6], a), (mezcla.inputs[7], b)):
        if isinstance(valor, tuple):
            entrada.default_value = (*valor, 1.0)
        else:
            enlaces.new(valor, entrada)
    return mezcla.outputs[2]


def material_horneado(nombre):
    """Material con el que se hornea cada parte. Solo cuenta su color (la luz horneada es difusa);
    algunos llevan algo de suciedad de taller (polvo de pintura) para que no parezca un decorado."""
    mat = bpy.data.materials.get(f"hornear_{nombre}")
    if mat is not None:
        return mat
    mat = bpy.data.materials.new(f"hornear_{nombre}")
    nodos, enlaces, bsdf = _nodos(mat)
    bsdf.inputs["Roughness"].default_value = 0.6
    color = COLORES.get(nombre, (0.5, 0.5, 0.5))
    if nombre == "rejilla":
        # Rejilla electrosoldada: pletinas finas y huecos que dan al foso (oscuros).
        coord = nodos.new("ShaderNodeTexCoord")
        sep = nodos.new("ShaderNodeSeparateXYZ")
        enlaces.new(coord.outputs["Object"], sep.inputs["Vector"])
        barras = []
        for eje, paso, grosor in (("X", 0.034, 0.10), ("Y", 0.034, 0.16)):
            div = nodos.new("ShaderNodeMath")
            div.operation = "DIVIDE"
            enlaces.new(sep.outputs[eje], div.inputs[0])
            div.inputs[1].default_value = paso
            fr = nodos.new("ShaderNodeMath")
            fr.operation = "FRACT"
            enlaces.new(div.outputs[0], fr.inputs[0])
            lt = nodos.new("ShaderNodeMath")
            lt.operation = "LESS_THAN"
            enlaces.new(fr.outputs[0], lt.inputs[0])
            lt.inputs[1].default_value = grosor
            barras.append(lt.outputs[0])
        mx = nodos.new("ShaderNodeMath")
        mx.operation = "MAXIMUM"
        enlaces.new(barras[0], mx.inputs[0])
        enlaces.new(barras[1], mx.inputs[1])
        ruido, _ = _ruido(nodos, enlaces, 3.0)
        metal = _mezcla(nodos, enlaces, ruido.outputs["Fac"], (0.42, 0.43, 0.44), (0.30, 0.31, 0.32))
        salida = _mezcla(nodos, enlaces, mx.outputs[0], (0.012, 0.012, 0.013), metal)
        enlaces.new(salida, bsdf.inputs["Base Color"])
    elif nombre in ("chapa", "suelo", "filtro"):
        # Base con una variación suave (polvo, manchas de overspray), y en la chapa algo más de
        # suciedad cerca del suelo.
        ruido, coord = _ruido(nodos, enlaces, {"chapa": 1.5, "suelo": 2.5, "filtro": 6.0}[nombre])
        sucio = tuple(x * (0.86 if nombre != "suelo" else 0.75) for x in color)
        rampa = nodos.new("ShaderNodeMapRange")
        enlaces.new(ruido.outputs["Fac"], rampa.inputs[0])
        rampa.inputs[1].default_value = 0.35
        rampa.inputs[2].default_value = 0.75
        factor = rampa.outputs[0]
        if nombre == "chapa":
            sep = nodos.new("ShaderNodeSeparateXYZ")
            enlaces.new(coord.outputs["Object"], sep.inputs["Vector"])
            altura = nodos.new("ShaderNodeMapRange")
            enlaces.new(sep.outputs["Z"], altura.inputs[0])
            altura.inputs[1].default_value = 0.0
            altura.inputs[2].default_value = 0.9
            altura.inputs[3].default_value = 0.8
            altura.inputs[4].default_value = 0.0
            suma = nodos.new("ShaderNodeMath")
            suma.operation = "MULTIPLY"
            enlaces.new(factor, suma.inputs[0])
            suma.inputs[1].default_value = 0.35
            total = nodos.new("ShaderNodeMath")
            total.operation = "ADD"
            total.use_clamp = True
            enlaces.new(suma.outputs[0], total.inputs[0])
            enlaces.new(altura.outputs[0], total.inputs[1])
            factor = total.outputs[0]
        enlaces.new(_mezcla(nodos, enlaces, factor, color, sucio), bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    mat.use_backface_culling = True
    return mat


# --- Luces de Cycles ---------------------------------------------------------------------------

def crear_luces(luminarias, f):
    """Una luz de área por luminaria, justo delante del difusor y mirando hacia fuera de él."""
    luces = []
    for i, l in enumerate(luminarias):
        datos = bpy.data.lights.new(f"luz_{i}", "AREA")
        datos.shape = "RECTANGLE"
        datos.size = l["largo"] * 0.95
        datos.size_y = l["ancho"] * 0.9
        datos.color = COLOR_LUZ
        potencia = f["potencia_luminaria_w"] * (l["largo"] * l["ancho"]) / (f["largo_luminaria_m"] * f["ancho_luminaria_m"])
        datos.energy = potencia
        luz = bpy.data.objects.new(f"luz_{i}", datos)
        bpy.context.scene.collection.objects.link(luz)
        luz.location = g2b(l["centro"] + l["normal"] * 0.004)
        # La luz de área emite hacia su −Z local: −Z = normal del difusor; X = largo.
        z = -g2b(l["normal"]).normalized()
        x = g2b(l["eje_u"]).normalized()
        y = z.cross(x)
        from mathutils import Matrix
        luz.matrix_world = Matrix.Translation(luz.location) @ Matrix((
            (x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))
        luz.visible_camera = False
        luces.append(luz)
    return luces


def preparar_cycles(muestras):
    escena = bpy.context.scene
    escena.render.engine = "CYCLES"
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        for tipo in ("METAL", "OPTIX", "CUDA", "HIP", "ONEAPI"):
            try:
                prefs.compute_device_type = tipo
                break
            except TypeError:
                continue
        prefs.get_devices()
        usadas = 0
        for d in prefs.devices:
            d.use = d.type != "CPU" or len(prefs.devices) == 1
            usadas += d.use and d.type != "CPU"
        escena.cycles.device = "GPU" if usadas else "CPU"
    except Exception:
        escena.cycles.device = "CPU"
    escena.cycles.samples = muestras
    escena.cycles.use_denoising = False
    escena.cycles.max_bounces = 6
    escena.cycles.diffuse_bounces = 4
    escena.cycles.glossy_bounces = 2
    escena.view_settings.view_transform = "AgX"
    escena.view_settings.look = "None"
    if escena.world is None:
        escena.world = bpy.data.worlds.new("taller")
    escena.world.color = (0.0, 0.0, 0.0)


# --- UV y horneado -----------------------------------------------------------------------------

def desenvolver(objeto, atlas_px):
    """Un único atlas para toda la cabina, con la misma densidad de texels en todo (la rejilla,
    el triple: se ve de cerca y tiene detalle fino)."""
    with _contexto():
        seleccionar([objeto], objeto)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(30), island_margin=0.0, area_weight=0.0,
                                 correct_aspect=True, scale_to_bounds=False)
        bm = bmesh.from_edit_mesh(objeto.data)
        uv = bm.loops.layers.uv.active
        capa = bm.faces.layers.float.get("densidad")
        for cara in bm.faces:
            d = cara[capa] if capa is not None else 1.0
            if d != 1.0:
                centro = sum((l[uv].uv for l in cara.loops), Vector((0, 0))) / len(cara.loops)
                for l in cara.loops:
                    l[uv].uv = centro + (l[uv].uv - centro) * d
        bmesh.update_edit_mesh(objeto.data)
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(udim_source="CLOSEST_UDIM", rotate=True, scale=True,
                                margin_method="FRACTION", margin=8.0 / atlas_px, shape_method="AABB")
        bpy.ops.object.mode_set(mode="OBJECT")


def hornear(objeto, atlas_px, muestras):
    """Hornea la luz difusa completa (directa + indirecta, con el color) en una imagen de coma
    flotante. Devuelve la imagen."""
    imagen = bpy.data.images.new("horneado", atlas_px, atlas_px, alpha=True, float_buffer=True)
    imagen.generated_color = (0, 0, 0, 0)
    for mat in objeto.data.materials:
        nodos = mat.node_tree.nodes
        tex = nodos.new("ShaderNodeTexImage")
        tex.image = imagen
        tex.name = "destino_horneado"
        nodos.active = tex
    preparar_cycles(muestras)
    escena = bpy.context.scene
    escena.render.bake.use_pass_direct = True
    escena.render.bake.use_pass_indirect = True
    escena.render.bake.use_pass_color = True
    with _contexto():
        seleccionar([objeto], objeto)
        bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT", "COLOR"},
                            margin=max(8, atlas_px // 256), margin_type="EXTEND", use_clear=True,
                            target="IMAGE_TEXTURES")
    for mat in objeto.data.materials:
        nodos = mat.node_tree.nodes
        nodos.remove(nodos["destino_horneado"])
    return imagen


def _a_srgb(x):
    return np.where(x <= 0.0031308, 12.92 * x, 1.055 * np.power(np.maximum(x, 0.0031308), 1 / 2.4) - 0.055)


def atlas_final(imagen, f, nombre, ruta_png):
    """Lleva la luz horneada al brillo medio de la ficha, la guarda en sRGB (8 bits) y devuelve
    (imagen, factor de exposición)."""
    n = imagen.size[0]
    px = np.empty(n * n * 4, dtype=np.float32)
    imagen.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    luminancia = px[:, :3] @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    ocupado = px[:, 3] > 0.5
    media = float(luminancia[ocupado].mean()) if ocupado.any() else 1.0
    factor = f["exposicion_media_atlas"] / max(media, 1e-6)
    rgb = np.clip(px[:, :3] * factor, 0.0, 1.0)
    salida = np.ones((n * n, 4), dtype=np.float32)
    salida[:, :3] = _a_srgb(rgb)
    final = bpy.data.images.new(nombre, n, n, alpha=False, float_buffer=False)
    final.colorspace_settings.name = "sRGB"
    final.pixels.foreach_set(salida.ravel())
    ruta_png.parent.mkdir(parents=True, exist_ok=True)
    final.filepath_raw = str(ruta_png)
    final.file_format = "PNG"
    final.save()
    return final, factor


def materiales_finales(objeto, atlas, f):
    """Deja dos materiales: «cabina» (el atlas, que Godot dibuja sin sombreado) y «luminaria»."""
    cabina = bpy.data.materials.new("cabina")
    nodos, enlaces, bsdf = _nodos(cabina)
    tex = nodos.new("ShaderNodeTexImage")
    tex.image = atlas
    tex.interpolation = "Linear"
    enlaces.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    # Para las capturas de Blender: el atlas se ve tal cual (emisión), como en Godot.
    enlaces.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.0
    bsdf.inputs["Roughness"].default_value = 1.0
    cabina.use_backface_culling = True
    luminaria = bpy.data.materials.new("luminaria")
    _, _, b2 = _nodos(luminaria)
    b2.inputs["Base Color"].default_value = (*COLOR_LUZ, 1.0)
    b2.inputs["Emission Color"].default_value = (*COLOR_LUZ, 1.0)
    b2.inputs["Emission Strength"].default_value = f["energia_luminarias"]
    luminaria.use_backface_culling = True
    malla = objeto.data
    indice_lum = next((i for i, m in enumerate(malla.materials) if m.name == "hornear_luminaria"), None)
    indices = np.empty(len(malla.polygons), dtype=np.int32)
    malla.polygons.foreach_get("material_index", indices)
    nuevos = np.where(indices == indice_lum, 1, 0).astype(np.int32)
    malla.materials.clear()
    malla.materials.append(cabina)
    malla.materials.append(luminaria)
    malla.polygons.foreach_set("material_index", nuevos)
    malla.update()
    # Atributo de densidad: solo servía para el atlas.
    if "densidad" in malla.attributes:
        malla.attributes.remove(malla.attributes["densidad"])


def triangulos(objeto):
    objeto.data.calc_loop_triangles()
    return len(objeto.data.loop_triangles)


def exportar(objeto, ruta):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    with _contexto():
        seleccionar([objeto], objeto)
        bpy.ops.export_scene.gltf(filepath=str(ruta), export_format="GLB", use_selection=True,
                                  export_yup=True, export_apply=True, export_texcoords=True,
                                  export_normals=True, export_materials="EXPORT",
                                  export_image_format="AUTO", export_animations=False,
                                  export_lights=False, export_cameras=False)


# --- Renders -----------------------------------------------------------------------------------

def camara(nombre, posicion_godot, mirar_a_godot, lente_mm=16.0):
    datos = bpy.data.cameras.new(nombre)
    datos.lens = lente_mm
    datos.clip_start = 0.02
    cam = bpy.data.objects.new(nombre, datos)
    bpy.context.scene.collection.objects.link(cam)
    cam.location = g2b(posicion_godot)
    direccion = g2b(mirar_a_godot) - cam.location
    cam.rotation_euler = direccion.to_track_quat("-Z", "Y").to_euler()
    return cam


def renderizar(cam, ruta, muestras, ancho=1600, alto=1000):
    escena = bpy.context.scene
    escena.camera = cam
    escena.render.resolution_x = ancho
    escena.render.resolution_y = alto
    escena.render.resolution_percentage = 100
    escena.cycles.samples = muestras
    escena.cycles.use_denoising = False
    escena.cycles.max_bounces = 0  # solo lo que emite cada superficie: el atlas, como en Godot
    escena.render.image_settings.file_format = "PNG"
    escena.render.image_settings.color_depth = "8"
    escena.render.filepath = str(ruta)
    ruta.parent.mkdir(parents=True, exist_ok=True)
    with _contexto():
        bpy.ops.render.render(write_still=True)


# Centro de la pieza (Cabina, PuntoPieza): desde ahí se renderiza la panorámica de reflejos.
PUNTO_PANORAMICA = (1.0, 1.3, 0.0)

VISTAS = {
    # nombre: (posición, punto al que mira, lente) en ejes de Godot. La pieza está en (1, 1.3, 0)
    # y el alumno en (0.1, 0, 0) mirándola: «alumno» es lo que ve al pintar.
    "alumno": ((-0.6, 1.65, 0.0), (3.5, 1.3, 0.0), 14.0),
    "puerta": ((2.6, 1.6, 1.2), (-3.5, 1.2, -0.3), 14.0),
    "lateral": ((-1.0, 1.5, 1.7), (-2.0, 1.4, -2.0), 16.0),
    "techo": ((0.0, 1.0, 1.4), (1.2, 2.8, -1.0), 12.0),
}


def renderizar_capturas(sufijo, muestras=16, escala=1.0):
    """Capturas con el atlas tal cual (como se verá en Godot, sin luces): docs/capturas/."""
    for nombre, (pos, mira, lente) in VISTAS.items():
        cam = camara(f"cam_{nombre}", pos, mira, lente)
        renderizar(cam, CAPTURAS / f"cabina-{nombre}{sufijo}.png", muestras,
                   int(1600 * escala), int(1000 * escala))


def renderizar_panoramica(f, ruta, muestras):
    """Panorámica 360° equirectangular desde el centro de la pieza, en HDR (EXR), con los materiales
    finales: las luminarias quedan muy por encima del blanco (energia_luminarias), que es lo que el
    barniz necesita para reflejarlas."""
    escena = bpy.context.scene
    datos = bpy.data.cameras.new("panoramica")
    datos.type = "PANO"
    datos.panorama_type = "EQUIRECTANGULAR"
    datos.clip_start = 0.02
    cam = bpy.data.objects.new("panoramica", datos)
    escena.collection.objects.link(cam)
    cam.location = g2b(PUNTO_PANORAMICA)
    # Godot lee una panorámica así (PanoramaSkyMaterial, sky.glsl): u = atan(x, −z) / 2π, con
    # u = 0 hacia −Z y u = ¼ hacia +X; v = acos(y) / π. Con la cámara panorámica de Cycles girada
    # (90°, 0, 180°) sale igual (comprobado con esferas de colores en ±X, ±Z y +Y).
    cam.rotation_euler = (math.pi / 2, 0.0, math.pi)
    escena.camera = cam
    escena.render.resolution_x = 2048
    escena.render.resolution_y = 1024
    escena.render.resolution_percentage = 100
    escena.cycles.samples = muestras
    escena.cycles.use_denoising = False
    escena.cycles.max_bounces = 0  # solo lo que emite cada superficie (atlas y luminarias)
    escena.render.image_settings.file_format = "OPEN_EXR"
    escena.render.image_settings.color_depth = "16"
    escena.render.image_settings.exr_codec = "ZIP"  # Godot no lee DWAA
    escena.render.filepath = str(ruta)
    with _contexto():
        bpy.ops.render.render(write_still=True)
    escena.render.image_settings.file_format = "PNG"


# --- Principal ---------------------------------------------------------------------------------

def opciones():
    argumentos = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    forzadas = globals().get("OPCIONES_CABINA", [])
    argumentos = list(forzadas) + argumentos
    o = dict(solo=None, panoramica=True, muestras=None, previa=False)
    i = 0
    while i < len(argumentos):
        a = argumentos[i]
        if a == "--solo":
            o["solo"] = argumentos[i + 1]
            i += 1
        elif a == "--sin-panoramica":
            o["panoramica"] = False
        elif a == "--muestras":
            o["muestras"] = int(argumentos[i + 1])
            i += 1
        elif a == "--vista-previa":
            o["previa"] = True
        i += 1
    return o


def generar(f, nivel, o):
    """Modela, hornea y exporta una versión. Devuelve un resumen."""
    t0 = time.time()
    vaciar_escena()
    cabina, luminarias = modelar(f, nivel)
    tris = triangulos(cabina)
    maximo = f[f"triangulos_max_{nivel}"]
    if tris > maximo:
        raise RuntimeError(f"La versión {nivel} tiene {tris} triángulos (máximo {maximo}).")
    atlas_px = f[f"atlas_px_{nivel}"]
    muestras = o["muestras"] or f["muestras_horneado"]
    if o["previa"]:
        atlas_px //= 4
        muestras = min(muestras, 32)
    desenvolver(cabina, atlas_px)
    # La luz sale de luces de área delante de cada difusor; el difusor no emite al hornear (no se
    # hornea: Godot lo pinta de un color).
    crear_luces(luminarias, f)
    imagen = hornear(cabina, atlas_px, muestras)
    t_horneado = time.time() - t0
    ruta_glb = ruta_res(f[f"ruta_glb_{nivel}"])
    atlas, factor = atlas_final(imagen, f, f"cabina_{nivel}_atlas",
                                Path(bpy.app.tempdir or "/tmp") / f"cabina_{nivel}_atlas.png")
    materiales_finales(cabina, atlas, f)
    for luz in [ob for ob in bpy.data.objects if ob.type == "LIGHT"]:
        luz.hide_render = True
    exportar(cabina, ruta_glb)
    panoramica = None
    if o["panoramica"] and nivel == "pc" and not o["previa"]:
        # Con los materiales finales (el atlas y las luminarias con el brillo de Godot): el barniz
        # refleja exactamente la cabina que se ve.
        panoramica = ruta_res(f["ruta_panoramica"])
        renderizar_panoramica(f, panoramica, 32)
    if nivel == "pc" or o["solo"] == "pico":
        renderizar_capturas("" if nivel == "pc" else "-pico", escala=0.5 if o["previa"] else 1.0)
    return dict(nivel=nivel, triangulos=tris, materiales=len(cabina.data.materials), atlas_px=atlas_px,
                muestras=muestras, exposicion=factor, segundos=round(time.time() - t0, 1),
                segundos_horneado=round(t_horneado, 1), glb=str(ruta_glb),
                panoramica=str(panoramica) if panoramica else None)


def main():
    f = leer_ficha(FICHA)
    o = opciones()
    niveles = [o["solo"]] if o["solo"] else ["pico", "pc"]
    resumen = [generar(f, nivel, o) for nivel in niveles]
    for r in resumen:
        print("[cabina]", r)
    return resumen


if __name__ == "__main__" or globals().get("EJECUTAR_CABINA"):
    RESUMEN_CABINA = main()
