# ui/ — menús VR y de escritorio

**Responsabilidad:** todo lo que el alumno y el profesor ven y tocan fuera de la pistola:
el flujo de la práctica en un panel 3D (VR y escritorio), las ayudas en directo del modo
aprendizaje, la pantalla de resultados y la ventana del profesor en el PC.

## Flujo (lo dirige `GestorSesion`, de core/)

1. **Alumno**: nombre con el teclado en pantalla (o el físico en escritorio) o uno reciente.
2. **Pieza**: lista de `data/piezas/`; al elegir, se monta en el caballete. Altura con − / +.
3. **Producto y modo**: productos permitidos por la pieza; *aprendizaje* (con ayudas) o *examen*.
4. **Cuenta atrás** → **Pintando** (el panel se aparta y se encoge; en aprendizaje muestra
   distancia, velocidad y ángulo con semáforo) → **Terminar**.
5. **Resultados**: nota, apartados, 8 métricas con semáforo, 3 consejos y el mapa de espesor
   sobre la propia pieza (alterna solo con el acabado; los botones lo fijan).
   Botones: Repetir, Cambiar pieza, Otro alumno.

Capturas de cada pantalla (renderizadas en escritorio): `docs/capturas/`.

## Cómo se maneja el panel 3D

`PanelMenu3D` dibuja una interfaz 2D (Control) en un SubViewport pegado a un rectángulo.
Un puntero calcula dónde corta su rayo al panel y le envía eventos de ratón:

- **VR**: `PunteroMando` colgado de un `XRController3D` (rayo amarillo; pulsar = gatillo,
  acciones `trigger_click` / `select_button`). Se añade con `InterfazSesion.crear_puntero_mando(mando)`.
- **Escritorio**: `PunteroRaton` usa la cámara activa y el ratón (clic, rueda y teclado en los campos de texto).

Los dos usan la misma lógica (`PunteroMenu`), así que lo que funciona con el ratón funciona con el mando.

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
- `PantallaResultados.mostrar(resultado: ResultadoEvaluacion)`.
- Emite en `EventBus`: `pieza_seleccionada(ficha_pieza)`.
- Escucha en `EventBus`: `telemetria_pistola_actualizada`, `gatillo_cambiado`, `pintura_aplicada`,
  `sesion_iniciada`; y las señales de `GestorSesion`.

## Escena de prueba (`demo/prueba_flujo.tscn`)

Para probar todo en el Mac sin gafas: caballete, menús, ventana del profesor y dos simuladores
que **solo existen en esta escena** mientras no estén gun/, paint/ y evaluation/:
`telemetria_simulada.gd` (una pistola que barre la pieza) y `evaluador_simulado.gd`
(un resultado inventado con mapa de calor de ejemplo). Ver `docs/como-ejecutar.md`.

## Ficheros

| Carpeta | Qué hay |
|---|---|
| `estilo/` | Tema (colores, letras, botones) y fuentes Barlow. |
| `comun/` | Componentes reutilizables, formato de números en español, `MonitorEnVivo`, `Recomendaciones`. |
| `panel_3d/` | `PanelMenu3D`. |
| `puntero/` | `PunteroMenu`, `PunteroMando` (VR), `PunteroRaton` (escritorio). |
| `menu/` | `MenuSesion` y las pantallas del flujo, teclado en pantalla. |
| `resultados/` | `PantallaResultados`. |
| `profesor/` | `PanelProfesor` y la gráfica de distancia. |
| `demo/` | Escena de prueba y simuladores. |
