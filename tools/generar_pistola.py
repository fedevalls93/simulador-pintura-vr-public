#!/usr/bin/env python3
"""Genera la pistola aerográfica del simulador (obra propia, sin modelos de terceros).

Construye una pistola HVLP de gravedad genérica a partir de piezas simples (torneados y
barridos), con las medidas de data/modelo_pistola/por_defecto.tres, y escribe dos .glb:

    assets/pistola/pistola_pc.glb    (PC, más segmentos)
    assets/pistola/pistola_pico.glb  (APK de las Pico, menos segmentos)

Ejes y unidades del .glb (los que espera gun/modelo_pistola.gd): metros, +Y arriba,
−Z hacia delante (hacia donde pulveriza) y origen en el agarre del mango.

Dos mallas: "Cuerpo" (grafito metálico) y "Taza" (aluminio). Cada material lleva un mapa de
normales pequeño generado aquí (rugosidad fina del metal). No hay texturas de color ni marcas.

Uso (desde la raíz del proyecto; necesita Python 3 con numpy):
    python3 tools/generar_pistola.py
Después, abrir el proyecto en Godot (o tools/check.sh) para que importe los .glb.
"""

from __future__ import annotations

import json
import math
import re
import struct
import sys
import zlib
from pathlib import Path

import numpy as np

RAIZ = Path(__file__).resolve().parent.parent
FICHA = RAIZ / "data" / "modelo_pistola" / "por_defecto.tres"

# Calidades: segmentos alrededor de cada torneado y puntos de cada sección barrida. El lado del mapa
# de normales y el máximo de triángulos salen de la ficha (textura_px_*, triangulos_max_*).
CALIDADES = {
	"pc": {"segmentos": 64, "seccion": 32},
	"pico": {"segmentos": 18, "seccion": 12},
}


# --- Lectura de la ficha ------------------------------------------------------------------

def leer_ficha() -> dict:
	"""Lee de la ficha .tres los valores que fijan la geometría (punta, boca de la taza…)."""
	texto = FICHA.read_text(encoding="utf-8")
	valores: dict = {}
	for linea in texto.splitlines():
		m = re.match(r"^(\w+)\s*=\s*(.+)$", linea.strip())
		if not m:
			continue
		clave, bruto = m.group(1), m.group(2).strip()
		v = re.match(r"Vector3\(([^)]*)\)", bruto)
		if v:
			valores[clave] = np.array([float(x) for x in v.group(1).split(",")])
		elif re.match(r"^-?[0-9.]+$", bruto):
			valores[clave] = float(bruto)
		elif bruto.startswith('"'):
			valores[clave] = bruto.strip('"')
	return valores


# --- Mallas -------------------------------------------------------------------------------

class Malla:
	"""Acumula triángulos con normales y UV (un vértice por esquina de cada parte)."""

	def __init__(self) -> None:
		self.pos: list[np.ndarray] = []
		self.nor: list[np.ndarray] = []
		self.uv: list[np.ndarray] = []
		self.idx: list[np.ndarray] = []
		self._n = 0

	def anadir(self, pos, nor, uv, idx) -> None:
		pos = np.asarray(pos, dtype=np.float64).reshape(-1, 3)
		nor = np.asarray(nor, dtype=np.float64).reshape(-1, 3)
		largo = np.linalg.norm(nor, axis=1, keepdims=True)
		nor = nor / np.where(largo < 1e-12, 1.0, largo)
		self.pos.append(pos)
		self.nor.append(nor)
		self.uv.append(np.asarray(uv, dtype=np.float64).reshape(-1, 2))
		self.idx.append(np.asarray(idx, dtype=np.int64).reshape(-1) + self._n)
		self._n += len(pos)

	def arrays(self):
		return (np.concatenate(self.pos).astype(np.float32), np.concatenate(self.nor).astype(np.float32),
				np.concatenate(self.uv).astype(np.float32), np.concatenate(self.idx).astype(np.uint32))

	def triangulos(self) -> int:
		return sum(len(i) for i in self.idx) // 3


def base_eje(eje) -> np.ndarray:
	"""Matriz 3×3 cuyas columnas (a, b, eje) forman una base ortonormal con el eje dado."""
	e = np.asarray(eje, dtype=np.float64)
	e = e / np.linalg.norm(e)
	aux = np.array([0.0, 1.0, 0.0]) if abs(e[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
	a = np.cross(aux, e)
	a /= np.linalg.norm(a)
	b = np.cross(e, a)
	return np.column_stack([a, b, e])


def tornear(malla: Malla, tramos, centro, eje, segmentos: int, plano: bool = False, fase: float = 0.0) -> None:
	"""Superficie de revolución. Cada tramo es una lista de (radio, altura sobre el eje); entre tramos
	la arista es viva. El lado exterior queda a la derecha del sentido en que se recorre el tramo
	(subiendo por fuera, bajando por dentro). Con plano=True cada cara lleva su normal (tuercas)."""
	base = base_eje(eje)
	c = np.asarray(centro, dtype=np.float64)
	angulos = fase + np.linspace(0.0, 2.0 * math.pi, segmentos + 1)
	v_acum = 0.0
	for tramo in tramos:
		p = np.asarray(tramo, dtype=np.float64)
		d = np.diff(p, axis=0)
		largo_seg = np.linalg.norm(d, axis=1)
		n_seg = np.column_stack([d[:, 1], -d[:, 0]]) / np.maximum(largo_seg, 1e-12)[:, None]
		n_pts = np.zeros_like(p)
		n_pts[:-1] += n_seg
		n_pts[1:] += n_seg
		v = v_acum + np.concatenate([[0.0], np.cumsum(largo_seg)])
		v_acum = v[-1]
		if plano:
			_tornear_plano(malla, p, n_seg, v, angulos, base, c)
			continue
		pos, nor, uv = [], [], []
		for j, ang in enumerate(angulos):
			radial = base[:, 0] * math.cos(ang) + base[:, 1] * math.sin(ang)
			for i in range(len(p)):
				pos.append(c + radial * p[i, 0] + base[:, 2] * p[i, 1])
				nor.append(radial * n_pts[i, 0] + base[:, 2] * n_pts[i, 1])
				uv.append((j / segmentos, v[i] * 20.0))
		filas = len(p)
		idx = []
		for j in range(segmentos):
			for i in range(filas - 1):
				a, b = j * filas + i, (j + 1) * filas + i
				# Sin triángulos degenerados en el eje (radio 0).
				if p[i, 0] > 1e-9:
					idx += [a, b, a + 1]
				if p[i + 1, 0] > 1e-9:
					idx += [b, b + 1, a + 1]
		malla.anadir(pos, nor, uv, _orientar(idx, pos, nor))


def _tornear_plano(malla, p, n_seg, v, angulos, base, c) -> None:
	pos, nor, uv, idx = [], [], [], []
	segmentos = len(angulos) - 1
	for j in range(segmentos):
		a0, a1 = angulos[j], angulos[j + 1]
		r0 = base[:, 0] * math.cos(a0) + base[:, 1] * math.sin(a0)
		r1 = base[:, 0] * math.cos(a1) + base[:, 1] * math.sin(a1)
		rm = base[:, 0] * math.cos(0.5 * (a0 + a1)) + base[:, 1] * math.sin(0.5 * (a0 + a1))
		for i in range(len(p) - 1):
			n = rm * n_seg[i, 0] + base[:, 2] * n_seg[i, 1]
			esquinas = [c + r0 * p[i, 0] + base[:, 2] * p[i, 1], c + r1 * p[i, 0] + base[:, 2] * p[i, 1],
					c + r1 * p[i + 1, 0] + base[:, 2] * p[i + 1, 1], c + r0 * p[i + 1, 0] + base[:, 2] * p[i + 1, 1]]
			k = len(pos)
			pos += esquinas
			nor += [n] * 4
			uv += [(j / segmentos, v[i] * 20.0), ((j + 1) / segmentos, v[i] * 20.0),
					((j + 1) / segmentos, v[i + 1] * 20.0), (j / segmentos, v[i + 1] * 20.0)]
			idx += [k, k + 1, k + 2, k, k + 2, k + 3]
	malla.anadir(pos, nor, uv, _orientar(idx, pos, nor))


def _orientar(idx, pos, nor):
	"""Da a cada triángulo el sentido de giro que corresponde a su normal (caras frontales hacia fuera)."""
	pos = np.asarray(pos)
	nor = np.asarray(nor)
	t = np.asarray(idx, dtype=np.int64).reshape(-1, 3).copy()
	if len(t) == 0:
		return t.reshape(-1)
	a, b, c = pos[t[:, 0]], pos[t[:, 1]], pos[t[:, 2]]
	cara = np.cross(b - a, c - a)
	media = nor[t[:, 0]] + nor[t[:, 1]] + nor[t[:, 2]]
	# glTF: caras frontales en sentido antihorario (normal geométrica = (b−a)×(c−a)).
	girar = np.einsum("ij,ij->i", cara, media) < 0.0
	t[girar] = t[girar][:, [0, 2, 1]]
	return t.reshape(-1)


def seccion_redondeada(ancho: float, alto: float, n: int, potencia: float = 4.0) -> np.ndarray:
	"""Superelipse (rectángulo de esquinas redondeadas) centrada, n puntos en sentido antihorario."""
	t = np.linspace(0.0, 2.0 * math.pi, n, endpoint=False)
	c, s = np.cos(t), np.sin(t)
	x = 0.5 * ancho * np.sign(c) * np.abs(c) ** (2.0 / potencia)
	y = 0.5 * alto * np.sign(s) * np.abs(s) ** (2.0 / potencia)
	return np.column_stack([x, y])


def barrer(malla: Malla, camino, lateral, anchos, altos, n_seccion: int, potencia: float = 4.0) -> None:
	"""Tubo de sección redondeada a lo largo de un camino (lista de puntos 3D), con tapas.
	`lateral` es el eje X de la sección (constante); el Y de la sección es lateral × tangente."""
	cam = np.asarray(camino, dtype=np.float64)
	lat = np.asarray(lateral, dtype=np.float64)
	lat /= np.linalg.norm(lat)
	tang = np.gradient(cam, axis=0)
	tang /= np.linalg.norm(tang, axis=1, keepdims=True)
	anillos, normales = [], []
	for k in range(len(cam)):
		ex = lat - tang[k] * np.dot(lat, tang[k])
		ex /= np.linalg.norm(ex)
		ey = np.cross(tang[k], ex)
		sec = seccion_redondeada(anchos[k], altos[k], n_seccion, potencia)
		# Normal de la superelipse: perpendicular al contorno.
		d = np.roll(sec, -1, axis=0) - np.roll(sec, 1, axis=0)
		n2 = np.column_stack([d[:, 1], -d[:, 0]])
		anillos.append(cam[k] + sec[:, :1] * ex + sec[:, 1:] * ey)
		normales.append(n2[:, :1] * ex + n2[:, 1:] * ey)
	pos, nor, uv, idx = [], [], [], []
	m = n_seccion + 1
	for k in range(len(cam)):
		for i in range(m):
			pos.append(anillos[k][i % n_seccion])
			nor.append(normales[k][i % n_seccion])
			uv.append((i / n_seccion, k / max(1, len(cam) - 1) * 4.0))
	for k in range(len(cam) - 1):
		for i in range(n_seccion):
			a, b = k * m + i, (k + 1) * m + i
			idx += [a, b, a + 1, b, b + 1, a + 1]
	malla.anadir(pos, nor, uv, _orientar(idx, pos, nor))
	# Tapas planas en los dos extremos.
	for k, signo in ((0, -1.0), (len(cam) - 1, 1.0)):
		centro = cam[k]
		n = tang[k] * signo
		ps = [centro] + list(anillos[k])
		uvs = [(0.5, 0.5)] + [(0.5 + 0.5 * math.cos(2 * math.pi * i / n_seccion),
				0.5 + 0.5 * math.sin(2 * math.pi * i / n_seccion)) for i in range(n_seccion)]
		ix = []
		for i in range(n_seccion):
			ix += [0, 1 + i, 1 + (i + 1) % n_seccion]
		malla.anadir(ps, [n] * len(ps), uvs, _orientar(ix, ps, [n] * len(ps)))


def curva(puntos, n: int) -> np.ndarray:
	"""Curva suave (Catmull-Rom) que pasa por los puntos dados, con n puntos en total."""
	p = np.asarray(puntos, dtype=np.float64)
	p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
	salida = []
	tramos = len(p) - 3
	for k in range(n):
		t = k / (n - 1) * tramos
		i = min(int(t), tramos - 1)
		u = t - i
		p0, p1, p2, p3 = p[i], p[i + 1], p[i + 2], p[i + 3]
		salida.append(0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u
				+ (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3))
	return np.array(salida)


# --- La pistola ---------------------------------------------------------------------------

def construir(ficha: dict, calidad: dict) -> tuple[Malla, Malla]:
	seg = calidad["segmentos"]
	nsec = calidad["seccion"]
	punta = ficha["punta_boquilla_m"]
	y_eje = float(punta[1])  # altura del eje de pulverización sobre el agarre
	z_punta = float(punta[2])
	boca = ficha["boca_deposito_desde_agarre_m"]
	radio_taza_int = float(ficha["radio_deposito_m"])
	alto_taza_int = float(ficha["alto_deposito_m"])

	cuerpo = Malla()
	taza = Malla()
	ADELANTE = np.array([0.0, 0.0, -1.0])
	ARRIBA = np.array([0.0, 1.0, 0.0])
	eje_c = np.array([0.0, y_eje, 0.0])

	def z(d):  # distancia hacia delante desde la punta -> coordenada Z
		return z_punta + d

	# Cabezal: boquilla de fluido, casquillo de aire y anillo de retención, torneados sobre el eje de
	# pulverización y recorridos de la punta hacia atrás (la altura del perfil es la Z).
	ATRAS = -ADELANTE

	def h(zz):
		return zz

	tornear(cuerpo, [
		[(0.0, h(z(0.0))), (0.0026, h(z(0.0))), (0.0032, h(z(0.0012)))],
		[(0.0032, h(z(0.0012))), (0.0034, h(z(0.0045)))],
		[(0.0034, h(z(0.0045))), (0.0062, h(z(0.0052))), (0.0105, h(z(0.0080))), (0.0135, h(z(0.0115))),
			(0.0148, h(z(0.0150)))],
		[(0.0148, h(z(0.0150))), (0.0150, h(z(0.0205)))],
		[(0.0150, h(z(0.0205))), (0.0178, h(z(0.0215))), (0.0186, h(z(0.0235)))],
		[(0.0186, h(z(0.0235))), (0.0186, h(z(0.0335)))],
		[(0.0186, h(z(0.0335))), (0.0172, h(z(0.0350))), (0.0150, h(z(0.0352)))],
		[(0.0150, h(z(0.0352))), (0.0150, h(z(0.0420))), (0.0158, h(z(0.0450)))],
	], eje_c, ATRAS, seg)
	# Estrías del anillo de retención (para agarrarlo con los dedos): costillas finas.
	for k in range(12 if seg > 20 else 6):
		ang = 2 * math.pi * k / (12 if seg > 20 else 6)
		desp = np.array([math.cos(ang), math.sin(ang), 0.0]) * 0.0186
		tornear(cuerpo, [[(0.0, h(z(0.0240))), (0.0013, h(z(0.0245))), (0.0013, h(z(0.0325))), (0.0, h(z(0.0330)))]],
				eje_c + desp, ATRAS, 6 if seg > 20 else 4)
	# Cuernos del casquillo de aire (dan forma al abanico): dos salientes a los lados.
	for lado in (-1.0, 1.0):
		inicio = np.array([lado * 0.0118, y_eje, z(0.0150)])
		fin = np.array([lado * 0.0098, y_eje, z(0.0040)])
		eje_cuerno = fin - inicio
		largo = float(np.linalg.norm(eje_cuerno))
		tornear(cuerpo, [[(0.0, 0.0), (0.0040, 0.0), (0.0042, largo * 0.75), (0.0030, largo * 0.95), (0.0, largo)]],
				inicio, eje_cuerno, seg // 2)

	# Cañón: une el cabezal con el cuerpo.
	tornear(cuerpo, [[(0.0158, h(z(0.0450))), (0.0150, h(z(0.0500))), (0.0150, h(-0.040))]], eje_c, ATRAS, seg)

	# Cuerpo forjado: bloque redondeado a lo largo de Z que une cañón, mango y mandos de atrás.
	z_ini, z_fin = -0.046, 0.030
	camino = np.array([[0.0, 0.0, zz] for zz in np.linspace(z_ini, z_fin, 9)])
	camino[:, 1] = y_eje - 0.006
	alto_cuerpo = [0.034, 0.040, 0.044, 0.046, 0.046, 0.046, 0.045, 0.043, 0.040]
	barrer(cuerpo, camino, [1.0, 0.0, 0.0], [0.027] * 9, alto_cuerpo, nsec, potencia=3.0)
	# Tuerca de entrada de pintura (encima del cuerpo, bajo la taza).
	x_taza, z_taza = float(boca[0]), float(boca[2])
	base_taza = float(boca[1]) - alto_taza_int - 0.006
	tornear(cuerpo, [[(0.0, y_eje + 0.016), (0.0070, y_eje + 0.016), (0.0070, base_taza - 0.012)]],
			[x_taza, 0.0, z_taza], ARRIBA, seg // 2)
	tornear(cuerpo, [[(0.0110, base_taza - 0.016), (0.0110, base_taza - 0.006)],
			[(0.0110, base_taza - 0.006), (0.0, base_taza - 0.006)],
			[(0.0, base_taza - 0.016), (0.0110, base_taza - 0.016)]],
			[x_taza, 0.0, z_taza], ARRIBA, 6, plano=True, fase=math.pi / 6)

	# Mango: barrido de sección redondeada, inclinado hacia atrás por abajo, con hueco para los dedos.
	puntos_mango = [(0.0, y_eje - 0.020, -0.004), (0.0, 0.060, 0.000), (0.0, 0.020, 0.004),
			(0.0, -0.020, 0.010), (0.0, -0.046, 0.015)]
	cam_mango = curva(puntos_mango, 14)[::-1]
	n = len(cam_mango)
	anchos = np.linspace(0.024, 0.026, n)
	profundos = 0.030 + 0.004 * np.sin(np.linspace(0, math.pi, n))
	barrer(cuerpo, cam_mango, [1.0, 0.0, 0.0], anchos, profundos, nsec, potencia=3.0)
	# Apoyo del dorso de la mano (gancho encima del mango, por detrás).
	cam_gancho = curva([(0.0, y_eje - 0.018, 0.020), (0.0, y_eje - 0.030, 0.030), (0.0, y_eje - 0.040, 0.034)], 6)
	barrer(cuerpo, cam_gancho, [1.0, 0.0, 0.0], [0.022] * 6, [0.014, 0.013, 0.012, 0.011, 0.010, 0.009], nsec)

	# Racor de entrada de aire, debajo del mango: tuerca hexagonal y espiga.
	pie = np.array([0.0, 0.0, 0.015])
	tornear(cuerpo, [[(0.0110, -0.058), (0.0110, -0.047)], [(0.0110, -0.047), (0.0, -0.047)],
			[(0.0, -0.058), (0.0110, -0.058)]], pie, ARRIBA, 6, plano=True, fase=math.pi / 6)
	tornear(cuerpo, [[(0.0, -0.074), (0.0050, -0.074), (0.0058, -0.072), (0.0058, -0.067), (0.0070, -0.065),
			(0.0070, -0.061), (0.0060, -0.059), (0.0060, -0.057)]], pie, ARRIBA, seg // 2)

	# Mandos de atrás: aguja de pintura (en el eje) y abanico (encima), con pomos estriados.
	for (yy, radio) in ((y_eje - 0.004, 0.0090), (y_eje + 0.016, 0.0080)):
		tornear(cuerpo, [[(0.0, 0.026), (0.0060, 0.026), (0.0060, 0.036)],
				[(0.0060, 0.036), (radio, 0.037), (radio, 0.054), (radio * 0.8, 0.057), (0.0, 0.057)]],
				[0.0, yy, 0.0], np.array([0.0, 0.0, 1.0]), seg // 2)
	# Regulador de aire lateral (pomo pequeño a la izquierda, bajo los mandos).
	tornear(cuerpo, [[(0.0, 0.010), (0.0055, 0.010), (0.0055, 0.022), (0.0045, 0.024), (0.0, 0.024)]],
			[0.0, 0.010, 0.006], np.array([-1.0, 0.0, 0.0]), seg // 3)

	# Gatillo fijo (el gatillo móvil no se modela: gun/pistola.gd funciona sin nodo "Gatillo").
	cam_gatillo = curva([(0.0, y_eje + 0.004, -0.050), (0.0, y_eje - 0.012, -0.062), (0.0, 0.088, -0.067),
			(0.0, 0.066, -0.064), (0.0, 0.048, -0.054), (0.0, 0.040, -0.044)], 12)
	barrer(cuerpo, cam_gatillo, [1.0, 0.0, 0.0], np.linspace(0.018, 0.016, 12), [0.0075] * 12, nsec // 2 + 2)
	# Eje del gatillo.
	tornear(cuerpo, [[(0.0, -0.016), (0.0035, -0.016), (0.0035, 0.016), (0.0, 0.016)]],
			[0.0, y_eje + 0.004, -0.050], np.array([1.0, 0.0, 0.0]), seg // 4)

	# Taza (depósito de gravedad) abierta por arriba, con la boca donde la espera la rutina de llenado.
	r_ext = radio_taza_int + 0.002
	y_boca = float(boca[1])
	y_fondo_int = y_boca - alto_taza_int
	tornear(taza, [
		[(0.0, base_taza - 0.006), (0.0100, base_taza - 0.006), (0.0140, base_taza - 0.003)],
		[(0.0140, base_taza - 0.003), (r_ext * 0.80, y_fondo_int - 0.002), (r_ext * 0.97, y_fondo_int + 0.012),
			(r_ext, y_fondo_int + 0.025)],
		[(r_ext, y_fondo_int + 0.025), (r_ext, y_boca - 0.004)],
		[(r_ext, y_boca - 0.004), (r_ext + 0.0018, y_boca - 0.003), (r_ext + 0.0022, y_boca - 0.001),
			(r_ext + 0.0012, y_boca + 0.001), (radio_taza_int + 0.0005, y_boca + 0.0005)],
		[(radio_taza_int + 0.0005, y_boca + 0.0005), (radio_taza_int, y_boca - 0.002)],
		[(radio_taza_int, y_boca - 0.002), (radio_taza_int, y_fondo_int + 0.022)],
		[(radio_taza_int, y_fondo_int + 0.022), (radio_taza_int * 0.96, y_fondo_int + 0.010),
			(radio_taza_int * 0.78, y_fondo_int), (0.0, y_fondo_int)],
	], [x_taza, 0.0, z_taza], ARRIBA, seg)
	# Asa de alambre del borde de la taza (para colgarla): un arco sobre la boca.
	cam_asa = np.array([[math.cos(t) * (r_ext + 0.003), y_boca + 0.004 + 0.025 * math.sin(t), 0.0]
			for t in np.linspace(0.0, math.pi, 16)])
	cam_asa += np.array([x_taza, 0.0, z_taza])
	if seg > 20:
		barrer(taza, cam_asa, [0.0, 0.0, 1.0], [0.0024] * 16, [0.0024] * 16, 8, potencia=2.0)
	return cuerpo, taza


# --- Texturas (mapa de normales) -----------------------------------------------------------

def png(rgb: np.ndarray) -> bytes:
	"""PNG RGB de 8 bits, sin librerías externas."""
	alto, ancho, _ = rgb.shape
	filas = b"".join(b"\x00" + rgb[y].astype(np.uint8).tobytes() for y in range(alto))

	def bloque(tipo: bytes, datos: bytes) -> bytes:
		return struct.pack(">I", len(datos)) + tipo + datos + struct.pack(">I", zlib.crc32(tipo + datos) & 0xFFFFFFFF)

	return (b"\x89PNG\r\n\x1a\n" + bloque(b"IHDR", struct.pack(">IIBBBBB", ancho, alto, 8, 2, 0, 0, 0))
			+ bloque(b"IDAT", zlib.compress(filas, 9)) + bloque(b"IEND", b""))


def mapa_normales(px: int, semilla: int, fuerza: float, cepillado: bool) -> bytes:
	"""Rugosidad fina del metal: ruido suave (cepillado en una dirección si cepillado=True)."""
	rng = np.random.default_rng(semilla)
	altura = rng.standard_normal((px, px))
	# Suavizado periódico con la FFT (la textura se repite sin costuras).
	fy = np.fft.fftfreq(px)[:, None]
	fx = np.fft.fftfreq(px)[None, :]
	if cepillado:
		filtro = np.exp(-(fx / 0.004) ** 2 - (fy / 0.15) ** 2)
	else:
		filtro = np.exp(-(fx ** 2 + fy ** 2) / 0.02 ** 2)
	altura = np.real(np.fft.ifft2(np.fft.fft2(altura) * filtro))
	altura /= np.abs(altura).max() + 1e-12
	gx = (np.roll(altura, -1, 1) - np.roll(altura, 1, 1)) * fuerza
	gy = (np.roll(altura, -1, 0) - np.roll(altura, 1, 0)) * fuerza
	n = np.dstack([-gx, -gy, np.ones_like(gx)])
	n /= np.linalg.norm(n, axis=2, keepdims=True)
	return png(np.clip((n * 0.5 + 0.5) * 255.0 + 0.5, 0, 255))


# --- glTF ---------------------------------------------------------------------------------

def escribir_glb(ruta: Path, mallas: list[tuple[str, Malla, dict, bytes]]) -> None:
	binario = bytearray()
	gltf: dict = {
		"asset": {"version": "2.0", "generator": "simulador-pintura-vr tools/generar_pistola.py"},
		"scene": 0, "scenes": [{"nodes": [0]}],
		"nodes": [{"name": "Pistola", "children": []}],
		"meshes": [], "materials": [], "accessors": [], "bufferViews": [], "buffers": [],
		"images": [], "textures": [], "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}],
	}

	def vista(datos: bytes, destino: int | None = None) -> int:
		while len(binario) % 4:
			binario.append(0)
		v = {"buffer": 0, "byteOffset": len(binario), "byteLength": len(datos)}
		if destino is not None:
			v["target"] = destino
		binario.extend(datos)
		gltf["bufferViews"].append(v)
		return len(gltf["bufferViews"]) - 1

	def accesor(arr: np.ndarray, tipo: str, comp: int, destino: int, minmax: bool = False) -> int:
		a = {"bufferView": vista(arr.tobytes(), destino), "componentType": comp, "count": int(arr.shape[0]), "type": tipo}
		if minmax:
			a["min"] = arr.min(axis=0).tolist()
			a["max"] = arr.max(axis=0).tolist()
		gltf["accessors"].append(a)
		return len(gltf["accessors"]) - 1

	for nombre, malla, material, textura in mallas:
		pos, nor, uv, idx = malla.arrays()
		atributos = {
			"POSITION": accesor(pos, "VEC3", 5126, 34962, True),
			"NORMAL": accesor(nor, "VEC3", 5126, 34962),
			"TEXCOORD_0": accesor(uv, "VEC2", 5126, 34962),
		}
		indices = accesor(idx, "SCALAR", 5125, 34963)
		gltf["images"].append({"name": nombre + "_normal", "mimeType": "image/png", "bufferView": vista(textura)})
		gltf["textures"].append({"sampler": 0, "source": len(gltf["images"]) - 1})
		mat = dict(material)
		mat["normalTexture"] = {"index": len(gltf["textures"]) - 1}
		gltf["materials"].append(mat)
		gltf["meshes"].append({"name": nombre, "primitives": [{"attributes": atributos, "indices": indices,
				"material": len(gltf["materials"]) - 1}]})
		gltf["nodes"].append({"name": nombre, "mesh": len(gltf["meshes"]) - 1})
		gltf["nodes"][0]["children"].append(len(gltf["nodes"]) - 1)

	while len(binario) % 4:
		binario.append(0)
	gltf["buffers"].append({"byteLength": len(binario)})
	js = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
	while len(js) % 4:
		js += b" "
	total = 12 + 8 + len(js) + 8 + len(binario)
	with open(ruta, "wb") as f:
		f.write(struct.pack("<III", 0x46546C67, 2, total))
		f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
		f.write(struct.pack("<II", len(binario), 0x004E4942) + bytes(binario))


MATERIAL_CUERPO = {"name": "Cuerpo", "pbrMetallicRoughness": {
	"baseColorFactor": [0.20, 0.21, 0.23, 1.0], "metallicFactor": 0.85, "roughnessFactor": 0.38}}
MATERIAL_TAZA = {"name": "Taza", "pbrMetallicRoughness": {
	"baseColorFactor": [0.78, 0.80, 0.82, 1.0], "metallicFactor": 0.75, "roughnessFactor": 0.30}}


def main() -> int:
	ficha = leer_ficha()
	rutina = (RAIZ / "data" / "rutina" / "por_defecto.tres").read_text(encoding="utf-8")
	for clave in ("boca_deposito_desde_agarre_m", "radio_deposito_m", "alto_deposito_m"):
		m = re.search(r"^" + clave + r"\s*=\s*(.+)$", rutina, re.M)
		if not m:
			print("ERROR: falta %s en data/rutina/por_defecto.tres" % clave, file=sys.stderr)
			return 1
		bruto = m.group(1).strip()
		v = re.match(r"Vector3\(([^)]*)\)", bruto)
		ficha[clave] = np.array([float(x) for x in v.group(1).split(",")]) if v else float(bruto)
	destino = RAIZ / "assets" / "pistola"
	destino.mkdir(parents=True, exist_ok=True)
	limites = {"pc": int(ficha["triangulos_max_pc"]), "pico": int(ficha["triangulos_max_pico"])}
	for nombre, calidad in CALIDADES.items():
		cuerpo, taza = construir(ficha, calidad)
		total = cuerpo.triangulos() + taza.triangulos()
		if total > limites[nombre]:
			print("ERROR: %s tiene %d triángulos (máximo %d)" % (nombre, total, limites[nombre]), file=sys.stderr)
			return 1
		px = int(ficha["textura_px_" + nombre])
		escribir_glb(destino / ("pistola_%s.glb" % nombre), [
			("Cuerpo", cuerpo, MATERIAL_CUERPO, mapa_normales(px, 1, 0.25, False)),
			("Taza", taza, MATERIAL_TAZA, mapa_normales(px, 2, 0.35, True)),
		])
		print("pistola_%s.glb: %d triángulos" % (nombre, total))
	return 0


if __name__ == "__main__":
	sys.exit(main())
