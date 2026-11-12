"""Convierte el STL de la pistola en los .glb del simulador (PC y Pico), con Blender.

Uso (en el Mac, desde la carpeta del proyecto; tarda unos minutos):

    /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender/convertir_pistola.py

Lee data/modelo_pistola/por_defecto.tres y:
  1. Carga el STL (748.572 triángulos) y suelda vértices.
  2. Corrige las proporciones: el modelo comprado tiene el cuerpo corto y la taza enorme, así que
     el cuerpo se escala a tamaño real (factor_escala_m_por_unidad), la taza aparte
     (taza_escala_relativa, alrededor de su unión con el cuello) y se acortan el racor de aire y
     el mango (compresion_racor, compresion_mango). Entre taza y cuerpo hay una franja de
     transición para que la unión no se rompa.
  3. Pasa a los ejes de Godot (+Y arriba, −Z delante) con el origen en el agarre.
  4. Decima una copia para PC y otra para Pico, parte cada una en cuerpo y taza, la desenvuelve
     (UV) y HORNEA desde el modelo completo un mapa de normales y uno de oclusión ambiental. Así
     el modelo ligero se ve con el detalle del original (estrías, roscas, relieves) sin facetas.
  5. Exporta los .glb, escribe la punta de la boquilla en la ficha y en gun/pistola.tscn y
     renderiza la imagen de perfil docs/capturas/pistola-perfil.png.

ATENCIÓN: vacía la escena abierta en Blender. Con --background no afecta a nada guardado.
"""
import json
import math
import re
import sys
import time
from contextlib import nullcontext
from pathlib import Path

import bmesh
import bpy
import numpy as np

# --- Rutas -------------------------------------------------------------------------------------

def _raiz():
    """Carpeta del proyecto. Se puede forzar con la variable global RAIZ_PISTOLA (p. ej. si el
    script se ejecuta desde la consola de Blender o por MCP)."""
    forzada = globals().get("RAIZ_PISTOLA")
    if forzada:
        return Path(forzada)
    return Path(__file__).resolve().parents[2]


RAIZ = _raiz()
FICHA = RAIZ / "data/modelo_pistola/por_defecto.tres"
ESCENA = RAIZ / "gun/pistola.tscn"
IMAGEN = RAIZ / "docs/capturas/pistola-perfil.png"

# Material del cuerpo y de la taza (PBR, sin texturas de color ni marcas).
MATERIAL_CUERPO = dict(nombre="grafito_metalico", color=(0.16, 0.17, 0.19), metalico=0.9, rugosidad=0.38)
MATERIAL_TAZA = dict(nombre="aluminio_taza", color=(0.78, 0.80, 0.82), metalico=0.85, rugosidad=0.32)

# Ancho (unidades del STL) de la franja de transición entre la escala de la taza y la del cuerpo.
FRANJA_TAZA_STL = 0.12
# Radio (m) alrededor del punto más adelantado para tomar el centro de la punta de la boquilla.
RADIO_PUNTA_M = 0.001
# Distancias del horneado (m): cuánto puede separarse el modelo ligero del completo.
HORNEADO_EXTRUSION_M = 0.002
HORNEADO_DISTANCIA_M = 0.005
MUESTRAS_OCLUSION = 32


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
        if valor.startswith("Vector3("):
            datos[clave] = np.array(_numeros(valor[len("Vector3("):]))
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
        raise RuntimeError(f"No encuentro la línea '{campo}' en {ruta}")
    ruta.write_text(contenido, encoding="utf-8")


def escribir_punta_en_escena(ruta, punta):
    """Cambia solo el origen de PuntaBoquilla en pistola.tscn (la base girada se conserva)."""
    contenido = ruta.read_text(encoding="utf-8")
    patron = re.compile(r'(\[node name="PuntaBoquilla" type="Marker3D" parent="\."\]\ntransform = Transform3D\()'
                        r'([^)]*?)(?:, *-?[\d.e-]+, *-?[\d.e-]+, *-?[\d.e-]+)(\))')
    nuevo, n = patron.subn(lambda m: f"{m.group(1)}{m.group(2)}, {', '.join(_numero_tres(c) for c in punta)}{m.group(3)}",
                           contenido)
    if n != 1:
        raise RuntimeError("No encuentro el nodo PuntaBoquilla en gun/pistola.tscn")
    ruta.write_text(nuevo, encoding="utf-8")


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
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for coleccion in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.cameras):
        for dato in list(coleccion):
            if dato.users == 0:
                coleccion.remove(dato)


def crear_objeto(nombre, vertices, caras):
    malla = bpy.data.meshes.new(nombre)
    malla.vertices.add(len(vertices))
    malla.vertices.foreach_set("co", vertices.astype(np.float32).ravel())
    malla.loops.add(caras.size)
    malla.loops.foreach_set("vertex_index", caras.astype(np.int32).ravel())
    malla.polygons.add(len(caras))
    malla.polygons.foreach_set("loop_start", np.arange(0, caras.size, 3, dtype=np.int32))
    malla.update()
    malla.validate()
    objeto = bpy.data.objects.new(nombre, malla)
    bpy.context.scene.collection.objects.link(objeto)
    return objeto


def arrays_de(objeto):
    """(vértices, triángulos) de la malla del objeto."""
    malla = objeto.data
    malla.calc_loop_triangles()
    v = np.empty(len(malla.vertices) * 3)
    malla.vertices.foreach_get("co", v)
    t = np.empty(len(malla.loop_triangles) * 3, dtype=np.int64)
    malla.loop_triangles.foreach_get("vertices", t)
    return v.reshape(-1, 3), t.reshape(-1, 3)


def seleccionar(objetos, activo):
    for ob in bpy.context.scene.objects:
        ob.select_set(False)
    for ob in objetos:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = activo


# --- Geometría ---------------------------------------------------------------------------------

def leer_stl(ruta):
    """STL binario → (vértices soldados, triángulos)."""
    datos = ruta.read_bytes()
    n = int(np.frombuffer(datos[80:84], dtype="<u4")[0])
    registro = np.dtype([("normal", "<f4", 3), ("v", "<f4", (3, 3)), ("attr", "<u2")])
    tri = np.frombuffer(datos[84:84 + n * 50], dtype=registro)["v"].reshape(-1, 3).astype(np.float64)
    unicos, indice = np.unique(np.round(tri, 5), axis=0, return_inverse=True)
    return unicos, indice.reshape(-1, 3)


def deformar(v, ficha):
    """Proporciones reales, en unidades del STL (ejes del STL: Z arriba, boquilla hacia −Y).

    Cuerpo: el racor (por debajo de racor_hasta_z_stl) y el mango (hasta mango_hasta_z_stl) se
    acortan en vertical; lo de encima baja sin deformarse. Taza: se escala alrededor de su unión
    con el cuello (centro de los vértices que caen en el plano de corte) y se lleva a donde ha
    quedado esa unión. Una franja suave mezcla las dos cosas."""
    z_racor, z_mango = ficha["racor_hasta_z_stl"], ficha["mango_hasta_z_stl"]
    c_racor, c_mango = ficha["compresion_racor"], ficha["compresion_mango"]
    k1 = z_racor * c_racor
    k2 = k1 + (z_mango - z_racor) * c_mango

    def cuerpo(p):
        z = p[..., 2]
        q = p.copy()
        q[..., 2] = np.where(z < z_racor, z * c_racor,
                             np.where(z < z_mango, k1 + (z - z_racor) * c_mango, k2 + (z - z_mango)))
        return q

    normal = ficha["taza_plano_normal_stl"] / np.linalg.norm(ficha["taza_plano_normal_stl"])
    distancia = (v - ficha["taza_plano_punto_stl"]) @ normal
    union = v[np.abs(distancia) < 0.08].mean(axis=0)
    taza = cuerpo(union[None])[0] + ficha["taza_escala_relativa"] * (v - union)
    t = np.clip((distancia + FRANJA_TAZA_STL) / (2 * FRANJA_TAZA_STL), 0.0, 1.0)
    peso = (t * t * (3 - 2 * t))[:, None]
    return (1 - peso) * cuerpo(v) + peso * taza, cuerpo, union, normal


def a_blender(p_deformado, agarre_deformado, factor):
    """Unidades deformadas del STL → metros en Blender con el origen en el agarre y la boquilla
    hacia +Y (giro de 180° sobre Z). Al exportar a glTF con +Y arriba queda: −Z delante, +Y arriba,
    que son los ejes de Godot."""
    q = (p_deformado - agarre_deformado) * factor
    q[..., 0] *= -1.0
    q[..., 1] *= -1.0
    return q


def a_godot(p_blender):
    """Blender (Z arriba) → glTF/Godot (Y arriba): (x, y, z) → (x, z, −y)."""
    return np.stack([p_blender[..., 0], p_blender[..., 2], -p_blender[..., 1]], axis=-1)


def decimar(alta, triangulos_max, nombre):
    temporal = bpy.data.objects.new(nombre + "_tmp", alta.data)
    bpy.context.scene.collection.objects.link(temporal)
    mod = temporal.modifiers.new("decimar", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = triangulos_max * 0.97 / len(alta.data.polygons)
    mod.use_collapse_triangulate = True
    evaluado = temporal.evaluated_get(bpy.context.evaluated_depsgraph_get())
    malla = bpy.data.meshes.new_from_object(evaluado)
    bpy.data.objects.remove(temporal, do_unlink=True)
    objeto = bpy.data.objects.new(nombre, malla)
    bpy.context.scene.collection.objects.link(objeto)
    v, t = arrays_de(objeto)
    bpy.data.objects.remove(objeto, do_unlink=True)
    bpy.data.meshes.remove(malla)
    return v, t


def partir(v, t, punto_plano, normal_plano):
    """Caras de la taza (centro del lado de la normal del plano) y del cuerpo."""
    centros = v[t].mean(axis=1)
    es_taza = (centros - punto_plano) @ normal_plano > 0.0
    partes = []
    for mascara in (~es_taza, es_taza):
        sub = t[mascara]
        usados, nuevo = np.unique(sub, return_inverse=True)
        partes.append((v[usados], nuevo.reshape(-1, 3)))
    return partes  # [cuerpo, taza]


# --- Materiales y horneado ---------------------------------------------------------------------

def grupo_gltf():
    """Nodo «glTF Material Output»: el exportador de glTF lee de él la oclusión ambiental."""
    grupo = bpy.data.node_groups.get("glTF Material Output")
    if grupo is None:
        grupo = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
        grupo.interface.new_socket(name="Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
    return grupo


def crear_material(datos, img_normal, img_oclusion, sufijo):
    mat = bpy.data.materials.new(f"{datos['nombre']}_{sufijo}")
    mat.use_backface_culling = True  # una sola cara: más barato en las Pico
    mat.use_nodes = True
    nodos, enlaces = mat.node_tree.nodes, mat.node_tree.links
    # Por tipo y no por nombre: con Blender en español el nodo se llama de otra forma.
    bsdf = next((n for n in nodos if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        bsdf = nodos.new("ShaderNodeBsdfPrincipled")
        salida = next((n for n in nodos if n.type == "OUTPUT_MATERIAL"), None) or nodos.new("ShaderNodeOutputMaterial")
        enlaces.new(bsdf.outputs["BSDF"], salida.inputs["Surface"])
    bsdf.inputs["Base Color"].default_value = (*datos["color"], 1.0)
    bsdf.inputs["Metallic"].default_value = datos["metalico"]
    bsdf.inputs["Roughness"].default_value = datos["rugosidad"]
    tex_n = nodos.new("ShaderNodeTexImage")
    tex_n.image = img_normal
    tex_n.name = "normal"
    mapa = nodos.new("ShaderNodeNormalMap")
    enlaces.new(tex_n.outputs["Color"], mapa.inputs["Color"])
    enlaces.new(mapa.outputs["Normal"], bsdf.inputs["Normal"])
    tex_o = nodos.new("ShaderNodeTexImage")
    tex_o.image = img_oclusion
    tex_o.name = "oclusion"
    separar = nodos.new("ShaderNodeSeparateColor")
    salida_gltf = nodos.new("ShaderNodeGroup")
    salida_gltf.node_tree = grupo_gltf()
    enlaces.new(tex_o.outputs["Color"], separar.inputs["Color"])
    enlaces.new(separar.outputs["Red"], salida_gltf.inputs["Occlusion"])
    return mat


def activar_nodo(materiales, nombre):
    for mat in materiales:
        mat.node_tree.nodes.active = mat.node_tree.nodes[nombre]


def preparar_cycles():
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
        for d in prefs.devices:
            d.use = True
        escena.cycles.device = "GPU"
    except Exception:
        escena.cycles.device = "CPU"
    escena.cycles.samples = MUESTRAS_OCLUSION
    escena.render.bake.margin = 8


def hornear(alta, bajas, materiales):
    preparar_cycles()
    with _contexto():
        for tipo, nodo in (("NORMAL", "normal"), ("AO", "oclusion")):
            activar_nodo(materiales, nodo)
            for i, baja in enumerate(bajas):
                seleccionar([alta, baja], baja)
                bpy.ops.object.bake(type=tipo, use_selected_to_active=True, use_cage=False,
                                    cage_extrusion=HORNEADO_EXTRUSION_M,
                                    max_ray_distance=HORNEADO_DISTANCIA_M,
                                    normal_space="TANGENT", margin=8, use_clear=(i == 0),
                                    target="IMAGE_TEXTURES")


def desenvolver(objetos):
    with _contexto():
        seleccionar(objetos, objetos[0])
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004,
                                 area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode="OBJECT")


def exportar(objetos, ruta):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    with _contexto():
        seleccionar(objetos, objetos[0])
        bpy.ops.export_scene.gltf(filepath=str(ruta), export_format="GLB", use_selection=True,
                                  export_yup=True, export_apply=True, export_texcoords=True,
                                  export_normals=True, export_materials="EXPORT",
                                  export_image_format="AUTO", export_animations=False)


# --- Imagen de perfil --------------------------------------------------------------------------

def renderizar_perfil(objetos, alta, punta_blender, ruta):
    escena = bpy.context.scene
    alta.hide_render = True
    if escena.world is None:
        escena.world = bpy.data.worlds.new("fondo")
    escena.world.color = (0.62, 0.64, 0.67)
    camara = bpy.data.objects.new("camara_perfil", bpy.data.cameras.new("camara_perfil"))
    escena.collection.objects.link(camara)
    camara.data.type = "ORTHO"
    camara.data.ortho_scale = 0.42
    # Cámara en −X mirando a +X: la boquilla (+Y en Blender) queda a la izquierda.
    camara.location = (-1.0, 0.04, 0.085)
    camara.rotation_euler = (math.radians(90), 0.0, math.radians(-90))
    escena.camera = camara

    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=8, radius=0.004)
    malla = bpy.data.meshes.new("marca_punta")
    bm.to_mesh(malla)
    bm.free()
    marca = bpy.data.objects.new("marca_punta", malla)
    marca.location = tuple(punta_blender)
    marca.color = (0.9, 0.0, 0.0, 1.0)
    escena.collection.objects.link(marca)
    objetos[0].color = (0.30, 0.32, 0.36, 1.0)
    objetos[1].color = (0.75, 0.77, 0.80, 1.0)

    escena.render.engine = "BLENDER_WORKBENCH"
    escena.display.shading.light = "STUDIO"
    escena.display.shading.color_type = "OBJECT"
    escena.display.shading.show_cavity = True
    escena.render.resolution_x = 1000
    escena.render.resolution_y = 1100
    escena.render.film_transparent = False
    escena.render.filepath = str(ruta)
    ruta.parent.mkdir(parents=True, exist_ok=True)
    with _contexto():
        bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(marca, do_unlink=True)
    bpy.data.objects.remove(camara, do_unlink=True)
    alta.hide_render = False


# --- Programa ----------------------------------------------------------------------------------

def main():
    inicio = time.time()
    informe = {}
    ficha = leer_ficha(FICHA)
    factor = ficha["factor_escala_m_por_unidad"]
    vaciar_escena()

    v_stl, t_stl = leer_stl(RAIZ / ficha["ruta_stl"].removeprefix("res://"))
    informe["stl"] = {"triangulos": len(t_stl), "vertices_soldados": len(v_stl)}

    v_def, cuerpo, union, normal_taza = deformar(v_stl, ficha)
    agarre = cuerpo(ficha["agarre_stl"][None])[0]
    v_alta = a_blender(v_def, agarre, factor)
    alta = crear_objeto("pistola_completa", v_alta, t_stl)
    alta.data.set_sharp_from_angle(angle=math.radians(ficha["angulo_suavizado_grados"]))
    alta.data.shade_smooth()

    # Plano de corte de la taza ya en Blender: pasa por la unión (que la deformación respeta).
    punto_plano = a_blender(cuerpo(union[None]), agarre, factor)[0]
    normal_plano = normal_taza * np.array([-1.0, -1.0, 1.0])

    medidas = v_alta.max(axis=0) - v_alta.min(axis=0)
    centros = v_alta[t_stl].mean(axis=1)
    cuerpo_v = v_alta[np.unique(t_stl[(centros - punto_plano) @ normal_plano <= 0.0])]
    informe["medidas_cm"] = {
        "alto_total": round(medidas[2] * 100, 1),
        "largo_sin_taza": round(float(np.ptp(cuerpo_v[:, 1])) * 100, 1),
        "ancho_total": round(medidas[0] * 100, 1),
    }

    punta = None
    for version, clave_max, clave_ruta, clave_px in (
            ("PC", "triangulos_max_pc", "ruta_glb_pc", "textura_px_pc"),
            ("Pico", "triangulos_max_pico", "ruta_glb_pico", "textura_px_pico")):
        v, t = decimar(alta, ficha[clave_max], f"baja_{version}")
        partes = partir(v, t, punto_plano, normal_plano)
        lado = ficha[clave_px]
        img_n = bpy.data.images.new(f"normal_{version}", lado, lado, alpha=False)
        img_n.generated_color = (0.5, 0.5, 1.0, 1.0)
        img_n.colorspace_settings.name = "Non-Color"
        img_o = bpy.data.images.new(f"oclusion_{version}", lado, lado, alpha=False)
        img_o.generated_color = (1.0, 1.0, 1.0, 1.0)
        img_o.colorspace_settings.name = "Non-Color"
        materiales = [crear_material(MATERIAL_CUERPO, img_n, img_o, version),
                      crear_material(MATERIAL_TAZA, img_n, img_o, version)]
        objetos = []
        for nombre, (pv, pt), mat in zip(("Cuerpo", "Taza"), partes, materiales):
            ob = crear_objeto(nombre, pv, pt)
            ob.data.materials.append(mat)
            ob.data.set_sharp_from_angle(angle=math.radians(ficha["angulo_suavizado_grados"]))
            objetos.append(ob)
        desenvolver(objetos)
        hornear(alta, objetos, materiales)
        img_n.pack()
        img_o.pack()
        ruta = RAIZ / ficha[clave_ruta].removeprefix("res://")
        exportar(objetos, ruta)
        informe[version] = {
            "triangulos": sum(len(p[1]) for p in partes),
            "cuerpo": len(partes[0][1]), "taza": len(partes[1][1]),
            "textura_px": lado, "kb": round(ruta.stat().st_size / 1024),
        }
        if version == "PC":
            todos = np.concatenate([p[0] for p in partes])
            y_max = todos[:, 1].max()
            cerca = todos[todos[:, 1] > y_max - RADIO_PUNTA_M]
            punta_blender = cerca.mean(axis=0)
            punta_blender[1] = y_max
            punta = a_godot(punta_blender)
            if "--sin-imagen" not in sys.argv:
                renderizar_perfil(objetos, alta, punta_blender, IMAGEN)
        for ob in objetos:
            malla = ob.data
            bpy.data.objects.remove(ob, do_unlink=True)
            bpy.data.meshes.remove(malla)

    if ficha["punta_manual"]:
        punta = ficha["punta_boquilla_m"]
    else:
        escribir_vector_en_ficha(FICHA, "punta_boquilla_m", punta)
    escribir_punta_en_escena(ESCENA, punta)
    # Este grupo solo sirve al exportador; si se queda, el importador de glTF de la misma
    # sesión de Blender falla al abrir un .glb.
    grupo = bpy.data.node_groups.get("glTF Material Output")
    if grupo is not None:
        bpy.data.node_groups.remove(grupo)
    informe["punta_boquilla_m"] = [round(float(c), 5) for c in punta]
    informe["segundos"] = round(time.time() - inicio)
    print(json.dumps(informe, ensure_ascii=False, indent=1))
    return informe


if globals().get("__name__") == "__main__" or globals().get("RAIZ_PISTOLA"):
    RESULTADO_PISTOLA = main()
