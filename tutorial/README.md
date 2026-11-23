# tutorial/ — tutorial para principiantes y guías visuales

**Responsabilidad:** el modo tutorial por pasos (distancia, pasada recta, solape, pieza entera):
comprobar en directo si el alumno alcanza el umbral de cada paso, guardar su progreso, y las
guías visuales en tiempo real (indicador de distancia en colores, ritmo de pasada, línea de la
siguiente pasada), que **nunca** se ven en modo examen.

Explicación para Fede (qué hace cada paso, cómo se cambian los umbrales):
[docs/tutorial.md](../docs/tutorial.md). Valores en `data/tutorial/por_defecto.tres`.

## Cómo encaja (sin tocar nodos internos de nadie)

- **core/** (`GestorSesion`): cada intento de un paso es una práctica normal en el modo
  `GestorSesion.MODO_TUTORIAL` (cuenta atrás → pintar → evaluación → resultados) y queda en el
  historial con modo `"tutorial"`. `ayudas_visuales_activas()` es true en aprendizaje y tutorial.
- **EventBus:** escucha `sesion_iniciada` y `telemetria_pistola_actualizada`; elige la pieza del
  paso emitiendo `pieza_seleccionada` (como el menú de ui/).
- **Nivel y velocidad:** los criterios salen de `GestorSesion.criterios_practica(pieza)`: en el
  tutorial, siempre con el nivel Fácil (`dificultad_tutorial` en `data/sesion/`), y con la
  velocidad de pasada correcta del equipo de ahora (`core/velocidad_correcta.gd`), que
  `GestorSesion` actualiza en el mismo objeto. No hay velocidad fija en la ficha del tutorial.
- **evaluation/:** usa `MetricasTecnica.calcular()` para detectar pasadas y medir el solape en
  directo: el tutorial mide exactamente lo mismo que la nota. El paso 4 se decide con el
  `ResultadoEvaluacion` normal (`GestorSesion.ultimo_resultado`).
- **pieces/:** busca el caballete por su grupo (`"puesto_pieza"`) y usa
  `PuestoPieza.obtener_pieza()` solo para saber dónde dibujar la línea guía. La línea se pega a
  la cara con unos pocos rayos contra la capa de física "piezas" (solo al cambiar de línea).
- **ui/:** usa sus componentes (`ComponentesUI`, `TemaIndustrial`, `FormatoUI`, `MonitorEnVivo`).

### Ganchos en otros módulos (lo mínimo)

| Dónde | Qué |
|---|---|
| `core/gestor_sesion.gd` | Constante `MODO_TUTORIAL`; `establecer_modo()` la acepta; `ayudas_visuales_activas()` = no examen. |
| `core/principal.tscn` | Nodo `Tutorial` con `controlador_tutorial.gd`. |
| `ui/menu/menu_sesion.gd` | `PantallasTutorial.para_estado()` antes de poner cada pantalla; `abrir_tutorial(nombre)`, `tutorial_disponible()`. `ir_a_paso()` pasa por `_al_cambiar_estado()`. |
| `ui/menu/pantalla_alumno.gd` | El nombre para el tutorial (opción **Tutorial** de la portada): **Empezar tutorial**. Desde el 22 nov 2026 la práctica pide el nombre en su asistente (`ui/asistente/`) y esta pantalla queda solo para el tutorial. |

## Interfaz pública

El paso 4 (`ComprobadorTutorialPieza`) dice, si falla, qué condición ha fallado y con qué valor
(«Sin cubrir: 12 % (máximo 10 %). Repasa el borde de abajo»); la zona la saca del mapa de
espesor de la evaluación (`ResultadoEvaluacionCompleto.mapa`).

`ControladorTutorial` (nodo de la escena principal, grupo `"tutorial"`):

- `ControladorTutorial.buscar(arbol) -> ControladorTutorial` (null si la escena no tiene tutorial).
- `inicializar(ficha)` (los tests, antes de añadirlo al árbol), `ficha`, `progreso`, `guias`.
- `entrar()`, `salir()` (deja el modo que había), `seleccionar_paso(i)` (monta su pieza),
  `empezar_paso(i)`, `activo()`.
- `numero_pasos()`, `paso(i)`, `paso_actual()`, `indice_paso`, `esta_superado(i)`,
  `esta_desbloqueado(i)`, `intentos(i)`, `todos_superados()`, `paso_recomendado()`.
- `comprobador` (del intento en curso), `resultado_del_intento()`
  (`{"indice", "paso_id", "superado", "lineas", "resumen"}`), `pieza_cubierta`.
- `guias_activas()` → `{"distancia", "ritmo", "linea", "reiniciar"}`; **vacío en examen**.
- Señales: `paso_actualizado`, `paso_terminado(indice, superado)`.

`PantallasTutorial.para_estado(estado, menu)`: la pantalla del tutorial para esa fase o null.

## Ficheros

| Fichero | Qué es |
|---|---|
| `controlador_tutorial.gd` | `ControladorTutorial`: pasos, comprobación, progreso, guías y enganche con GestorSesion. |
| `tipos/ficha_tutorial.gd` | `FichaTutorial`: pasos, orden, guías, ruta del progreso. |
| `tipos/paso_tutorial*.gd` | `PasoTutorial` y un tipo por paso (`…Distancia`, `…Pasada`, `…Solape`, `…Pieza`) con sus umbrales. |
| `logica/analizador_pasadas_tutorial.gd` | Pasadas terminadas en directo (con `MetricasTecnica`), en una ventana de telemetría acotada. |
| `logica/comprobador_*.gd` | `ComprobadorPasoTutorial` y uno por tipo de paso: avance, aviso al alumno, superado, líneas del resultado. |
| `logica/planificador_pasadas_tutorial.gd` | Dónde va la línea de la siguiente pasada (separación = franja × (1 − solape)). |
| `logica/progreso_tutorial.gd` | `ProgresoTutorial`: pasos superados por alumno en JSON. |
| `guias/guias_tutorial.gd` | `GuiasTutorial`: las tres guías juntas. |
| `guias/guia_tutorial_distancia.gd` | Anillo de colores y texto donde apunta la pistola. |
| `guias/guia_tutorial_ritmo.gd` | Bola que recorre la línea a la velocidad correcta con el equipo de ahora (`GestorSesion.velocidad_correcta_m_s()`, se recalcula al cambiar boquilla, pomos, presión o producto; `ControladorTutorial` se la pasa en cuanto cambia). |
| `guias/guia_tutorial_linea.gd` | Línea pegada a la cara de la pieza. |
| `ui/pantallas_tutorial.gd` | Qué pantalla del tutorial va en cada fase; textos del objetivo de cada paso. |
| `ui/pantalla_tutorial_pasos.gd` | Lista de pasos, instrucciones, altura de la pieza, empezar y salir. |
| `ui/pantalla_tutorial_pintando.gd` | Objetivo, avance, respuesta en directo e indicadores. |
| `ui/pantalla_tutorial_resultado.gd` | Superado o no, por qué, y qué hacer después. |

## Tests

`tests/tutorial/` (ver `tests/README.md`): lógica con telemetría fabricada, planificador,
ficha de datos, progreso, flujo con los menús reales y la escena principal pintando con el ratón.

## Limitaciones conocidas

- Las líneas guía son **horizontales** (pasadas de lado a lado, de arriba abajo). Las piezas
  que se pintan mejor con pasadas verticales (pestañas del panel perfilado) siguen teniendo
  la línea horizontal. Para cambiarlo haría falta un sentido de pasada en la ficha del paso.
- La "rectitud" de una pasada se mide respecto a la recta entre su principio y su fin; una
  pasada en arco (la muñeca que gira) se ve en la distancia (anillo ámbar o rojo en los
  extremos), no en la desviación lateral.

## Paso «Bordes primero» (Fase 3)

`tipos/paso_tutorial_bordes.gd` (tipo `&"bordes"`), `logica/comprobador_tutorial_bordes.gd` (contorno por
tramos con el punto de impacto en coordenadas de la pieza; superficie plana; aprobado con la evaluación) y
`guias/guia_tutorial_contorno.gd` (el contorno sobre la pieza, ámbar / verde por tramos, que solo se rehace
cuando cambia un tramo). `ControladorTutorial` pone la transformación de la pieza en el comprobador, lleva la
línea guía por el borde de arriba y el de abajo y, con el contorno repasado, a la primera pasada de la
superficie plana. La bola de ritmo va a la velocidad correcta de siempre. Ver docs/tutorial.md.
