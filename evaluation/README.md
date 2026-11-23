# evaluation/ — métricas, defectos, nota e informes

**Responsabilidad:** convertir una práctica (telemetría de la pistola + mapa de espesor
+ fichas) en un resultado objetivo: métricas de espesor por zona, técnica, eficiencia,
defectos con su causa probable, nota 0–10 con nivel, recomendaciones y el informe
exportable (JSON + CSV + PNG) con histórico por alumno.

Solo usa los tipos de `core/` (`TelemetriaPistola`, `MapaEspesor`, `FichaPieza`,
`ZonaEvaluacion`, `FichaProducto`, `FichaPistola`, `CriteriosEvaluacion`,
`ResultadoEvaluacion`), `EventBus` y el nombre del alumno de `GestorSesion`. No conoce
nada interno de `paint/` ni de `gun/`.

Explicación para Fede (qué mide, cómo se calcula la nota, dónde están los informes):
[docs/evaluacion.md](../docs/evaluacion.md).

## Ficheros

| Fichero | Qué es |
|---|---|
| `evaluador.gd` | `Evaluador.evaluar(sesion, mapa)`: función pura que lo calcula todo. Antes pone en los criterios la **velocidad correcta** con el equipo con que se pintó (`con_velocidad_correcta`, de `core/velocidad_correcta.gd`): la ventana de velocidad de la nota es esa velocidad ± el % del nivel. |
| `zonas_mapa.gd` | `ZonasMapa`: la zona de cada texel, sacada de las zonas de la ficha de la pieza (`ZonaEvaluacion.rasterizar`); la franja de los cantos toma la zona de al lado. |
| `cantos_mapa.gd` | `CantosMapa`: distancia de cada texel al borde de la pieza, si una muestra apunta a un canto y el ángulo que se juzga en cantos (regla única de la evaluación y del indicador en directo). |
| `datos_sesion_evaluacion.gd` | `DatosSesionEvaluacion`: fichas (con los criterios), alumno, intento, telemetría y pintura emitida. |
| `resultado_evaluacion_completo.gd` | `ResultadoEvaluacionCompleto extends ResultadoEvaluacion`: añade alumno, nivel, zonas, pasadas e imagen del informe. |
| `metricas_espesor.gd` | Espesor medio/mín/máx/desviación y % en tolerancia, sin cubrir, bajo, sobrecargado, por zona (ponderado por área). |
| `metricas_tecnica.gd` | Distancia, velocidad, ángulo, detección de pasadas, solape (con el abanico real) y gatillo. |
| `detector_defectos.gd` | Manchas defectuosas del mapa y su causa según la telemetría de ese momento: descuelgue (película húmeda, con la pendiente y la viscosidad de paint/), exceso, falta, sin cubrir, piel de naranja (telemetría repartida sobre el mapa al terminar) y pulverizado seco (capa de paint/). |
| `calificador.gd` | Puntuaciones parciales, nota ponderada, tope por zona crítica, nivel y **descuentos** (cada punto perdido con su motivo). |
| `recomendador.gd` | Las 3 mejoras que más nota han costado, en frases para el alumno. |
| `mapa_calor.gd` | Mapa de calor: en UV para pintarlo sobre la pieza y en PNG con leyenda en µm (sin GPU, funciona en headless). |
| `exportador_informe.gd` | JSON + CSV + PNG en `user://informes/<alumno>/` y `historial.csv`. |
| `registro_sesion.gd` | Nodo `RegistroSesion`: escucha `EventBus`, acumula la sesión y la evalúa al llegar el mapa. |
| `formato_es.gd` | Números con coma decimal para los textos. |

## Fase 2: húmedo y seco, tipo de mano y descuentos

- El mapa guarda la película **húmeda**; las métricas y la nota usan la **seca** (húmeda × sólidos, tras
  el oreo del producto). El **descuelgue** se mira en la húmeda: `MetricasEspesor.descuelgue_humedo` usa
  las capas de paint/ (`exceso_fluido_max_um`, `pendiente`, `umbral_fluido_descuelgue_um`) y, si el mapa
  no las trae, el húmedo total frente a `factor_descuelgue` × húmedo objetivo.
- **Tipo de mano** (`CriteriosEvaluacion.tipo_mano`, lo pone GestorSesion): con capa fina,
  `MetricasEspesor.umbrales` usa el objetivo de capa fina del producto. El umbral de descuelgue es
  siempre el de la mano normal. `Evaluador.aviso_tipo_mano` avisa si el espesor es el del otro tipo.
- **Resultado:** `tipo_mano`, `aviso_tipo_mano`, `espesor_humedo_medio_um`, `solidos_volumen_pct`,
  `tiempo_oreo_s`, `porcentaje_transparenta_fondo`, `umbral_descuelgue_humedo_um` y `descuentos`
  (`Calificador.descuentos`: apartado, parte, puntos, motivo; suman 10 − nota). Formato del informe: 4.
- Todo se calcula al terminar, en el hilo de la evaluación (piel de naranja: ~50 ms con 2 minutos de
  telemetría en el PC; `tests/rendimiento/test_evaluacion_al_terminar.gd`).

## La velocidad correcta

No hay velocidades fijas en m/s. `CriteriosEvaluacion.velocidad_correcta_m_s` (el centro) y
`velocidad_tolerancia_pct` (la anchura, del nivel de dificultad) dan la ventana de velocidad
óptima (`velocidad_optima_min_m_s` / `_max_m_s`, que se calculan). `Evaluador` calcula el centro
con el equipo de la práctica: boquilla (`sesion.boquilla_mm`), presión media (la del mapa de
espesor) y la media de los pomos de caudal y de abanico de la telemetría. Si los criterios ya
traen una velocidad correcta (un test la fija a mano), se respeta. El resultado la guarda
(`velocidad_correcta_m_s`, `velocidad_tolerancia_pct`), sale en el informe y en las
recomendaciones («la velocidad buena con este equipo es 0,32 m/s»).

## Interfaz pública

```gdscript
# Evaluación pura (es lo que se prueba en headless). Los criterios son los de la
# sesión (sesion.criterios, de data/evaluacion/) y las zonas, las de sesion.pieza.
var resultado := Evaluador.evaluar(datos_sesion, mapa)
var errores := Evaluador.validar_entrada(datos_sesion, mapa)

# Informe:
var rutas := ExportadorInforme.exportar(resultado)                # user://informes
var historial := ExportadorInforme.leer_historial("user://informes", "Nombre Alumno")
```

En la escena principal hay un `RegistroSesion` y no hay que hacer nada más: escucha el bus,
y cuando paint/ publica el mapa (`EventBus.mapa_espesor_listo`) evalúa, guarda el informe,
anota sus rutas en `resultado.rutas_informe` y publica `EventBus.evaluacion_lista`. El nombre
del alumno lo toma del autoload `GestorSesion`. `registro.evaluar(mapa)` también se puede
llamar a mano (tests).

### El mapa de espesor

Es el `MapaEspesor` de core/ (`core/tipos/mapa_espesor.gd`), el mismo que produce paint/:

- `ancho`, `alto`; `humedo_um`: **película húmeda en µm** por texel (índice `y * ancho + x`);
  `area_m2`: superficie de pieza de cada texel (0 = fuera de la pieza). Los porcentajes son de
  área real y las medias, ponderadas por área.
- `posicion_m`: el punto de la pieza de cada texel. Con él, `proyectar(punto)` pasa el punto
  de impacto de la pistola a UV en cualquier forma de pieza (para saber qué hizo la pistola
  encima de cada defecto). Para piezas planas y tests basta `configurar_plano(...)`.
- `tamano_m`: metros que abarca el cuadrado UV; `volumen_emitido_ml`: la pintura que salió
  por la boquilla según paint/ (con lo que hay en el mapa da la eficiencia).

### Zonas

Las de la ficha de la pieza (`FichaPieza.zonas`): cada una con su `peso` en la nota y si es
`critica`. Donde se solapan cuenta la última de la lista (la ficha pone primero la general y
después bordes, nervio, remaches…). Los texels de la pieza fuera de toda zona van a "resto", salvo la franja de los
cantos (ver *Cantos*).

### Criterios

Un solo fichero, `data/evaluacion/por_defecto.tres` (`CriteriosEvaluacion` de core/): rangos
de técnica, defectos, pesos de la nota y de la técnica, tope por zona crítica, niveles,
recomendaciones, resolución del mapa de evaluación (256) y carpeta de informes.

### Señales

- Escucha: `sesion_iniciada`, `telemetria_pistola_actualizada`, `pintura_aplicada`,
  `sesion_terminada`, `mapa_espesor_listo`.
- Emite: `evaluacion_lista(resultado)` (un `ResultadoEvaluacionCompleto`).

## Sistemas de pintado (Fase 3)

- `evaluador_sistema.gd` (`EvaluadorSistema.evaluar(practica, contexto)`): nota de un sistema completo con
  los resultados normales de cada capa (cada una contra su espesor), el conjunto (espesor seco total = suma
  de los mapas secos de las capas, en RAM) frente al total del sistema y los errores de orden y de secado
  (`PracticaSistema.errores`: lo dejado secar fuera de la ventana de repintado de cada producto) × el factor del
  nivel. Devuelve un `ResultadoSistema` (core/) con un
  `resultado_conjunto` con forma de resultado normal (pantalla, historial y mapa de calor sobre la pieza).
- `exportador_informe_sistema.gd`: JSON + CSV + PNG del conjunto y un PNG por capa, junto a los informes
  normales del alumno.
- `RegistroSesion` escucha `EventBus.sistema_terminado`, evalúa y exporta en otro hilo y publica
  `EventBus.evaluacion_sistema_lista`. Explicación para Fede: docs/evaluacion.md («Sistemas de pintado»).

## Rutina de preparación (fase 3d)

`RegistroSesion` guarda la rutina del intento (`EventBus.rutina_aplicada` → `DatosSesionEvaluacion.rutina`, un `EstadoRutina` copiado), cuenta los
segundos con el gatillo apretado y el depósito vacío (`TelemetriaPistola.sin_pintura`) y anota los rellenos. El resultado lleva:

- **`rutina`** (JSON y CSV, `ResultadoEvaluacionCompleto.rutina`): si se pidió, el nivel, la temperatura del taller y un apartado por paso
  (mezcla: ml, relación, diluyente, viscosidad frente a la ficha; viscosidad: lo medido con la copa; depósito: ml, rellenos, tiempo sin
  pintura) más los **avisos** (el endurecedor mal dosificado y la mezcla corta salen solo aquí). `rutina_lineas` son las del apartado
  «Antes de pintar» de la pantalla de resultados. Sin rutina: `{"pedida": false}`.
- **Causas con el vocabulario del libro** (`DetectorDefectos`): un descuelgue o una chorrera con la mezcla por debajo del rango de la ficha →
  *«la mezcla estaba muy diluida (11,2 s de copa; la ficha pide 12–16 s): descuelga antes»*; piel de naranja con la mezcla por encima del
  máximo → *«viscosidad alta (19,4 s; …): mala atomización»* (la pintura cuenta como «salida en malas condiciones» en proporción a lo que
  la viscosidad pasa del máximo, `AjustesPintura.fraccion_mala_por_viscosidad`); zonas sin cubrir con el depósito vacío → *«te quedaste sin
  pintura: mezclaste X ml y la pieza pedía unos Y ml»*.
- Esos defectos llevan `origen = "rutina"` y `paso = "mezcla"`. En los niveles de `niveles_sin_descuento` de `data/rutina/` (Fácil; **nunca en
  examen**) se enseñan a tamaño real pero **no restan** (`sin_descuento = true`, penalización 0 y la chorrera no resta puntos): *«… (sin
  descuento en Fácil)»*. Solo los **defectos** (y las chorreras) quedan sin descuento; las métricas de espesor (en tolerancia, sin cubrir)
  cuentan lo que hay en la pieza.

## Motas por zona afectada (rutina de preparación, fase 3d-2)

`DetectorMotas` (`evaluation/detector_motas.gd`) lee la capa `"motas"` del mapa (un conteo por bloque) y las agrupa por **zona afectada**, porque una
mota mide ~1 mm (0,01 cm²), muy por debajo del área mínima de defecto de cualquier nivel (1–4 cm²): (1) mapa de densidad (motas por dm²) suavizado
con un radio de agrupación (`agrupacion_radio_m`, con imágenes integrales); (2) zona afectada donde hay al menos `agrupacion_numero_minimo` motas en ese
radio y la densidad pasa de `agrupacion_densidad_minima_dm2`; (3) cada zona conectada es **un** defecto con su área, su número de motas y su causa;
(4) solo cuenta si el área llega a `area_minima_defecto_cm2` del nivel y resta `penalizacion_defectos["mota"]` (0,2) × `factor_penalizacion_defectos` ×
gravedad (área y densidad) × peso de la zona. Los tres valores de agrupación y el peso están en `data/evaluacion/por_defecto.tres`. El defecto lleva
`origen = "rutina"`, `paso` (`purga`, o `limpieza` si la pistola venía sin limpiar) y su causa en el estilo del libro: *«pistola sin purgar (purgaste
0,9 s; hacen falta unos 3 s). Salen en las primeras pasadas»*. En Fácil (`niveles_sin_descuento`) se enseña igual y resta 0; en examen resta siempre.

La **boquilla sucia** (abanico torcido) no es un defecto nuevo: la carga irregular sale por las métricas de siempre y a la causa de la falta o el exceso
de espesor se le añade *«abanico torcido (boquilla sucia); no hiciste la prueba de abanico»* (`paso = "probeta"`). El informe (JSON y CSV) lleva los pasos
`purga`, `limpieza` y `probeta` (`EstadoRutina.a_diccionario()`), y la pantalla de resultados sus líneas (`lineas_pistola()`).

## Cantos (23 nov 2026)

El canto de la chapa está en el mapa de espesor (pieces/ y paint/README.md, *Cantos*): una franja estrecha pegada al
contorno de la cara.

- **Cuenta como una zona normal** para cobertura, sin cubrir, espesor y defectos: `ZonasMapa.desde_pieza(…,
  distancia_cantos_m)` une cada texel del canto (que cae justo fuera de los rectángulos de la ficha) a la zona del
  texel de la cara más cercano, normalmente «bordes». No aparece una zona «resto». Un canto sin pintar sale como
  «falta de cubrición» en los bordes.
- **Ángulo:** un canto se pinta con la pistola en la bisectriz, a ~45° de la cara y del canto. Antes contaba como
  pistola inclinada (máximo 10°), igual que en una cara. Ahora, en las muestras que apuntan a menos de
  `distancia_canto_m` (1 cm) del borde de la pieza (`CantosMapa.muestras_en_canto`, con la distancia al borde libre
  del mapa), el ángulo que se juzga es lo que pasa de `angulo_extra_canto_grados` (45°):
  `MetricasTecnica.angulo_evaluado`. Así 45° en el canto cuenta como 0° y 60° como 15° (inclinada). El mismo ángulo
  se usa para la media, el % correcto, cada pasada y la causa de los defectos («pistola inclinada»).
- **Una sola regla, evaluación e indicador en directo.** `CantosMapa` tiene las tres piezas: `apunta_a_canto` (¿está
  el punto de impacto a menos de `distancia_canto_m` del borde?), `angulo_juzgado` (el ángulo con la normal, o lo que
  pasa de `angulo_extra_canto_grados` en un canto) y `angulo_en_tolerancia` (¿dentro de `angulo_maximo_grados`?).
  `MetricasTecnica`, `DetectorDefectos` y el `MonitorEnVivo` de `ui/` las usan; no hay valores ni constantes
  duplicados. Si cambia la regla, se cambia ahí (`tests/evaluacion/test_indicador_angulo_cantos.gd` comprueba que
  indicador y evaluación dan el mismo veredicto).
- Valores en `data/evaluacion/por_defecto.tres` (PENDIENTE VALIDAR). Tests: `tests/evaluacion/test_cantos_evaluacion.gd`
  (una pieza pintada bien con una pasada a 45° en cada canto no tiene zonas sin cubrir ni ángulo incorrecto; pintada
  solo de frente, el canto queda sin cubrir).
