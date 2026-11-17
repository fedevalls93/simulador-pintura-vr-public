# xr/ — rig de realidad virtual y modo escritorio

**Responsabilidad:** el "cuerpo" del alumno: cabeza y mandos en VR (OpenXR) o, sin
gafas, una cámara y una pistola controladas con ratón y teclado (modo escritorio,
obligatorio para desarrollar en el Mac). Traduce la entrada de cada plataforma a lo
mismo: un anclaje para la herramienta, una apertura de gatillo 0–1, acciones (pausa,
menú de mano, ayudas, coger un panel, reguladores), joysticks y vibración. También sigue
el ciclo de vida de la sesión de OpenXR (quitarse y ponerse las gafas).

No emite nada en `EventBus`: la pistola (gun/) es quien publica gatillo y telemetría.

## Ficheros

| Fichero | Qué es |
|---|---|
| `rig.tscn` / `rig_alumno.gd` | `RigAlumno`: `XROrigin3D` con cámara y dos mandos + el control de escritorio. Decide el modo al arrancar. |
| `control_escritorio.gd` | `ControlEscritorio`: cámara, pistola que sigue al ratón y texto de ayuda en pantalla. |
| `rampa_gatillo.gd` | `RampaGatillo`: convierte el clic (todo o nada) en un gatillo analógico que sube y baja con rampa. |
| `ciclo_sesion_xr.gd` | `CicloSesionXR`: estado de la sesión OpenXR (señales + sondeo de `get_session_state()` en cada frame), pausa y reanudación de Android y presencia; decide si las gafas están "en uso" en cualquier orden de eventos y escribe una línea `[sesion_xr]` por cada cambio. Sin nodos (tests en headless). |
| `vigilante_dispositivo.gd` | `VigilanteDispositivo`: un mando se da por perdido solo tras `segundos_gracia_mando` sin señal. |
| `controles/` | Mapeo de mandos y teclas: `ConfiguracionControles` y `AsignacionControl` (datos en `data/controles/por_defecto.tres`), `MapaControles` (traduce botón o tecla → acción, espejo para zurdos, validación) y `PasosEje` (joystick → pasos con repetición). |
| `demo/demo_rig_pistola.tscn` | Banco de prueba: rig + pistola + un panel (sin pintura). Hace de gestor de sesión propio; la tecla G guarda la telemetría en CSV. El simulador completo está en `core/principal.tscn`. |

## Interfaz pública (`RigAlumno`)

Métodos:

- `es_vr() -> bool` — si se está usando con gafas.
- `obtener_anclaje_herramienta() -> Node3D` — mano elegida (VR) o punto que sigue al ratón (escritorio).
- `sujetar_herramienta(herramienta: Node3D)` — cuelga la pistola del anclaje activo; el rig la
  cambia de sitio solo al cambiar de mano o de modo (y llama a su `reiniciar_seguimiento()` si lo tiene).
- `obtener_apertura_gatillo() -> float` — 0 = suelto, 1 = a fondo. Vale 0 mientras el gatillo
  está bloqueado.
- `establecer_gatillo_bloqueado(bloqueado: bool)` / `gatillo_bloqueado()` — mientras el ratón o
  el rayo de menú de la mano de la pistola apunta a un panel, core/principal lo bloquea: ese
  clic es para el menú y la pistola no pinta.
- `obtener_mando(mano) -> XRController3D` — el mando de una mano (para colgarle el rayo de los menús).
- `encuadrar_escritorio(posicion, direccion, distancia_herramienta_m)` — sin gafas, coloca la
  cámara y la profundidad a la que va la pistola (con gafas no hace nada).
- `obtener_camara_escritorio() -> Camera3D` — null con gafas. `obtener_camara()`: la que ve el alumno.
- `obtener_eje(accion) -> Vector2` — joystick de `ACCION_DESPLAZAR` o `ACCION_GIRAR_PIEZA` con la
  zona muerta quitada (sin gafas, de las flechas y Z/X).
- `obtener_mano_libre()` — la mano que no lleva la pistola.
- `gafas_en_uso()`, `mando_disponible(mano)` — con gafas; sin ellas, siempre true.
- `usar_interfaz_xr(interfaz, real)` — engancha la interfaz OpenXR (los tests pasan una simulada).
- `establecer_apertura_solo_aire(apertura)` — sin gafas, la apertura de Ctrl + clic.
- Propiedades públicas: `mapa_controles` (MapaControles), `ciclo_sesion` (CicloSesionXR),
  `es_android` (los tests la cambian).
- `vibrar(amplitud: float)` — vibración del mando de la pistola (0–1); se llama en cada frame
  mientras deba vibrar. Sin gafas no hace nada.
- `establecer_mano_pistola(mano)` / `obtener_mano_pistola()` — `"derecha"` (por defecto) o
  `"izquierda"`. También es la propiedad exportada `mano_pistola`.
- `RigAlumno.remapear_gatillo(valor, zona_muerta, a_fondo)` — conversión del gatillo del mando (estática).

Señales locales:

- `modo_cambiado(es_vr: bool)`
- `ajuste_pedido(parametro: StringName, pasos: int)` — `parametro` es `&"caudal"`, `&"abanico"` o
  `&"presion"`; `pasos` +1 abre, −1 cierra.
- `accion_pedida(accion)` / `accion_soltada(accion)` — botón o tecla de una acción
  (`MapaControles.ACCION_*`: pausa, menu_mano, ayudas, coger_panel…).
- `anclaje_herramienta_cambiado(anclaje: Node3D)`
- `gafas_en_uso_cambiado(en_uso)`, `pose_recentrada` (el sistema ha recentrado el espacio: core/principal vuelve a poner la pausa delante de los ojos), `mando_disponible_cambiado(mano, disponible)`

El rig cumple el contrato de "fuente de entrada" que espera `Pistola.establecer_fuente_entrada()`.

## Controles

Los dice `data/controles/por_defecto.tres` (no están en el código). Explicación para Fede y
tabla completa: [`docs/controles.md`](../docs/controles.md). Por defecto, con la pistola en la
derecha (con la izquierda se espeja todo menos la pausa: la Pico 4 solo tiene botón de menú
en el mando izquierdo):

| Mando | Control | Acción | Tecla |
|---|---|---|---|
| Pistola | Gatillo | Pintar (los primeros 35 % solo aire) | Clic izq. (Ctrl+clic: solo aire) |
| Pistola | A / B | Caudal − / + | 1 / 2 |
| Pistola | Joystick | Girar la pieza en el soporte giratorio | Z / X |
| Izquierdo | Menú | Menú de pausa | Esc |
| Libre | X | Abrir / cerrar el menú de mano | Tab |
| Libre | Y | Ayudas visuales (solo aprendizaje) | C |
| Libre | Grip | Coger un panel y moverlo | Rueda pulsada |
| Libre | Joystick | Recorrer listas y ajustar el valor elegido | Flechas |
| — | — | Abanico − / +, presión − / + (también en el menú de mano) | 3 / 4, 5 / 6 |

Solo en escritorio: botón derecho + ratón (mirar), WASD / Q E / Mayús (moverse), rueda
(alejar / acercar la pistola), Mayús + clic (medio gatillo), R (girar el abanico 90°),
H (ocultar la ayuda).

## Sesión de las gafas (quitárselas y ponérselas)

`CicloSesionXR` recibe los estados de OpenXR (señales `session_*` e `instance_exiting`, y
`get_session_state()` en cada frame para las que no tienen señal o se pierden), la pausa y
reanudación de Android (`NOTIFICATION_APPLICATION_PAUSED/RESUMED`) y la presencia
(`user_presence_changed`). Las gafas están **en uso** solo en `FOCUSED`, con la aplicación
delante y alguien con ellas puestas. Llegar a `FOCUSED` deshace un aviso de Android o de
presencia que se haya quedado sin su vuelta: funciona en cualquier orden.

- **Android (Pico):** con la sesión parada (`STOPPING`/`IDLE`) se sigue en modo VR esperando a
  que vuelva. Antes pasaba a escritorio (`use_xr = false`), dejaba de mandar imágenes a las
  gafas y no volvía nunca a VR (la portada) o se quedaba en pausa para siempre (la práctica).
- **PC:** con la sesión parada o perdida se pasa al ratón (el profesor puede terminar el
  intento) y, cuando vuelve a `READY`, otra vez a VR.
- **Mandos:** sin foco OpenXR no actualiza la entrada, así que no se vigilan. Al volver el foco,
  si alguno se había dado por perdido, se avisa de que ha vuelto: antes no se avisaba y la
  pausa "mando sin señal" no se quitaba nunca (era el cuelgue al quitarse las gafas).
- El rig va con `PROCESS_MODE_ALWAYS`: aunque alguien pause el árbol (`get_tree().paused`),
  los mandos se mueven y la vuelta se detecta. El simulador no usa `get_tree().paused`.
- Cada cambio escribe en la consola (logcat en las Pico) una línea como
  `[sesion_xr] FOCUSED -> VISIBLE (señal session_visible)`, además de `[sesion_xr] aplicación:
  primer plano -> segundo plano`, `presencia: …` y `gafas EN USO / SIN USAR`.
- Tests: `tests/xr/test_ciclo_sesion_xr.gd` (órdenes raros, señales perdidas, árbol en pausa)
  y `tests/ui/test_menus_flotantes.gd` (pausa automática y vuelta en la escena principal).
  Probado también con Monado (ver `docs/dependencias.md`).

## Notas

- **Pistola sin gafas** (`ControlEscritorio.pistola_paralela_a_la_vista`, activado): la pistola
  apunta siempre hacia donde mira la cámara y el ratón la mueve por un plano paralelo a la
  vista. Mirando la pieza de frente queda perpendicular a ella y a distancia constante, como
  la mueve un pintor; así la evaluación del ángulo y la distancia tiene sentido con el ratón.
  Desactivado, apunta por el rayo del ratón (se inclina hacia los bordes de la pantalla).
- Sin gafas no se ven las bolitas de las manos (los mandos no se mueven).
- El modo se decide al arrancar: si OpenXR se inicializó (gafas conectadas), modo VR. Ver
  *Sesión de las gafas* para lo que pasa si la sesión se para.
- Con gafas, los frames de física se igualan a la frecuencia de las gafas (72/90 Hz) para que
  haya una muestra de telemetría por imagen. Lo hace el autoload `Calidad` de core/ (es el
  único que toca la frecuencia de la física).
- Los mandos usan la pose `aim` (apuntar). Si la pistola no queda bien en la mano, se corrige la
  posición/giro del nodo `AnclajeHerramienta` de cada mano en `rig.tscn`.
- El mapa de acciones de OpenXR es el que crea Godot por defecto: `openxr_action_map.tres`, en
  la raíz del proyecto y versionado. Su perfil de Pico 4
  (`/interaction_profiles/bytedance/pico4_controller`) ya tiene todo lo que usa
  `data/controles/`: `trigger`, `menu_button` (solo mando izquierdo), `ax_button`/`by_button`
  (X/Y y A/B), `grip_click`, `primary` (joystick) y `haptic`. No se ha tocado: si una sola ruta
  del perfil fuera incorrecta, el runtime rechazaría el perfil entero y los mandos se
  quedarían sin señal (como pasó con OpenXR 1.1).

## Manos para la rutina de preparación (fase 3d)

- `RigAlumno.entrada_mano(mano)` → `EntradaMano` (`core/tipos/`): pose, velocidad, agarre (squeeze) y gatillo de cada mando. Sin gafas, lo
  fabrica `xr/manos_escritorio.gd` (`ManosEscritorio`) con el ratón y el teclado: la mano **derecha** es la del ratón (flota sobre la mesa;
  clic = coger / soltar; rueda = inclinar, 5° por muesca; Mayús + rueda = subir y bajar) y la **izquierda** es el gatillo del cronómetro (espacio).
  Los valores salen de `data/rutina/`. El mismo código de `rutina/` decide el resultado con los dos manejos.
- `activar_manos_escritorio(activas, altura_mesa_m)`, `establecer_consulta_agarre(consulta)`, `vibrar_mano(mano, amplitud)`.
- Con la mesa a la vista, sin gafas, el clic izquierdo y la rueda son de las manos y no de la pistola (que cuelga de su gancho).

## Pistola, trapo y contexto «rutina» (fase 3d-2)

- Con la mesa a la vista, la **pistola es un objeto más** de `rutina/` (`AgarreObjetos`, solo la coge la mano de la pistola, con el agarre cerca del
  gancho): `core/principal.gd` la pasa a la mano (`sujetar_herramienta`) al cogerla y la cuelga al soltarla.
- **Sin gafas** (`ManosEscritorio`): la tecla **G** (acción `pistola_mesa`, **contexto `"rutina"`** de `data/controles/`, solo con la mesa a la vista)
  coge o cuelga la pistola. Con la pistola en la mano, el clic es el gatillo y la rueda aleja la pistola, **salvo con la boquilla dentro del cubo de
  purga, donde la rueda gira la boquilla** (30° por muesca; `EntradaMano.giro_grados`). Sin la pistola, el ratón es la mano (clic = coger / soltar, rueda =
  inclinar) y **arrastrar el ratón con el trapo** en la mano es frotar.
- `MapaControles`: contexto nuevo `CONTEXTO_RUTINA` (`vale_en(a, menu_abierto, rutina_abierta)`); `RigAlumno.consulta_rutina_abierta`,
  `activar_pistola_escritorio()`, `establecer_consulta_boquilla_en_cubo()`. Con gafas el giro sale de la pose de la muñeca (alrededor del eje de la pistola).
