#!/usr/bin/env python3
"""Convierte el STL de la pistola en los .glb del simulador (PC y Pico).

Lo normal es lanzarlo con tools/convertir_pistola.sh (que prepara las librerías).
Lee data/modelo_pistola/por_defecto.tres y:
  1. Carga el STL y suelda vértices.
  2. Pasa los ejes del STL (Z arriba, boquilla hacia −Y) a los de Godot (+Y arriba, −Z delante),
     aplica el factor de escala y mueve el origen al punto de agarre.
  3. Decima (simplifica) conservando la silueta: una versión para PC y otra para Pico.
  4. Suaviza las normales por ángulo (sin facetas, pero con aristas vivas donde las hay).
  5. Reparte las caras en dos materiales PBR: cuerpo (grafito metálico) y taza (aluminio claro).
  6. Escribe los .glb, la punta de la boquilla en el .tres y en gun/pistola.tscn, y la imagen de
     perfil docs/capturas/pistola-perfil.png.

Uso: tools/convertir_pistola.sh [--sin-imagen]
"""
import argparse
import re
import sys
from pathlib import Path

import fast_simplification
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import trimesh
from scipy.spatial import cKDTree
from matplotlib.collections import PolyCollection
from trimesh.visual.material import PBRMaterial

RAIZ = Path(__file__).resolve().parent.parent
FICHA = RAIZ / "data/modelo_pistola/por_defecto.tres"
ESCENA = RAIZ / "gun/pistola.tscn"
IMAGEN = RAIZ / "docs/capturas/pistola-perfil.png"

# Material del cuerpo y de la taza (PBR simple, sin texturas ni marcas).
MATERIAL_CUERPO = dict(name="grafito_metalico", baseColorFactor=[0.16, 0.17, 0.19, 1.0],
                       metallicFactor=0.9, roughnessFactor=0.38)
MATERIAL_TAZA = dict(name="aluminio_taza", baseColorFactor=[0.78, 0.80, 0.82, 1.0],
                     metallicFactor=0.85, roughnessFactor=0.32)

# Distancia máxima (en unidades del STL) entre vértices para tomar como "punta" la zona más adelantada.
RADIO_PUNTA_STL = 0.05


# --- Lectura y escritura de la ficha (.tres de texto) --------------------------------------------

def _numeros(texto):
    return [float(n) for n in re.findall(r"-?\d+(?:\.\d+)?(?:e-?\d+)?", texto)]


def leer_ficha(ruta):
    """Devuelve {campo: valor} con floats, enteros, bool, cadenas y Vector3 como tuplas."""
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
        if valor.startswith("Vector3("):
            datos[clave] = tuple(_numeros(valor[len("Vector3("):]))
        elif valor in ("true", "false"):
            datos[clave] = valor == "true"
        elif valor.startswith('"'):
            datos[clave] = valor.strip('"')
        elif re.fullmatch(r"-?\d+", valor):
            datos[clave] = int(valor)
        else:
            datos[clave] = float(valor)
    return datos


def _numero_tres(x):
    texto = f"{x:.5f}".rstrip("0").rstrip(".")
    return "0" if texto in ("", "-0") else texto


def escribir_vector_en_ficha(ruta, campo, vector):
    contenido = ruta.read_text(encoding="utf-8")
    nuevo = f"{campo} = Vector3({', '.join(_numero_tres(c) for c in vector)})"
    contenido, n = re.subn(rf"^{campo} = Vector3\(.*\)$", nuevo, contenido, flags=re.M)
    if n != 1:
        sys.exit(f"No encuentro la línea '{campo}' en {ruta}")
    ruta.write_text(contenido, encoding="utf-8")


def escribir_punta_en_escena(ruta, punta):
    """Cambia solo el origen de PuntaBoquilla en pistola.tscn (la base girada se conserva)."""
    contenido = ruta.read_text(encoding="utf-8")
    patron = re.compile(r'(\[node name="PuntaBoquilla" type="Marker3D" parent="\."\]\ntransform = Transform3D\()'
                        r'([^)]*?)(?:, *-?[\d.e-]+, *-?[\d.e-]+, *-?[\d.e-]+)(\))')
    nuevo, n = patron.subn(lambda m: f"{m.group(1)}{m.group(2)}, {', '.join(_numero_tres(c) for c in punta)}{m.group(3)}",
                           contenido)
    if n != 1:
        sys.exit("No encuentro el nodo PuntaBoquilla en gun/pistola.tscn")
    ruta.write_text(nuevo, encoding="utf-8")


# --- Geometría ---------------------------------------------------------------------------------

# STL (x, y, z) → Godot (−x, z, y): Z arriba pasa a +Y y el frente (−Y) pasa a −Z. Es un giro
# (determinante +1), no un espejo: el sentido de las caras no cambia.
EJES = np.array([[-1.0, 0.0, 0.0], [0.0, 0.0, 1.0], [0.0, 1.0, 0.0]])


def a_godot(puntos_stl, factor, agarre_stl):
    return (puntos_stl - agarre_stl) @ EJES.T * factor


def cargar_stl(ruta):
    malla = trimesh.load(ruta, process=False, force="mesh")
    malla.merge_vertices()
    malla.remove_unreferenced_vertices()
    return malla


def decimar(vertices, caras, maximo):
    """Reduce hasta quedar por debajo de 'maximo' triángulos (cuádricas: conserva la silueta)."""
    objetivo = int(maximo * 0.96)
    v, f = fast_simplification.simplify(vertices.astype(np.float32), caras.astype(np.int32),
                                        target_count=objetivo, agg=7)
    return v.astype(np.float64), f.astype(np.int64)


def normales_suavizadas(vertices, caras, original, angulo_grados):
    """Normales por esquina, sin facetas pero con las aristas vivas del original.

    La malla decimada tiene triángulos irregulares y sus propias normales salen "granulosas".
    Por eso cada esquina toma la normal suave del vértice más cercano de la malla original
    (la de 748.572 triángulos). Si esa normal forma con la cara más de 'angulo_grados', la arista
    es viva (borde de la taza, del gatillo…) y la esquina se queda con la normal plana de la cara.
    Devuelve (vértices, caras, normales) con los vértices duplicados donde hace falta, para que
    el .glb lleve una normal por vértice."""
    p0, p1, p2 = (vertices[caras[:, i]] for i in range(3))
    cruz = np.cross(p1 - p0, p2 - p0)
    normal_cara = cruz / np.maximum(np.linalg.norm(cruz, axis=1), 1e-30)[:, None]
    _, cercano = cKDTree(original.vertices).query(vertices[caras.reshape(-1)])
    suave = original.vertex_normals[cercano].reshape(-1, 3, 3)
    parecida = np.einsum("fcj,fj->fc", suave, normal_cara) >= np.cos(np.radians(angulo_grados))
    por_esquina = np.where(parecida[:, :, None], suave, normal_cara[:, None, :])

    # Un vértice nuevo por cada (vértice, normal) distinto.
    claves = np.concatenate([caras.reshape(-1, 1), np.round(por_esquina.reshape(-1, 3), 3)], axis=1)
    unicas, indice = np.unique(claves, axis=0, return_inverse=True)
    vertices_nuevos = vertices[unicas[:, 0].astype(np.int64)]
    normales = unicas[:, 1:4]
    normales = normales / np.maximum(np.linalg.norm(normales, axis=1), 1e-30)[:, None]
    return vertices_nuevos, indice.reshape(-1, 3), normales


def punta_de_la_malla(vertices_godot):
    """Punto más adelantado (−Z): centro de los vértices que están a menos de RADIO_PUNTA de él."""
    z_min = vertices_godot[:, 2].min()
    cerca = vertices_godot[vertices_godot[:, 2] < z_min + RADIO_PUNTA_STL * 0.0162]
    centro = cerca.mean(axis=0)
    centro[2] = z_min
    return centro


def partir_en_materiales(vertices, caras, normales, punto_plano, normal_plano):
    """Cuerpo y taza como dos mallas. La taza son las caras cuyo centro cae del lado de la normal
    del plano. Las normales se calcularon antes de partir: la unión no se nota."""
    centros = vertices[caras].mean(axis=1)
    es_taza = (centros - punto_plano) @ normal_plano > 0.0
    partes = []
    for mascara, material in ((~es_taza, MATERIAL_CUERPO), (es_taza, MATERIAL_TAZA)):
        sub = caras[mascara]
        usados, nuevo = np.unique(sub, return_inverse=True)
        malla = trimesh.Trimesh(vertices=vertices[usados], faces=nuevo.reshape(-1, 3),
                                vertex_normals=normales[usados], process=False)
        malla.visual = trimesh.visual.TextureVisuals(material=PBRMaterial(**material))
        partes.append(malla)
    return partes  # [cuerpo, taza]


def exportar(partes, ruta):
    escena = trimesh.Scene()
    escena.add_geometry(partes[0], node_name="Cuerpo", geom_name="Cuerpo")
    escena.add_geometry(partes[1], node_name="Taza", geom_name="Taza")
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_bytes(escena.export(file_type="glb"))


# --- Imagen de perfil --------------------------------------------------------------------------

def dibujar_perfil(partes, punta, ficha, ruta):
    """Vista lateral (la pistola apunta a la izquierda), con la boquilla, el agarre y una regla."""
    fig, ax = plt.subplots(figsize=(9, 10), dpi=100)
    for malla, color in zip(partes, ((0.30, 0.32, 0.36), (0.72, 0.74, 0.77))):
        v, f = malla.vertices, malla.faces
        tri = v[f]
        n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        n /= np.maximum(np.linalg.norm(n, axis=1), 1e-30)[:, None]
        # Se ven las caras que miran al observador (+X); más claras cuanto más de frente.
        visibles = n[:, 0] > 0
        luz = 0.45 + 0.55 * np.clip(n[visibles, 0], 0, 1)
        orden = np.argsort(tri[visibles][:, :, 0].mean(axis=1))
        poligonos = tri[visibles][orden][:, :, [2, 1]] * 100.0  # (Z, Y) en cm
        colores = np.clip(np.outer(luz[orden], color) / 0.8, 0, 1)
        ax.add_collection(PolyCollection(poligonos, facecolors=colores, edgecolors="none"))
    ax.plot(*(punta[[2, 1]] * 100), "o", color="#e00000", markersize=11, markerfacecolor="none", markeredgewidth=2.5)
    ax.annotate("PuntaBoquilla\n(%.1f cm delante, %.1f cm arriba del agarre)" % (-punta[2] * 100, punta[1] * 100),
                xy=punta[[2, 1]] * 100, xytext=(punta[2] * 100 - 9, punta[1] * 100 + 6),
                color="#e00000", fontsize=11, arrowprops=dict(arrowstyle="->", color="#e00000"))
    ax.plot(0, 0, "+", color="#0050e0", markersize=16, markeredgewidth=2.5)
    ax.annotate("Agarre (origen)", xy=(0, 0), xytext=(3, -5), color="#0050e0", fontsize=11,
                arrowprops=dict(arrowstyle="->", color="#0050e0"))
    ax.annotate("", xy=(1.0, 0), xytext=(1.0, 0), arrowprops=None)
    ax.set_aspect("equal")
    ax.set_xlim(-12, 8)
    ax.set_ylim(-9, 18)
    ax.set_xlabel("← delante (−Z)      atrás →       [cm]")
    ax.set_ylabel("arriba (+Y)  [cm]")
    ax.grid(True, alpha=0.35)
    ax.set_title("Pistola, vista de perfil (escala %s m por unidad del STL)" % ficha["factor_escala_m_por_unidad"])
    ruta.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(ruta, bbox_inches="tight")
    plt.close(fig)


# --- Programa ----------------------------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sin-imagen", action="store_true", help="no genera la imagen de perfil")
    args = ap.parse_args()

    ficha = leer_ficha(FICHA)
    factor = ficha["factor_escala_m_por_unidad"]
    agarre = np.array(ficha["agarre_stl"])
    ruta_stl = RAIZ / ficha["ruta_stl"].removeprefix("res://")

    stl = cargar_stl(ruta_stl)
    print(f"STL: {len(stl.faces)} triángulos, {len(stl.vertices)} vértices soldados, "
          f"medidas {np.round(stl.extents, 3)} unidades")
    godot = a_godot(stl.vertices, factor, agarre)
    original = trimesh.Trimesh(vertices=godot, faces=stl.faces, process=False)
    medidas = godot.max(axis=0) - godot.min(axis=0)
    print(f"Con factor {factor}: ancho {medidas[0]*100:.1f} cm, alto con taza {medidas[1]*100:.1f} cm, "
          f"largo total {medidas[2]*100:.1f} cm")
    taza_plano = (a_godot(np.array(ficha["taza_plano_punto_stl"]), factor, agarre),
                  np.array(ficha["taza_plano_normal_stl"]) @ EJES.T)
    taza_plano = (taza_plano[0], taza_plano[1] / np.linalg.norm(taza_plano[1]))

    # Largo sin taza: de la boquilla a lo más atrasado de lo que queda por debajo del plano.
    centros = godot[stl.faces].mean(axis=1)
    sin_taza = np.unique(stl.faces[(centros - taza_plano[0]) @ taza_plano[1] <= 0.0])
    z_cuerpo = godot[sin_taza][:, 2]
    print(f"Largo sin taza (boquilla → pomos traseros): {(z_cuerpo.max() - z_cuerpo.min())*100:.1f} cm")

    punta = None
    partes_por_version = {}
    for version, clave_max, clave_ruta in (("PC", "triangulos_max_pc", "ruta_glb_pc"),
                                           ("Pico", "triangulos_max_pico", "ruta_glb_pico")):
        v, f = decimar(godot, stl.faces, ficha[clave_max])
        v, f, n = normales_suavizadas(v, f, original, ficha["angulo_suavizado_grados"])
        partes = partir_en_materiales(v, f, n, *taza_plano)
        ruta = RAIZ / ficha[clave_ruta].removeprefix("res://")
        exportar(partes, ruta)
        triangulos = sum(len(p.faces) for p in partes)
        print(f"{version}: {triangulos} triángulos (máximo {ficha[clave_max]}), {sum(len(p.vertices) for p in partes)} "
              f"vértices, cuerpo {len(partes[0].faces)} + taza {len(partes[1].faces)} → {ruta.relative_to(RAIZ)} "
              f"({ruta.stat().st_size/1024:.0f} KB)")
        partes_por_version[version] = partes
        if version == "PC":
            punta = punta_de_la_malla(np.concatenate([p.vertices for p in partes]))

    if ficha["punta_manual"]:
        punta = np.array(ficha["punta_boquilla_m"])
        print(f"Punta de la boquilla (manual, de la ficha): {np.round(punta, 4)} m")
    else:
        escribir_vector_en_ficha(FICHA, "punta_boquilla_m", punta)
        print(f"Punta de la boquilla (de la malla): {np.round(punta, 4)} m → ficha")
    escribir_punta_en_escena(ESCENA, punta)

    if not args.sin_imagen:
        dibujar_perfil(partes_por_version["PC"], punta, ficha, IMAGEN)
        print(f"Imagen: {IMAGEN.relative_to(RAIZ)}")


if __name__ == "__main__":
    main()
