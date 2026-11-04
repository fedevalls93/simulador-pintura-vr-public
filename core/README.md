# core/ — arranque, sesión y contratos compartidos

**Responsabilidad:** arrancar el simulador, orquestar la sesión de práctica y definir
los contratos que comparten todos los módulos. Es el único módulo del que dependen
los demás.

## Contenido actual

| Fichero | Qué es |
|---|---|
| `event_bus.gd` | Autoload `EventBus`: las señales con las que se hablan los módulos. |
| `tipos/telemetria_pistola.gd` | `TelemetriaPistola`: estado de la pistola en un instante. |
| `tipos/ficha_producto.gd` | `FichaProducto`: producto de pintura (sólidos, espesores). |
| `tipos/ficha_pistola.gd` | `FichaPistola`: pistola y su abanico. |
| `tipos/ficha_pieza.gd` | `FichaPieza`: pieza a pintar y su especificación. |
| `tipos/criterios_evaluacion.gd` | `CriteriosEvaluacion`: rangos de técnica, defectos y pesos de la nota. |
| `tipos/zona_evaluacion.gd` | `ZonaEvaluacion`: zona de una pieza (bordes, remaches…) en UV, con peso. |
| `tipos/configuracion_sesion.gd` | `ConfiguracionSesion`: cuenta atrás, rango del caballete, historial. |
| `gestor_sesion.gd` | Autoload `GestorSesion`: flujo de la práctica e historial de intentos. |
| `tipos/resultado_evaluacion.gd` | `ResultadoEvaluacion`: nota, métricas y defectos de una práctica. |
| `tipos/preset_calidad.gd` | `PresetCalidad`: preset de calidad gráfica de una plataforma. |
| `fichas.gd` | `Fichas`: carga las fichas de `data/` por identificador. |
| `calidad/calidad.gd` | Autoload `Calidad`: elige el preset de la plataforma y lo aplica. |
| `calidad/monitor_rendimiento.gd` | `MonitorRendimiento`: FPS y tiempo de frame en pantalla (F3) y en consola. |
| `calidad/estadisticas_frame.gd` | `EstadisticasFrame`: cálculo de FPS, tiempo medio y peor frame. |
| `principal.tscn` / `.gd` | Escena de arranque: detecta si hay gafas o modo escritorio. |

## Interfaz pública

### Señales (`EventBus`)

| Señal | Emite | Escuchan |
|---|---|---|
| `sesion_iniciada(id_sesion, ficha_pieza, ficha_producto, ficha_pistola)` | core | gun, paint, evaluation, ui |
| `sesion_terminada(id_sesion, motivo)` | core | paint, evaluation, ui |
| `pieza_seleccionada(ficha_pieza)` | ui | core, pieces |
| `gatillo_cambiado(pulsado, telemetria)` | gun | evaluation, ui |
| `telemetria_pistola_actualizada(telemetria)` | gun | paint, evaluation |
| `pintura_aplicada(telemetria, volumen_emitido_ml, volumen_depositado_ml)` | paint | evaluation |
| `evaluacion_lista(resultado)` | evaluation | ui |

### Calidad gráfica (autoload `Calidad`)

- Al arrancar elige `pico_standalone` en Android y `pc_alta` en el resto
  (`data/calidad/`). Para forzar otro: arrancar con `-- --calidad=<id>`.
- Aplica él mismo: MSAA, nivel de detalle, atlas y filtro de sombras, frecuencia de la
  física y, con gafas, foveado y frecuencia de refresco.
- Señal `preset_aplicado(preset: PresetCalidad)`: cada módulo ajusta lo suyo
  (booth/: sombras y glow).
- `Calidad.preset_actual`, `Calidad.aplicar(preset)`.
- `Calidad.resolucion_mapa_pintura(ficha_pieza) -> int`: resolución del mapa de espesor
  para esa pieza en esta plataforma (para paint/).
- `Calidad.mostrar_monitor(bool)`, `Calidad.monitor_visible()`; tecla **F3**.

### Métodos

- `Fichas.producto(id)`, `Fichas.pistola(id)`, `Fichas.pieza(id)`, `Fichas.criterios(id)` → ficha o `null`.
- `Fichas.listar(carpeta)` → identificadores disponibles (`Fichas.CARPETA_PRODUCTOS`, etc.).
- Cada ficha tiene `validar() -> PackedStringArray` (lista de problemas; vacía = correcta).

### `GestorSesion` (autoload)

Fases: `menu` → `cuenta_atras` → `pintando` → `evaluando` → `resultados` (constantes `ESTADO_*`).

- Preparar: `establecer_alumno(nombre)`, la pieza llega por `EventBus.pieza_seleccionada`
  (pone el producto recomendado y la altura de trabajo de la ficha), `seleccionar_producto(id)`,
  `establecer_modo(&"aprendizaje" | &"examen")`, `establecer_altura_soporte(m)` /
  `ajustar_altura_soporte(pasos)`, `requisitos_pendientes()`.
- Práctica: `iniciar_sesion(pieza_id = "")` (cuenta atrás y después `EventBus.sesion_iniciada`),
  `terminar_sesion(&"completada" | &"cancelada")` (emite `EventBus.sesion_terminada`),
  `repetir()`, `volver_al_menu()`, `cambiar_alumno()`, `ayudas_visuales_activas()`.
- Resultados: escucha `EventBus.evaluacion_lista` (solo el de su `id_sesion`). Si evaluation/
  no contesta en `segundos_max_espera_evaluacion`, muestra resultados sin nota.
  `establecer_vista_pieza(vista, manual)` / `alternar_vista_pieza()`.
- Historial: `historial` (lista de diccionarios), `intentos_de(alumno)`, `alumnos_recientes(n)`;
  se guarda en JSON en `ruta_historial` (por defecto `user://historial/intentos.json`).
- Señales propias: `estado_cambiado`, `cuenta_atras_actualizada`, `configuracion_cambiada`,
  `altura_soporte_cambiada`, `vista_pieza_cambiada`, `resultado_recibido`, `historial_actualizado`.
- `id_sesion` legible: `AAAAMMDD-HHMMSS_nombre-del-alumno`.
- Configuración en `data/sesion/por_defecto.tres`.

### Previsto (aún no existe)

- `principal.tscn` montará rig (xr/), cabina (booth/), pieza (`pieces/puesto_pieza.tscn`),
  menús (`ui/interfaz_sesion.tscn`) y pistola (gun/). Mientras tanto, todo se prueba en
  `ui/demo/prueba_flujo.tscn`.

## Convenciones

- Escala del mundo: **1 unidad = 1 metro** (valor nativo de Godot y OpenXR;
  `XROrigin3D.world_scale` se deja en 1.0).
- Unidades en el nombre de cada campo: `_m`, `_s`, `_um` (µm), `_ml`, `_ml_min`, `_grados`, `_pct`.
- Los tipos de `tipos/` solo definen la forma de los datos: los valores reales van en `data/`.
