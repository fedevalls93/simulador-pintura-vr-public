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
- **Superficie 1** = trasera y cantos de la chapa (UV = (-1, -1): no se pinta).
- UV (0, 0) es la esquina superior izquierda vista de frente (convención de Godot).
- Colisión: `StaticBody3D` con la forma exacta de la malla en la **capa de física 2, "piezas"**
  (`PiezaMontada.CAPA_FISICA_PIEZAS`), que es la única con la que choca el rayo de medida de gun/.

## Generadores (`generadores/generador_<nombre>.gd`)

Cada uno tiene `generar(ficha) -> PiezaGenerada`. Parámetros en `parametros_generador` (metros).
Todos aceptan `espesor_chapa_m`, `lado_uv_m` (opcional) y `paso_malla_m` (opcional, 0,01).

| Generador | Pieza | Parámetros propios |
|---|---|---|
| `panel_plano` | Chapa plana rectangular | `ancho_m`, `alto_m` |
| `panel_curvo` | Doble curvatura suave (carenado), convexa hacia el alumno | `ancho_m`, `alto_m` (medidos sobre la chapa), `radio_horizontal_m`, `radio_vertical_m` |
| `panel_perfilado` | Pestañas plegadas, nervio de rigidez y hilera de remaches | `ancho_alma_m`, `alto_m`, `radio_plegado_m`, `altura_pestana_m`, `nervio_x_m`, `nervio_ancho_m`, `nervio_altura_m`, `remaches_x_m`, `remaches_numero`, `remaches_margen_m`, `remache_diametro_m`, `remache_altura_m` |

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
| `visualizacion_zonas.gd` | Imagen UV de las zonas críticas (ayuda del modo aprendizaje). |
| `generadores/constructor_rejilla.gd` | Grosor de chapa, cantos, remaches y orientación de triángulos. |
| `generadores/generador_*.gd` | Un generador por forma de pieza. |
| `materiales/` | Chapa de aluminio desnuda y shader de la capa superpuesta. |
