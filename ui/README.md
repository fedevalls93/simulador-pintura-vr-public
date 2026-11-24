# ui/ — menús VR y de escritorio

**Responsabilidad:** todo lo que el alumno y el profesor ven y tocan fuera de la pistola:
el flujo de la práctica en un panel 3D (VR y escritorio), las ayudas en directo del modo
aprendizaje, la pantalla de resultados y la ventana del profesor en el PC.

## Flujo (lo dirige `GestorSesion`, de core/)

1. **Asistente de la práctica** (`asistente/`, `AsistentePasos`; pasos, títulos y textos en
   `data/asistente/practica.tres`): una decisión por pantalla, **Nombre → Dificultad → Pieza → Pintura → Producto →
   Equipo → Preparación → Resumen**, con Atrás (no en el primero), Siguiente amarillo (apagado hasta que el paso está completo; en el
   resumen, **Empezar**), «Menú principal» arriba a la izquierda con doble confirmación y «PASO 3 DE 8» arriba a la
   derecha. Lo elegido vive en `EleccionPractica` (core/eleccion/) y se recuerda por alumno (`ListaJugadores`,
   core/jugadores/). Cada paso es un `PasoAsistente` (`asistente/pasos/`): **Nombre** (lista alfabética, nombre nuevo
   con `TecladoVirtual`, pulsación larga para borrar «solo de la lista» o «todos sus datos»), **Dificultad** (y el modo),
   **Pieza** (nombre e icono; se monta en el caballete; altura con − / +), **Pintura** (sistema y color de cada capa con
   la regla de contraste de `OpcionesPintura`), **Producto** (una zona por capa), **Equipo** (pistola, boquilla, presión),
   **Preparación** (`paso_preparacion.gd`: dos botones grandes, **Mezclar en la mesa** o **Ya preparada**; la mesa es opcional)
   y **Resumen**. La **práctica rápida** es el mismo asistente con `data/asistente/practica_rapida.tres` (**Nombre → Preparación →
   Resumen**; en el resumen, `ResumenPracticaRapida`: la práctica del anterior, la altura, «Cambiar pieza» y «Tutorial»). Detalle, regla de contraste, cómo añadir un paso o un modo: `docs/menus.md` («Asistente de la
   práctica»). La entrada al **tutorial** desde la portada sigue pidiendo el nombre en `menu/pantalla_alumno.gd`
   (`PantallaAlumno`, «Empezar tutorial»): mientras se está en él, `MenuSesion` enseña sus pantallas
   (`PantallasTutorial.para_estado()`) en lugar de las del menú, pintando y resultados.
2. **Empezar** del resumen pasa lo elegido a `GestorSesion` (`EleccionPractica.aplicar`: nombre, dificultad, modo, pieza,
   un producto suelto o un sistema con el producto de cada capa, el color de cada capa, la pistola y la preparación) y a la
   pistola (ficha, boquilla y presión), y abre **Antes de pintar** (abajo): el flujo de juego de siempre. En la práctica rápida,
   **Empezar** solo pasa el nombre y la preparación: con «Ya preparada» se pinta ya; con «Mezclar en la mesa», a Antes de pintar.
3. **Antes de pintar** (`menu/pantalla_equipo.gd`, `PantallaEquipo`): el equipo como **rutina guiada** (apartado 6.2 de
   `docs/docente/base-libro.md`). A la izquierda, **7 pasos numerados**: 1 Lee la ficha → 2 Boquilla → 3 Mezcla → 4 Viscosidad
   → 5 Presión de aire → 6 Abanico → 7 Mano y color (fase 3d: **Mezcla** y **Viscosidad** se hacen con las manos en la **mesa de
   preparación** de `rutina/`, que se ve mientras esta pantalla está abierta; la marca ✓ sale cuando el simulador ve el paso hecho, en
   examen no hay marcas; la nota de la franja de «hecho» pasó al rótulo y al tooltip para que quepan los siete pasos y «Siguiente paso»); a la
   derecha, el paso elegido con los datos de la ficha del
   producto y su ajuste (boquilla, manómetro con el rango del producto, abanico, mano y color). Cada paso lleva su
   marca (`RutinaPrevia`, core/): **✓ en verde** lo que cumple la ficha (`boquillas_adecuadas_mm`, presión,
   viscosidad), **⚠** lo que no (se puede pintar igual: sale el defecto), **·** lo que no se compara. Abajo, la lista de
   **«hecho»**: «Limpiar la pistola», «Drenar el filtro de aire» y «Trapo antiestático» (el último paso antes de pintar). Con la
   preparación, limpiar la pistola y el trapo los ve el simulador (se marcan solos; con «Ya preparada», ya hechos); drenar el filtro
   se marca a mano hasta el PR 3d-3 de `docs/propuesta-fase-3d.md`. Con «Ya preparada» no hay mesa: mezcla y viscosidad salen ✓. Ajusta la pistola de gun/ por su
   interfaz pública (`MenuSesion.pistola`, la pone core/principal): los mismos valores que el menú de mano. **No
   bloquea Empezar**; en aprendizaje, el pie avisa de lo que no cumple la ficha y de lo que falta marcar; en **examen,
   sin pistas** (la ficha se ve, las marcas y los avisos no). **Práctica rápida**: pasa por aquí solo con «Mezclar en la mesa»
   (Atrás vuelve a ella). El **tutorial** nunca pasa por aquí, y el **modo feria** tampoco recorre estos pasos: se elige en el
   menú principal de la portada (**Modo feria**, con confirmación Sí / No, `portada/menu/`) y trae sus propias pantallas (`feria/`). Entre capas de un sistema, **«Preparar el
   equipo»** (`PantallaEntreCapas`) la abre para el producto de la capa elegida (`PantallaEquipo.new(menu, capa)`;
   `MenuSesion.mostrar_equipo_entre_capas()`): se puede cambiar de boquilla, presión, abanico y color antes de la capa
   siguiente; **Atrás** y **Listo** vuelven a las capas con la misma capa elegida.
4. **Cuenta atrás** → **Pintando** (el panel pasa a su sitio de la práctica **en la misma pared de la cabina**:
   panel `practica` de `data/anclaje_paneles/`; en aprendizaje muestra distancia, velocidad y ángulo con semáforo y el
   **panel de cobertura**, `comun/panel_cobertura.gd`: mapa de calor grande con leyenda, leído cada 1,5 s
   y calculado en otro hilo; su lado en texels sale del preset de calidad) → **Terminar**. **Ayuda de oreo**
   (solo aprendizaje): en el pie, entre «Cancelar» y «Dejar secar», «Mano húmeda: espera 10 min antes de repasar» mientras
   la mano anterior siga húmeda (`GestorSesion.aviso_oreo()`, `AyudaOreo`; el tiempo es el `tiempo_oreo_s` del producto).
   Con la rutina pedida, el pie lleva también **«Rellenar»** (`PantallaPintando.boton_rellenar`): abre la mesa con el reloj en marcha para
   mezclar más pintura y verterla a mano en el depósito de la pistola; pulsado otra vez («Listo»), lo que se haya vertido pasa a la pistola.
5. **Resultados**: nota (con el motivo si se ha limitado por una zona crítica sin cubrir),
   apartados, 8 métricas con semáforo, los 3 consejos de evaluation/ y el mapa de espesor
   sobre la propia pieza (alterna solo con el acabado; los botones lo fijan). La leyenda usa
   los colores del mapa de calor de evaluation/ (azul = falta, gris claro = bien, rojo = sobra).
   Descuelgues con caída (y los puntos que restan), avisos del equipo y el resumen de ahorro.
   Se construye **por partes, una por frame** (nota y botones primero) para no parar las
   gafas; `completar_construccion()` la acaba ya (tests).
   Botones: Repetir, Cambiar pieza, Otro alumno.

Capturas de cada pantalla (renderizadas con la escena principal y una práctica pintada con el
ratón, `tools/capturas.sh`): `docs/capturas/menu-1-alumno.png` (el nombre), `menu-2-pieza.png`, `menu-3-pintura.png`,
`menu-4-pintando.png` y `menu-5-resultados.png`.

## Navegación común (`comun/marco_menu.gd`, `MarcoMenu`)

Todas las pantallas que son menús (pasos del menú, práctica rápida, recuperar, Repetir
sesiones, resultados, pantallas del tutorial, las tres de la pausa, el menú de mano y las de la
portada) heredan de `MarcoMenu` o lo llevan dentro: título, `contenido` en un ScrollContainer
(red de seguridad: nunca se corta, y ninguna pantalla debería necesitarlo; aviso `▼ MÁS ABAJO`), pie con Atrás (`poner_atras`) y Aceptar
(`poner_aceptar`) y `pie_centro` para lo demás. `vigilar_cambios()` avisa al volver con algo sin
aceptar. Los mandos llegan por `InterfazSesion.hay_menu_abierto() / atras() / aceptar() /
desplazar(paso_x, paso_y, mando, mando_alternativo)` (y en la portada, por `Portada`), con los
botones de `data/controles/` de contexto `"menu"`. Auditoría y botones: `docs/menus.md`.
Los paneles son lo bastante grandes (hasta ~60° × 45° a su distancia) para que todo se vea a la vez; las
listas largas son rejillas (`ComponentesUI.rejilla()`) o `ListaCompleta` (un ScrollContainer que pide el
alto de su contenido). Las pocas pantallas que no caben están en `NO_CABEN` (`tests/ui/encaje_menus.gd`) y en
`docs/menus.md`.
Comprobación de que nada se corta, de que no hay que desplazar y de que se lee (mínimos de legibilidad): `tools/comprobar_menus.sh`;
tests: `tests/ui/test_navegacion_menus.gd`, `tests/ui/test_legibilidad_menus.gd`.

## Cómo se maneja el panel 3D

`PanelMenu3D` dibuja una interfaz 2D (Control) en un SubViewport pegado a un rectángulo.
El SubViewport es solo 2D (`disable_3d`), de una vista y nunca usa la vista de las gafas
(`use_xr`): con gafas, lo único que se dibuja para los dos ojos es la ventana principal.
`pausar_redibujado(true/false)` deja la pantalla quieta con la última imagen (lo usa el
diagnóstico multivista de `core/calidad/`).
Un puntero calcula dónde corta su rayo al panel y le envía eventos de ratón:

- **VR**: `PunteroMando` colgado de un `XRController3D` (rayo amarillo; pulsar = gatillo,
  acciones `trigger_click` / `select_button`). Se añade con `InterfazSesion.crear_puntero_mando(mando)`.
- **Escritorio**: `PunteroRaton` usa la cámara activa y el ratón (clic, rueda y teclado en los campos de texto).

**Campos de texto:** se crean siempre con `ComponentesUI.campo_texto()`, que apaga el teclado
del sistema (`virtual_keyboard_enabled = false`): en las Pico, el teclado de Android tapaba la
escena y dejaba el simulador bloqueado. En VR se escribe con `TecladoVirtual`. Además,
`PanelMenu3D` se lo quita a cualquier `LineEdit`/`TextEdit` que aparezca dentro del panel, y
`tests/test_teclado_sistema.gd` falla si algún fichero crea un campo de otra manera.

## Anclaje de los paneles a la pared (`anclaje/`)

Todos los paneles de menú (portada, menú, práctica, feria y pausa) llevan **un solo componente**,
`AnclajePanel`: nacen acoplados a una pared de la cabina, se sueltan con el grip del mando libre (o la rueda
pulsada), se acoplan al soltarlos cerca de su zona (imán y aviso «se acoplará aquí») o con «Volver a la
pared», y un panel soltado se queda donde está. Comportamiento, datos y tabla de tamaños: `docs/menus.md`,
«Menús anclados a la pared».

| Fichero | Qué es |
|---|---|
| `anclaje_panel.gd` | `AnclajePanel`: el componente (coger, llevar, imán, acoplar, perfiles, `abrir()` de la pausa, asa «Volver a la pared»). |
| `calculo_anclaje.gd` | `CalculoAnclaje`: lógica pura (paredes, sitio y escala, imán, decisión al soltar, «a la vista»). |
| `configuracion_anclajes.gd`, `ficha_anclaje_panel.gd` | Datos de `data/anclaje_paneles/por_defecto.tres`. |
| `contexto_anclaje.gd` | `ContextoAnclaje`: cabina, sitio del alumno, estatura y cabeza (datos, no nodos). |
| `registro_paneles.gd` | `RegistroPaneles`: ids de los paneles y la excepción (el menú de mano). |

`InterfazSesion.establecer_cabina()` le dice dónde está la cabina (lo llama core/principal);
`establecer_modo_feria()` cambia el papel del panel principal; `coger_panel()` / `soltar_panel()` son los de
siempre. El **menú de mano queda fuera**: nace en la muñeca y no se suelta ni se acopla.

Los dos usan la misma lógica (`PunteroMenu`), así que lo que funciona con el ratón funciona con el mando.

**Dos tamaños por panel:** `resolucion_logica_px` (la maqueta: las coordenadas de los controles) y
`resolucion_px` (los píxeles con que se dibuja; en las Pico, la pausa y el menú de mano al 75 %).
`interseccion_rayo()` devuelve el píxel **dibujado** y `enviar_movimiento()` / `enviar_boton()` lo pasan
a la maqueta (`pixel_a_maqueta()`) antes de empujar el evento al SubViewport; el SubViewport reparte los
eventos en coordenadas de maqueta. Sin esa conversión el clic cae al 75 % del sitio (fallo visto con las
gafas en la pausa). `tests/ui/test_puntero_paneles.gd` lo vigila: el rayo al centro de cada botón de
cada menú pulsa ese botón y no otro, con cada panel acoplado y suelto. La pausa se acopla a su sitio de la
pared (o sale delante si el alumno no la tiene a la vista) al abrirla, al ponerse las gafas y al recentrar
(`InterfazSesion.recolocar_pausa()`, `RigAlumno.pose_recentrada`); el botón de menú del mando y Atrás la
cierran sin apuntar.

**Sonido de los botones:** todos los botones se crean con `ComponentesUI.boton()` u
`opcion()` (o, si se crean a mano, pasan por `ComponentesUI.avisar_al_pulsar()`), y al
pulsarse emiten `EventBus.boton_pulsado(texto, ventana_profesor)`. audio/ hace el clic con
esa señal; los de la ventana del profesor no suenan. `META_SIN_CLIC` silencia un botón.

**El clic del menú no dispara la pistola:** los dos punteros emiten
`apuntando_a_panel_cambiado(apuntando)` y core/principal bloquea el gatillo de la pistola
mientras el ratón (o el rayo del mando de la pistola) está sobre un panel. Además, el ratón se
queda los clics que empiezan sobre un panel; un clic que empieza fuera (pintando) y se suelta
encima sigue siendo de la pistola, para que el gatillo no se quede apretado.

## Menú de pausa, menú de mano y paneles que se cogen

Explicación para Fede: [`docs/controles.md`](../docs/controles.md). Capturas: `pausa-*.png`,
`mano-*.png` en `docs/capturas/` (`tools/capturas.sh menus`).

- **Menú de pausa** (`pausa/menu_pausa.gd`, `MenuPausa`): en su propio panel, anclado a la pared, que
  `InterfazSesion.abrir_pausa(motivo)` acopla a su sitio (o pone delante del alumno si no ve la pared). Mientras está abierto pide la
  pausa `InterfazSesion.PAUSA_MENU` a GestorSesion (reloj parado, pistola bloqueada; la pistola
  tampoco publica telemetría, así que el tiempo en pausa no cuenta, tampoco en examen).
  Continuar, Reiniciar pieza (`GestorSesion.reiniciar_pieza()`), Cambiar de pieza
  (`cambiar_de_pieza()` y el menú vuelve al paso de la pieza), Ajustes
  (`comun/panel_ajustes_jugador.gd`, la misma instancia `AjustesJugador.compartidos()` que la
  portada), Terminar práctica y Volver a la portada (`EventBus.menu_principal_pedido`). Las que
  anulan o terminan piden confirmación. Si la escena se va con la pausa abierta, la pausa se
  quita (`_exit_tree`): el siguiente intento no puede empezar en pausa.
- **Menú de mano** (`mano/menu_mano.gd`, `MenuMano`): panel pequeño pegado a un nodo
  (`establecer_ancla_menu_mano`: el mando libre con gafas, la cámara sin ellas). Pomos de la
  pistola (presión con `mano/manometro.gd`, caudal, abanico) a través de la interfaz pública de
  gun/ (`establecer_pistola`), lectura en vivo (`mano/lectura_en_vivo.gd`: pide un mapa pequeño
  con `EventBus.lectura_mapa_pedida` cada 2 s, solo abierto y pintando, y lo resume con los
  umbrales de evaluation/), color (`GestorSesion.establecer_color`, solo entre piezas), ayudas
  (`ayudas_pedidas`, las decide core/principal) y pausa. En examen, solo los pomos. Joystick:
  `mover_seleccion()` / `ajustar_seleccion()`.
- **Coger paneles** (`puntero/agarre_panel.gd`, usado por `AnclajePanel`): `InterfazSesion.coger_panel(mando,
  alternativo)` coge el panel bajo el rayo de ese mando (o del alternativo) (o bajo el ratón con `null`) y lo
  lleva pegado hasta `soltar_panel()`; lo que pasa al soltarlo (acoplar o dejarlo) lo decide el componente.
- **Joystick en listas** (los dos mandos): `InterfazSesion.desplazar(paso_x, paso_y, mando,
  mando_alternativo)`: con el menú de mano abierto, lo maneja; si no, arriba/abajo desplaza la
  lista bajo el rayo de ese mando (o del otro; si ninguno apunta, la del menú que manda) e
  izquierda/derecha ajusta el control deslizante que haya debajo.
- **Resolución**: `PanelMenu3D.resolucion_logica_px` maqueta la interfaz a un tamaño y la dibuja
  con `resolucion_px` (menos píxeles en las Pico, `escala_paneles_flotantes` del preset). Un
  panel oculto no se redibuja (su SubViewport pasa a `UPDATE_DISABLED`).
- **Repetir sesiones** (`menu/pantalla_repeticiones.gd`): lista de intentos del historial con
  grabación; al elegir uno se abre en `Repeticion` y se enseñan sus controles.

Tests: `tests/ui/test_menus_flotantes.gd`, `tests/test_panel_menu_3d.gd`, `tests/ui/test_puntero_paneles.gd`,
`tests/ui/test_pausa_gafas_puntero.gd`.

## Panel del profesor (`PanelProfesor`)

Ventana nativa aparte en el PC (no se crea en Android). Muestra la vista en directo de la cabina,
las métricas en directo (distancia, velocidad, ángulo, gatillo, ml emitidos / depositados,
eficiencia, gatillo sobre la pieza), una gráfica de la distancia de los últimos 10 s con las bandas
óptima y aceptable, y el historial de intentos con filtro y detalle. Botones: cancelar el intento
y abrir la carpeta de datos. **F2** la enseña u oculta. **Proyectar (F4)** abre la **vista de
espectador** (`espectador/vista_espectador.gd`, `VistaEspectador`): otra ventana nativa con lo
que ve el alumno (suavizado) o la cabina desde fuera (**Cámara** o la tecla C), a la frecuencia
y resolución del preset (`frecuencia_vista_espectador_hz`; 0 en las Pico: no existe). Cerrada no
dibuja nada.

Las letras de todos los tamaños del tema se dibujan por adelantado en el menú, un tamaño por
frame (`comun/precalentador_texto.gd`): al cambiar de pantalla no hay que dibujarlas de golpe.

**Modo feria** (`feria/`, `docs/docente/modo-feria.md`): se activa desde la opción **Modo feria** del menú
principal (también en el APK), desde la combinación de botones de la portada o desde el botón **Modo feria**
del panel del profesor (activar o salir, `EventBus.feria_pedida`) y la vista de espectador enseña, con el modo activo, la nota y el mapa
de calor en grande al terminar cada visitante (`mostrar_resultado_feria`). `MenuSesion.suspender(true)` deja el
menú de la práctica sin dibujar mientras el panel lleva las pantallas de feria (`InterfazFeria`).

## Dirección visual

Panel de mando de cabina profesional: fondo grafito, texto casi blanco (contraste > 12:1),
un único acento amarillo de seguridad para la acción principal, colores de semáforo solo para
estados y franja de seguridad amarilla y negra como seña. Tipografía **Barlow / Barlow Condensed**
(OFL, ver `docs/dependencias.md`), cifras tabulares, cuerpo de 30 px (pequeño 26) en un panel de
1,0 m (≈ 2,3 cm de altura de letra) y botones de 64–96 px de alto para apuntar con el rayo.
Todo en `estilo/tema_industrial.gd`. **Legibilidad:** mínimos medidos con la distancia real de cada
panel a los ojos (texto ≥ 1°, títulos ≥ 1,5°, botones ≥ 2,5°, 5 % de aire hasta el borde) en
`data/legibilidad/por_defecto.tres` (`estilo/configuracion_legibilidad.gd`); los comprueba
`tools/comprobar_menus.sh` en todos los menús. Detalle y cifras: `docs/menus.md`.

## Interfaz pública

- Escena `interfaz_sesion.tscn` (`InterfazSesion`): se pone en la escena principal con el mismo
  origen que el caballete. Sin marcadores de posición: los paneles van a su pared (`establecer_cabina()` y `data/anclaje_paneles/`).
- `InterfazSesion.crear_puntero_mando(mando: XRController3D) -> PunteroMando`.
- `MenuSesion.abrir_tutorial(nombre) -> bool`, `MenuSesion.tutorial_disponible()`.
- `InterfazSesion.usar_raton(activo) -> PunteroRaton` (lo crea sola sin gafas; core/principal la
  llama si se desconectan las gafas). Variables públicas `panel`, `menu`, `panel_profesor`,
  `puntero_raton`.
- `PunteroRaton` / `PunteroMando`: señal `apuntando_a_panel_cambiado(apuntando: bool)`,
  `apunta_a_panel()`.
- `PantallaResultados.mostrar(resultado: ResultadoEvaluacion)`: usa `resultado.recomendaciones`
  (si no trae, las saca de sus métricas con `Recomendaciones`) y `resultado.motivo_tope_nota`.
- Emite en `EventBus`: `pieza_seleccionada(ficha_pieza)`.
- Escucha en `EventBus`: `telemetria_pistola_actualizada`, `gatillo_cambiado`, `pintura_aplicada`,
  `sesion_iniciada`; y las señales de `GestorSesion`.

## Probarlo sin gafas

En el simulador completo (`core/principal.tscn`, botón ▶ del editor): ver `docs/como-ejecutar.md`.
Ya no hay escena de prueba con pistola y nota simuladas: se ha retirado al montar la escena
principal con gun/, paint/ y evaluation/ de verdad.

## Ficheros

| Carpeta | Qué hay |
|---|---|
| `estilo/` | Tema (colores, letras, botones), mínimos de legibilidad (`ConfiguracionLegibilidad`) y fuentes Barlow. |
| `comun/` | Componentes reutilizables, formato de números en español, `MonitorEnVivo`, `Recomendaciones`. El indicador de ángulo de `MonitorEnVivo` juzga igual que la evaluación, también en los cantos (ver abajo). |
| `panel_3d/` | `PanelMenu3D`. |
| `anclaje/` | Anclaje de los paneles a la pared de la cabina (`AnclajePanel`, `RegistroPaneles`…). |
| `puntero/` | `PunteroMenu`, `PunteroMando` (VR), `PunteroRaton` (escritorio). |
| `menu/` | `MenuSesion` y las pantallas del flujo, teclado en pantalla. |
| `asistente/` | `AsistentePasos` (asistente por pasos genérico), `PasoAsistente`, `RegistroPasosAsistente`, los pasos de la práctica (`pasos/`, con `paso_preparacion.gd`) y `ResumenPracticaRapida` (lo de debajo del resumen de la práctica rápida). |
| `resultados/` | `PantallaResultados`. |
| `profesor/` | `PanelProfesor` y la gráfica de distancia. El detalle de cada intento dice dónde está su informe. |

## Sistemas de pintado y editor de fichas (Fase 3)

| Pantalla | Qué es |
|---|---|
| `asistente/pasos/paso_pintura.gd`, `paso_producto.gd` | Pasos «Pintura» (sistema y color de cada capa) y «Producto» (una zona por capa) del asistente de la práctica: sustituyen a `PantallaTrabajo` (22 nov 2026). |
| `comun/panel_dejar_secar.gd` | `PanelDejarSecar`: «Dejar secar» con la lista de tiempos (sin teclear), la ayuda del nivel (ventana recomendada u hoja técnica) y confirmar. |
| `menu/pantalla_entre_capas.gd` | `PantallaEntreCapas`: entre capa y capa, las capas del sistema, «Preparar el equipo» (abre «Antes de pintar» para esa capa), «Dejar secar» y elegir la capa. |
| `menu/pantalla_pintando.gd` | «Dejar secar» (abre `PanelDejarSecar` en lugar de las ayudas) y, con un sistema, capa, mano y «Terminar capa». |
| `mano/menu_mano.gd` | Filas `FILA_SECADO` (elegir el tiempo con izquierda/derecha) y `FILA_SECAR` (confirmar), también en examen; capa y mano, y la ayuda del nivel. |
| `resultados/pantalla_resultados_sistema.gd` | `PantallaResultadosSistema`: nota, capas, conjunto, errores con su causa y el mapa de calor de cada capa. |
| `editor/pantalla_editor_fichas.gd` | `PantallaEditorFichas` (MarcoMenu): ver y cambiar productos (con su ventana de repintado), pistolas, sistemas y «Dejar secar» (lista de tiempos y ayuda de cada nivel) sin tocar data/. Se abre con «Fichas» (cabecera del menú, nunca en examen) o «Editor de fichas» (ventana del profesor). |

## Indicador de ángulo en directo y cantos

`MonitorEnVivo.estado_angulo()` usa la misma regla que la evaluación (`evaluation/CantosMapa`, sin valores propios):
si el punto de impacto está a menos de `distancia_canto_m` (CA-05) del borde de la pieza, se admiten
`angulo_extra_canto_grados` (CA-04) más; fuera del borde, la tolerancia normal. En el canto el número que se ve es
el ángulo real (45°) y el «máximo» rotulado es el ampliado (`angulo_maximo_vigente_grados()`).

Para saber dónde está el borde, el monitor pide una vez a `paint/` el mapa de la pieza (`EventBus.lectura_mapa_pedida`
a la resolución de la evaluación, `resolucion_mapa_evaluacion`) con la primera muestra sobre la pieza y calcula la
distancia al borde en otro hilo; hasta que llega usa la tolerancia normal. No necesita pintura, solo las medidas del
mapa. El indicador marca el canto aunque el gatillo esté suelto (para apuntar antes de pintar); la evaluación solo
juzga las muestras con gatillo, así que el veredicto es el mismo cuando cuenta. Test:
`tests/evaluacion/test_indicador_angulo_cantos.gd`.
