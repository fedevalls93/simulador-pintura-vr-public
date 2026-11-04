# data/ — fichas de configuración

**Responsabilidad:** todos los valores técnicos de pintura (productos, pistolas,
piezas, criterios de evaluación). **Ningún valor técnico va en el código**: el código
lee estas fichas con `Fichas.producto(id)`, `Fichas.pistola(id)`, etc. (core/).

| Carpeta | Tipo de ficha | Fichas por defecto |
|---|---|---|
| `productos/` | `FichaProducto` | `imprimacion_epoxi`, `acabado_poliuretano` |
| `pistolas/` | `FichaPistola` | `hvlp_gravedad_1_3` |
| `piezas/` | `FichaPieza` | `panel_plano`, `panel_carenado`, `panel_remachado` |
| `evaluacion/` | `CriteriosEvaluacion` | `por_defecto` |
| `sesion/` | `ConfiguracionSesion` | `por_defecto` (cuenta atrás, caballete, historial) |
| `calidad/` | `PresetCalidad` | `pc_alta`, `pico_standalone` |
| `criterios_evaluacion.tres` (fichero suelto) | `ConfiguracionEvaluacion` (evaluation/) | — |

Cómo añadir una pieza nueva solo con una ficha: ver `pieces/README.md`.

`criterios_evaluacion.tres` completa a `evaluacion/por_defecto.tres` con lo que solo usa la
evaluación: pesos por zona, reparto de la técnica, penalización de defectos, niveles y
recomendaciones. Los 5 pesos principales de la nota siguen en `evaluacion/por_defecto.tres`.
Explicación completa en `docs/evaluacion.md`.

El nombre del fichero (sin `.tres`) es el identificador y debe coincidir con su campo `id`.

## Cómo editar los valores (Fede)

Son ficheros de texto: se abren con cualquier editor (TextEdit, VS Code…). Cada valor
está en una línea `nombre = valor`, con el punto como separador decimal (`0.15`, no `0,15`).
Las líneas que empiezan por `;` son comentarios.

**Importante:** si se guarda una ficha desde el editor de Godot, Godot borra los
comentarios `;` (y con ellos las marcas "PENDIENTE VALIDAR"). Por eso mejor editarlas
con un editor de texto. Después, `tools/check.sh` comprueba que siguen siendo coherentes.

Los presets de `calidad/` no son valores de pintura sino de rendimiento (sombras, MSAA,
foveado, frecuencia, resolución máxima del mapa de pintura); se ajustarán al probar con
las gafas (`docs/pruebas-pendientes-gafas.md`).

## Valores pendientes de validar por Fede

Los de CLAUDE.md, y otros que el modelo necesita y que se han puesto provisionalmente
(marcados "no viene de CLAUDE.md" en la ficha).

| Ficha | Campo | Valor | Origen |
|---|---|---|---|
| imprimacion_epoxi | espesor seco objetivo / mín / máx | 20 / 15 / 25 µm | CLAUDE.md |
| imprimacion_epoxi | sólidos en volumen | 35 % | provisional |
| acabado_poliuretano | espesor seco objetivo / mín / máx | 60 / 50 / 75 µm | CLAUDE.md |
| acabado_poliuretano | sólidos en volumen | 45 % | provisional |
| hvlp_gravedad_1_3 | tipo / boquilla | HVLP de gravedad / 1,3 mm | CLAUDE.md |
| hvlp_gravedad_1_3 | caudal máximo | 200 ml/min | provisional |
| hvlp_gravedad_1_3 | anchura de abanico | 22 cm a 15 cm | provisional |
| hvlp_gravedad_1_3 | alto/ancho de la elipse | 0,25 | provisional |
| hvlp_gravedad_1_3 | sigma de la gaussiana (fracción del semieje) | 0,4 | provisional |
| hvlp_gravedad_1_3 | eficiencia de transferencia base | 65 % | provisional |
| por_defecto | distancia óptima / aceptable | 15–20 cm / 12–25 cm | CLAUDE.md |
| por_defecto | velocidad de pasada óptima | 0,3–0,6 m/s | CLAUDE.md |
| por_defecto | solape objetivo / tolerancia | 50 % / ±15 % | CLAUDE.md / provisional |
| por_defecto | ángulo máximo respecto a la normal | ±10° | CLAUDE.md |
| por_defecto | descuelgue | húmedo > 2 × húmedo objetivo | CLAUDE.md |
| por_defecto | "sin cubrir" | seco < 10 % del objetivo | provisional |
| por_defecto | pesos de la nota (espesor, uniformidad, técnica, eficiencia, defectos) | 35 / 20 / 25 / 10 / 10 % | provisional |
| piezas (las tres) | peso de cada zona: general / bordes / nervio / remaches | 1 / 1,5 / 1,5 / 2 | provisional |
| piezas (las tres) | anchura de la zona "bordes" | 3 cm (2,5 cm arriba y abajo en el panel remachado) | provisional |
| piezas (las tres) | consejos de cada zona (texto para el alumno) | ver fichas | provisional |
| piezas (las tres) | altura de trabajo del centro de la pieza | 1,2 m | provisional |
| sesion/por_defecto | cuenta atrás / espera máx. evaluación / alternancia acabado–espesor | 3 s / 15 s / 4 s | provisional |
| sesion/por_defecto | rango de altura del caballete | 0,8–1,7 m (pasos de 5 cm) | provisional |
| criterios_evaluacion | peso de zonas (borde / general) y zonas críticas | 2 / 1; borde crítico | provisional |
| criterios_evaluacion | uniformidad 0 cuando desviación / media llega a | 0,5 | provisional |
| criterios_evaluacion | reparto de la técnica (distancia, velocidad, ángulo, solape, gatillo) | 30 / 25 / 15 / 20 / 10 % | provisional |
| criterios_evaluacion | crédito por distancia aceptable (no óptima) | 50 % | provisional |
| criterios_evaluacion | longitud mínima de una pasada | 15 cm | provisional |
| criterios_evaluacion | área mínima de un defecto | 2 cm² | provisional |
| criterios_evaluacion | penalización (descuelgue, exceso, falta, sin cubrir) | 0,5 / 0,2 / 0,2 / 0,4 | provisional |
| criterios_evaluacion | parada que se señala como causa | 0,5 s | provisional |
| criterios_evaluacion | pasadas sobre la misma zona = solape excesivo | 3 | provisional |
| criterios_evaluacion | tope si un borde queda sin cubrir | > 5 % → nota máx. 4,5 | provisional |
| criterios_evaluacion | niveles apto / bien / excelente | 5 / 7 / 9 | provisional |
