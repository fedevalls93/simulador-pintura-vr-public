# ui/ — menús VR y de escritorio

**Responsabilidad:** todo lo que el alumno y el profesor ven y tocan fuera de la pistola:
el flujo de la práctica en un panel 3D (VR y escritorio), las ayudas en directo del modo
aprendizaje, la pantalla de resultados y la ventana del profesor en el PC.

## Flujo (lo dirige `GestorSesion`, de core/)

1. **Alumno**: nombre con el teclado en pantalla (o el físico en escritorio) o uno reciente.
   Desde aquí, el botón **Tutorial** (junto a Siguiente) abre el tutorial para principiantes
   (tutorial/): mientras se está en él, `MenuSesion` enseña sus pantallas
   (`PantallasTutorial.para_estado()`) en lugar de las del menú, pintando y resultados.
2. **Pieza**: lista de `data/piezas/`; al elegir, se monta en el caballete. Altura con − / +.
3. **Producto y modo**: productos permitidos por la pieza; *aprendizaje* (con ayudas) o *examen*.
4. **Cuenta atrás** → **Pintando** (el panel se aparta y se encoge; en aprendizaje muestra
   distancia, velocidad y ángulo con semáforo) → **Terminar**.
5. **Resultados**: nota (con el motivo si se ha limitado por una zona crítica sin cubrir),
   apartados, 8 métricas con semáforo, los 3 consejos de evaluation/ y el mapa de espesor
   sobre la propia pieza (alterna solo con el acabado; los botones lo fijan). La leyenda usa
   los colores del mapa de calor de evaluation/ (azul = falta, gris claro = bien, rojo = sobra).
   Botones: Repetir, Cambiar pieza, Otro alumno.

Capturas de cada pantalla (renderizadas con la escena principal y una práctica pintada con el
ratón, `tools/capturas.sh`): `docs/capturas/menu-1-alumno.png` … `menu-5-resultados.png`.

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

Los dos usan la misma lógica (`PunteroMenu`), así que lo que funciona con el ratón funciona con el mando.

**Sonido de los botones:** todos los botones se crean con `ComponentesUI.boton()` u
`opcion()` (o, si se crean a mano, pasan por `ComponentesUI.avisar_al_pulsar()`), y al
pulsarse emiten `EventBus.boton_pulsado(texto, ventana_profesor)`. audio/ hace el clic con
esa señal; los de la ventana del profesor no suenan. `META_SIN_CLIC` silencia un botón.

**El clic del menú no dispara la pistola:** los dos punteros emiten
`apuntando_a_panel_cambiado(apuntando)` y core/principal bloquea el gatillo de la pistola
mientras el ratón (o el rayo del mando de la pistola) está sobre un panel. Además, el ratón se
queda los clics que empiezan sobre un panel; un clic que empieza fuera (pintando) y se suelta
encima sigue siendo de la pistola, para que el gatillo no se quede apretado.

## Panel del profesor (`PanelProfesor`)

Ventana nativa aparte en el PC (no se crea en Android). Muestra la vista en directo de la cabina,
las métricas en directo (distancia, velocidad, ángulo, gatillo, ml emitidos / depositados,
eficiencia, gatillo sobre la pieza), una gráfica de la distancia de los últimos 10 s con las bandas
óptima y aceptable, y el historial de intentos con filtro y detalle. Botones: cancelar el intento
y abrir la carpeta de datos. **F2** la enseña u oculta.

## Dirección visual

Panel de mando de cabina profesional: fondo grafito, texto casi blanco (contraste > 12:1),
un único acento amarillo de seguridad para la acción principal, colores de semáforo solo para
estados y franja de seguridad amarilla y negra como seña. Tipografía **Barlow / Barlow Condensed**
(OFL, ver `docs/dependencias.md`), cifras tabulares, cuerpo de 28 px en un panel de 0,8 m
(≈ 1,7 cm de altura de letra) y botones de 76–96 px de alto para apuntar con el rayo.
Todo en `estilo/tema_industrial.gd`.

## Interfaz pública

- Escena `interfaz_sesion.tscn` (`InterfazSesion`): se pone en la escena principal con el mismo
  origen que el caballete. Marcadores `PosicionMenu` y `PosicionPintando` para colocar el panel.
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
| `estilo/` | Tema (colores, letras, botones) y fuentes Barlow. |
| `comun/` | Componentes reutilizables, formato de números en español, `MonitorEnVivo`, `Recomendaciones`. |
| `panel_3d/` | `PanelMenu3D`. |
| `puntero/` | `PunteroMenu`, `PunteroMando` (VR), `PunteroRaton` (escritorio). |
| `menu/` | `MenuSesion` y las pantallas del flujo, teclado en pantalla. |
| `resultados/` | `PantallaResultados`. |
| `profesor/` | `PanelProfesor` y la gráfica de distancia. El detalle de cada intento dice dónde está su informe. |
