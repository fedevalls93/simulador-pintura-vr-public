# evaluation/ — métricas, defectos, nota e informes

**Responsabilidad:** convertir una práctica (telemetría de la pistola + mapa de espesor
+ fichas) en un resultado objetivo: métricas de espesor por zona, técnica, eficiencia,
defectos con su causa probable, nota 0–10 con nivel, recomendaciones y el informe
exportable (JSON + CSV + PNG) con histórico por alumno.

Solo usa los tipos de `core/` (`TelemetriaPistola`, `FichaPieza`, `FichaProducto`,
`FichaPistola`, `CriteriosEvaluacion`, `ResultadoEvaluacion`) y `EventBus`. No conoce
nada interno de `paint/` ni de `gun/`.

Explicación para Fede (qué mide, cómo se calcula la nota, dónde están los informes):
[docs/evaluacion.md](../docs/evaluacion.md).

## Ficheros

| Fichero | Qué es |
|---|---|
| `evaluador.gd` | `Evaluador.evaluar(sesion, mapa, config)`: función pura que lo calcula todo. |
| `mapa_espesor_evaluacion.gd` | `MapaEspesorEvaluacion`: entrada del mapa (floats + resolución + máscara de zonas + proyección mundo→UV). |
| `datos_sesion_evaluacion.gd` | `DatosSesionEvaluacion`: fichas, alumno, intento, telemetría y pintura emitida. |
| `resultado_evaluacion_completo.gd` | `ResultadoEvaluacionCompleto extends ResultadoEvaluacion`: añade alumno, nivel, zonas, pasadas, recomendaciones. |
| `configuracion_evaluacion.gd` | `ConfiguracionEvaluacion`: tipo de `data/criterios_evaluacion.tres`. |
| `metricas_espesor.gd` | Espesor medio/mín/máx/desviación y % en tolerancia, sin cubrir, bajo, sobrecargado, por zona. |
| `metricas_tecnica.gd` | Distancia, velocidad, ángulo, detección de pasadas, solape y gatillo. |
| `detector_defectos.gd` | Manchas defectuosas del mapa y su causa según la telemetría de ese momento. |
| `calificador.gd` | Puntuaciones parciales, nota ponderada, tope por zona crítica y nivel. |
| `recomendador.gd` | Las 3 mejoras que más nota han costado, en frases para el alumno. |
| `mapa_calor.gd` | PNG del mapa de espesor con leyenda en µm (sin GPU, funciona en headless). |
| `exportador_informe.gd` | JSON + CSV + PNG en `user://informes/<alumno>/` y `historial.csv`. |
| `registro_sesion.gd` | Nodo `RegistroSesion`: escucha `EventBus` y acumula la sesión. |
| `formato_es.gd` | Números con coma decimal para los textos. |

## Interfaz pública

```gdscript
# Evaluación pura (es lo que se prueba en headless):
var resultado := Evaluador.evaluar(datos_sesion, mapa)            # config de data/
var errores := Evaluador.validar_entrada(datos_sesion, mapa, config)

# Informe:
var rutas := ExportadorInforme.exportar(resultado)                # user://informes
var historial := ExportadorInforme.leer_historial("user://informes", "Nombre Alumno")

# En la escena (cuando core/ tenga GestorSesion):
var registro := RegistroSesion.new()   # escucha EventBus solo
registro.alumno = "Nombre Alumno"
# ... práctica ...
registro.evaluar(mapa)                 # calcula, exporta y emite EventBus.evaluacion_lista
```

### El mapa de espesor que espera

`MapaEspesorEvaluacion` (lo rellena quien termine la sesión, copiando el mapa de `paint/`):

- `ancho`, `alto`: resolución; `humedo_um`: `PackedFloat32Array` de **película húmeda en µm**,
  índice `y * ancho + x`.
- `mascara_zonas`: `PackedByteArray` con el índice de zona de cada texel
  (`nombres_zonas[i]`, p. ej. `["general", "borde"]`); `255` = texel fuera de la pieza.
- `tamano_m`: metros que abarca el cuadrado UV (para áreas en cm² y volumen en ml).
- `mundo_a_uv`: `Callable(Vector3) -> Vector2` para saber dónde caía la pistola en el mapa.
  Para piezas planas basta `configurar_plano(origen, eje_u, eje_v)`; `marcar_borde(m)`
  crea la zona "borde".

### Señales

- Escucha: `sesion_iniciada`, `telemetria_pistola_actualizada`, `pintura_aplicada`, `sesion_terminada`.
- Emite: `evaluacion_lista(resultado)` (un `ResultadoEvaluacionCompleto`).

## Pendiente de otras tareas

- `core/`: `FichaPieza` no tiene zonas; de momento la máscara de zonas viene con el mapa y
  sus pesos en `data/criterios_evaluacion.tres`. El futuro `GestorSesion` debe crear el
  `RegistroSesion`, poner el nombre del alumno y pasarle el mapa al terminar.
- `paint/` + `pieces/`: deben dar el mapa en el formato de arriba y la proyección mundo→UV
  de cada pieza (para piezas no planas).
