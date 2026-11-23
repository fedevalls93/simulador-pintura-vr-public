# pieces/ — sistema de piezas

**Responsabilidad:** construir la pieza que se pinta a partir de su `FichaPieza`
(con un generador procedural o desde un `.glb`), montarla en el caballete a la altura
elegida y dibujar encima de ella las capas de ayuda (zonas críticas) y de resultados
(mapa de espesor).

## Añadir una pieza nueva (sin tocar código)

1. Copiar una ficha de `data/piezas/` con otro nombre, p. ej. `panel_plano_grande.tres`.
2. Cambiar `id` (igual que el nombre del fichero), `nombre`, `descripcion`, las medidas de
   `parametros_generador` y `dimensiones_m` (caja envolvente, la comprueban los tests).
3. Ajustar las zonas (`zonas`): rectángulos en UV o una máscara (ver abajo).
4. Ejecutar `tools/check.sh`: valida la ficha, genera la pieza y comprueba UV, medidas y
   que remaches y bordes caen en sus zonas.

Para una pieza modelada en Blender: `origen = "modelo"` y `ruta_modelo = "res://assets/…glb"`.
Se usa la primera malla del fichero (superficie 0 = cara pintable con UV únicas) y
`parametros_generador = {"lado_uv_m": …}` para indicar cuántos metros mide el cuadrado UV.
Solo una **forma** nueva de pieza necesita un generador nuevo (un script).

## Convenciones de todas las piezas

- Origen en el centro; la cara que se pinta mira a **+Z** (hacia el alumno); X derecha, Y arriba. Metros.
- **Superficie 0** de la malla = cara pintable, con UV únicas en [0, 1] y **densidad de texel
  uniforme**: 1 unidad UV = `lado_uv_m` metros en U y en V. La pieza queda centrada en el cuadrado UV.
- Los **cantos** de la chapa pintable (el grosor) también están en la superficie 0: sus UV son una franja del ancho
  del grosor pegada al contorno de la cara, por fuera, y tienen un redondeo de `radio_canto_m` en la arista exterior
  (normales de la bisectriz a la del canto). Se pintan y se evalúan (ver paint/README.md, *Cantos*).
- **Superficie 1** = trasera, cantos de las partes no pintables y lo que no se pinta en esa práctica (UV = (-1, -1)).
- UV (0, 0) es la esquina superior izquierda vista de frente (convención de Godot).
- Colisión: `StaticBody3D` con la forma exacta de la malla en la **capa de física 2, "piezas"**
  (`PiezaMontada.CAPA_FISICA_PIEZAS`), que es la única con la que choca el rayo de medida de gun/.

## Generadores (`generadores/generador_<nombre>.gd`)

Cada uno tiene `generar(ficha) -> PiezaGenerada`. Parámetros en `parametros_generador` (metros).
Todos aceptan `espesor_chapa_m`, `radio_canto_m` (redondeo del canto, 0,5 mm en todas las fichas, PENDIENTE VALIDAR),
`lado_uv_m` (opcional) y `paso_malla_m` (opcional, 0,01).

| Generador | Pieza | Parámetros propios |
|---|---|---|
| `panel_plano` | Chapa plana rectangular | `ancho_m`, `alto_m` |
| `panel_curvo` | Doble curvatura suave (carenado), convexa hacia el alumno | `ancho_m`, `alto_m` (medidos sobre la chapa), `radio_horizontal_m`, `radio_vertical_m` |
| `panel_perfilado` | Pestañas plegadas, nervio de rigidez y hilera de remaches | `ancho_alma_m`, `alto_m`, `radio_plegado_m`, `altura_pestana_m`, `nervio_x_m`, `nervio_ancho_m`, `nervio_altura_m`, `remaches_x_m`, `remaches_numero`, `remaches_margen_m`, `remache_diametro_m`, `remache_altura_m` |

Piezas aeronáuticas (cada una con su ficha en `data/piezas/`):

| Generador | Ficha | Pieza y soporte | Parámetros propios |
|---|---|---|---|
| `seccion_fuselaje` | `seccion_fuselaje` | Cilindro Ø 1,5 × 1 m; se pinta la mitad del alumno (cumbrera a quilla); cuadernas remachadas; ventanilla enmascarada. **Soporte giratorio.** | `diametro_m`, `largo_m`, `arco_pintable_grados`, `cuadernas_x_m`, `ventanilla_*`, `remache_*`, `paso_fino_m` |
| `carenado_motor` | `carenado_motor` | Capó de revolución con labio de toma de aire, bisagra de piano y cierres. Caballete + útil. | `longitud_m`, `radio_delantero_m`, `radio_maximo_m`, `posicion_radio_maximo`, `radio_trasero_m`, `radio_labio_m`, `labio_interior_m`, `alto_m`, `bisagra_*`, `cierres_*`, `cierre_*` |
| `borde_ataque` | `borde_ataque` | Borde de ataque con perfil NACA de 4 cifras (2412), larguero y costillas remachados. Caballete + útil. | `perfil`, `cuerda_m`, `envergadura_m`, `extrados_hasta`, `intrados_hasta`, `larguero_distancia_m`, `costillas_x_m`, `remache_*` |
| `superficie_mando` | `aleron` | Alerón con morro, chapas en cuña y borde de salida; se pinta la cara exterior. **Colgador** de sus herrajes. | `envergadura_m`, `cuerda_m`, `espesor_morro_m`, `espesor_borde_salida_m`, `herrajes_x_m`, `larguero_distancia_m`, `costillas_x_m`, `remache_*` |
| `puerta_inspeccion` | `puerta_inspeccion` | Puerta plana con esquinas redondeadas, 2 bisagras, remaches del refuerzo y cierres. Caballete. | `ancho_m`, `alto_m`, `radio_esquina_m`, `remaches_margen_m`, `bisagras_t_m`, `bisagra_*`, `cierres_t_m`, `cierres_margen_m`, `cierre_*` |
| `compuerta_tren` | `compuerta_tren` | Compuerta curva con pestañas plegadas, filas de remaches y orejetas enmascaradas. Caballete + útil. | `ancho_m`, `alto_m`, `radio_curvatura_m`, `pestana_m`, `radio_plegado_m`, `filas_remaches_m`, `columnas_remaches_x_m`, `herrajes_x_m`, `remache_*` |

Todas las medidas y alturas de trabajo están marcadas `PENDIENTE VALIDAR (Fede)` en su ficha.

### Constructores y ayudantes

- `ConstructorLamina`: construye cualquier chapa a partir de su cara exterior (vértices +
  triángulos): grosor, cantos en todos los bordes libres (también huecos), láminas cerradas
  (cilindro), partes no pintables (superficie 1), cabezas con UV proyectadas (remaches,
  cierres, nudillos y hojas de bisagra), colisión sin cabezas, mallas auxiliares (papel de
  enmascarar, herrajes, útiles) y centrado. `ConstructorRejilla` lo usa por debajo.
- `PerfilSeccion` (sección 2D extruida), `AnilloContorno` (une la rejilla con un contorno
  redondeado: ventanilla, esquinas), `PerfilNaca` (NACA de 4 cifras), `PrimitivasAuxiliares`.

### Soportes

El puesto elige el soporte según la pieza (`PiezaGenerada.soporte`):
- **Caballete** (`caballete.gd`): se coloca en el punto de sujeción (`sujecion_m`) y alarga el
  brazo para que la columna quede detrás. Las piezas curvas se sujetan por un **útil de
  montaje** (costilla de acero con su forma interior) para que la placa no atraviese la chapa.
- **Soporte giratorio** (`soporte_giratorio.gd`): torres con eje y cruceta para el fuselaje.
- **Colgador** (`colgador.gd`): barra alta con tirantes y ganchos a los herrajes del alerón.

El frente de todas las piezas queda en el plano z = 0 del puesto (donde lo esperan la cámara
de escritorio y la pistola) y a su `altura_trabajo_m`.

Las UV salen de recorrer la superficie por longitud de arco: exactas en las piezas
desarrollables (plano, perfilado) y con menos de un 1 % de deformación en el carenado.
Los remaches proyectan su UV sobre el disco de chapa que tapan.

## Zonas de evaluación

Cada ficha lleva una lista de `ZonaEvaluacion` (tipo en `core/tipos/`): `id`, `nombre`, `tipo`
(general, borde, remaches, pliegue, otra), `peso`, `critica`, `regiones_uv` (rectángulos) o
`mascara` (imagen, blanco = dentro) y un `consejo` para el alumno. Para pasar de metros a UV:
`uv = (posición en la chapa desarrollada + margen) / lado_uv_m`; cada ficha lleva un comentario
con los números de esa pieza. evaluation/ obtiene la máscara con `zona.rasterizar(ancho, alto)`
del mapa de espesor y usa el `peso` y `critica` de cada zona en la nota. **Orden:** donde dos
zonas se solapan cuenta la última de la lista, así que la zona general va primero y las
particulares (bordes, nervio, remaches) después.

## Interfaz pública

- `CatalogoPiezas.crear(ficha) -> PiezaMontada` · `CatalogoPiezas.generar(ficha) -> PiezaGenerada`
  · `CatalogoPiezas.existe_generador(nombre)`.
- `PiezaMontada` (grupo `"pieza"`): `obtener_malla()`, `metros_por_unidad_uv`, `anclaje_m`,
  `mostrar_superposicion(textura, opacidad)`, `ocultar_superposicion()`.
  Si existe la clase global `SuperficiePintable` (paint/), se añade sola como hija de la malla.
  Colisión en la capa de física 2, "piezas" (`PiezaMontada.CAPA_FISICA_PIEZAS`).
- Escena `puesto_pieza.tscn` (`PuestoPieza`, grupo `"puesto_pieza"`): caballete + pieza.
  - `girar_pieza(grados)` / `giro_grados()`: en el soporte giratorio (sección de fuselaje), gira
    la pieza sobre el eje del soporte (joystick de la mano de la pistola). Devuelve false con
    otros soportes. paint/ corrige la pintura sola, así que se puede girar a mitad de práctica.
  - `montar_pieza(ficha)`, `obtener_pieza()`, `establecer_altura(m)` (centro de la pieza sobre el suelo),
    `establecer_vista(&"acabado" | &"espesor")`, `mostrar_mapa_calor(imagen)`, `mostrar_zonas(modo)`.
  - Señales locales: `pieza_cambiada(pieza)`, `altura_cambiada(altura_m)`.
  - Escucha en `EventBus`: `pieza_seleccionada`, `sesion_iniciada`, `evaluacion_lista`
    (toma `resultado.mapa_calor`, el mapa de calor en el espacio UV de la pieza que dibuja evaluation/). Escucha a `GestorSesion`: `altura_soporte_cambiada`,
    `vista_pieza_cambiada` y `estado_cambiado` (en aprendizaje marca las zonas críticas:
    rellenas en la cuenta atrás, solo el contorno mientras se pinta).
- `Caballete`: base en H, columna telescópica y brazo que sujeta la pieza por detrás.

## Ficheros

| Fichero | Qué es |
|---|---|
| `catalogo_piezas.gd` | Elige generador o modelo y crea la pieza. |
| `pieza_generada.gd` | Datos que devuelve un generador (malla, metros por UV, remaches…). |
| `pieza_montada.gd` | Nodo de la pieza: malla, colisión y capas superpuestas. |
| `puesto_pieza.gd` / `.tscn` | Caballete con la pieza; se coloca en la cabina. |
| `caballete.gd` | Geometría del caballete y su parte móvil. |
| `soporte_pieza.gd`, `soporte_giratorio.gd`, `colgador.gd` | Soportes que no son el caballete. |
| `generadores/constructor_lamina.gd` | Chapa genérica: huecos, partes no pintables, cabezas, auxiliares. |
| `generadores/perfil_seccion.gd`, `anillo_contorno.gd`, `perfil_naca.gd`, `primitivas_auxiliares.gd` | Ayudantes de geometría. |
| `visualizacion_zonas.gd` | Imagen UV de las zonas críticas (ayuda del modo aprendizaje). |
| `generadores/constructor_rejilla.gd` | Grosor de chapa, cantos, remaches y orientación de triángulos. |
| `generadores/generador_*.gd` | Un generador por forma de pieza. |
| `materiales/` | Chapa de aluminio, papel de enmascarar, acero de herrajes y shader de la capa superpuesta. |

## Pendiente de probar con gafas

- Que cada pieza quede a una altura y orientación cómodas (alturas provisionales en las fichas).
- Pintar el morro del borde de ataque, el labio del capó y el borde de salida del alerón
  girando la muñeca; la mitad superior del fuselaje (cumbrera a 1,9 m).
- Rendimiento en la Pico standalone con el fuselaje (mapa limitado a 512 por el preset).
