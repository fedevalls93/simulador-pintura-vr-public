# feria/ — modo feria

**Responsabilidad:** llevar el simulador a ferias y exposiciones: público que nunca ha usado VR ni ha
pintado, unos 3 minutos por persona y relevo rápido. Guía para el profesor:
[`docs/docente/modo-feria.md`](../docs/docente/modo-feria.md).

```
espera ──gatillo──> mano ──Izquierda/Derecha──> mini tutorial (~45 s, se salta) ──> reto (90 s)
   ^                                                                                  │
   └── «Siguiente persona» / gafas quitadas 5 s / inactividad ── resultado <── evaluando
```

## Qué hay

| Fichero | Qué es |
|---|---|
| `tipos/configuracion_feria.gd`, `tipos/paso_feria.gd` | `ConfiguracionFeria` y `PasoFeria`: la ficha `data/feria/por_defecto.tres` (duraciones, pieza, producto, nivel, pasos del tutorial, consejos, umbral de celebración, combinación de salida, textos). |
| `flujo_feria.gd` | `FlujoFeria`: las fases y cuándo se pasa de una a otra. **Sin nodos**: se prueba en headless. |
| `estado_feria.gd` | `EstadoFeria`: lo único que se guarda (`user://feria.cfg`): modo activo, visitantes de hoy y mejor nota de hoy. Se reinicia cada día. |
| `consejos_feria.gd` | `ConsejosFeria`: los 2-3 consejos cortos a partir de la evaluación (`Recomendaciones`, campo `clave`). |
| `combinacion_salida.gd`, `lector_botones.gd` | `CombinacionSalida`: botones mantenidos unos segundos (salir de feria; en la portada, entrar). `LectorBotones` lee los mandos o la tecla. |
| `ui/interfaz_feria.gd` | `InterfazFeria`: las pantallas (espera, mano, tutorial, reto, evaluando, resultado) en el panel principal. |
| `controlador_feria.gd` | `ControladorFeria`: lo monta en la escena principal (`core/principal.tscn`, nodo `Feria`) y lo conecta con `GestorSesion`, el rig y la pistola. |

## Cómo se engancha (sin tocar los módulos de dentro)

- **Pantallas:** el menú de la práctica (`MenuSesion`) se **suspende** (`suspender(true)`) y el panel principal
  lleva `InterfazFeria`. El visitante no llega a ningún menú avanzado: solo hay los botones de cada fase.
- **Mandos:** con feria activa, `principal.gd` ignora las acciones que llevan a menús (pausa, menú de mano,
  ayudas, coger paneles, aceptar/atrás) y `RigAlumno.reguladores_bloqueados` deja los pomos quietos. Quitarse
  las gafas no abre la pausa: el flujo vuelve a la espera.
- **Sin guardar nada:** `GestorSesion.historial_activo`, `RegistroSesion.exportar_informe`,
  `GuardadoIntento.guardar_intentos` y `Repeticion.guardar_grabaciones` pasan a `false`; los ajustes del jugador
  son una copia sin fichero (`AjustesJugador.establecer_compartidos`) y se devuelven los del profesor al salir.
- **Práctica:** alumno «Feria», `panel_plano`, `acabado_poliuretano` (esmalte monocapa), nivel Fácil, modo
  aprendizaje (ayudas y mapa de calor en directo). El tutorial y el reto son prácticas de verdad: el tutorial se
  cancela al pasar al reto, así que la pieza empieza limpia.
- **Entrar y salir:** `EventBus.feria_pedida(activar)` lo atiende `Arranque` (`portada/arranque.gd`): guarda el
  modo y cambia de escena. Se pide desde la opción *Modo feria* del menú principal de la portada (con
  confirmación Sí / No: textos y tiempo en `data/feria/`; `Arranque._al_elegir_opcion_de_portada`), con el botón
  *Modo feria* del panel del profesor (`ui/profesor/`, solo PC), con la combinación de botones en la portada
  (`Arranque`) y, para salir, con la combinación de salida del propio modo. Si el modo
  estaba guardado como activo, `Arranque` arranca directamente en feria.
- **Espectador (PC):** `VistaEspectador` enseña lo que pinta el visitante y, al terminar, la nota y el mapa de
  calor en grande (`mostrar_resultado_feria`).

## Salir: combinación, no PIN

Mantener **los dos grips + el botón de menú del mando izquierdo** 5 s (en el PC, **F9**). Elegida porque no existe
teclado para un PIN en las gafas sin dar al visitante un menú, y porque tres botones a la vez durante 5 s no se
hacen sin querer. Se cambia en `data/feria/por_defecto.tres` (`validar()` exige ≥ 2 botones y ≥ 2 s).

## Tests

`tests/feria/`: `test_flujo_feria.gd` (flujo completo, reinicio al quitarse las gafas, contador y mejor nota),
`test_estado_feria.gd`, `test_combinacion_salida.gd`, `test_consejos_feria.gd`, `test_datos_feria.gd`,
`test_modo_feria_escena.gd` (la escena principal de verdad: pantallas, nada guardado, ningún botón lleva a
menús, sin la combinación no se sale, el modo se mantiene al reiniciar), `test_arranque_feria.gd` (arranque,
panel del profesor, vista de espectador), `test_menu_feria.gd` (la opción del menú normal también sin panel del
profesor, la confirmación, que activa y guarda, y que la combinación de entrada y la salida siguen) y `test_legibilidad_feria.gd` (mínimos de `data/legibilidad/`, todo cabe
a la vez).
