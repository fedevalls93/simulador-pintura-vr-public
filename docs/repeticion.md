# Repetición de prácticas

Después de cada práctica se puede **volver a verla**: la pistola (en azul, semitransparente)
repite exactamente los movimientos del alumno y la pintura va apareciendo sobre la pieza tal como
la echó. Se puede parar, ir más despacio o más deprisa, saltar adelante y atrás y, sobre todo,
**pulsar un defecto de los resultados y ver el momento en que se produjo**.

![La repetición parada en el momento de un descuelgue](capturas/repeticion-2-cabina.png)

## En las gafas (el alumno)

1. Al terminar la práctica, en la pantalla de resultados, debajo de los consejos, está la lista de
   **DEFECTOS** con su número (el mismo que en el informe y en la imagen del mapa de calor) y el
   minuto y segundo en que se produjo cada uno.
2. **Pulsar un defecto:** la repetición empieza 3 segundos antes, el alumno ve cómo llegó a él
   (distancia, velocidad, si se paró…) y se **para sola** justo en el momento del defecto. Un
   **anillo amarillo** lo señala sobre la pieza.
3. El botón **Repetición** del pie de la pantalla la abre desde el principio.
4. Mientras se ve, el panel enseña los controles:
   - **Reproducir / Pausa**, **Inicio**, **« 5 s** y **5 s »**.
   - Velocidad: **0,25×**, **0,5×**, **1×** (tiempo real), **2×**, **4×**.
   - La **barra de tiempo**: las zonas oscuras son los ratos con el gatillo apretado y los
     triángulos numerados son los defectos (rojo = sobra pintura, azul = falta). Pulsar o
     arrastrar sobre ella salta a ese momento.
   - Debajo, en cada instante: distancia, velocidad, ángulo y gatillo, con los colores del
     semáforo (verde = bien, amarillo = aceptable, rojo = fuera de rango).
   - La lista de defectos, para ir de uno a otro.
5. **Volver a resultados** cierra la repetición: la pieza vuelve a verse con su pintura y el mapa de
   espesor, sin cambios.

Si el alumno pulsa **Repetir**, **Cambiar pieza** o **Siguiente alumno**, la repetición se cierra sola.

![Controles en el panel de las gafas](capturas/repeticion-3-controles.png)

## En el PC (el profesor)

En la ventana del profesor (F2 la enseña u oculta):

- Elegir un intento en el **historial** y pulsar **Ver repetición**. Se reproduce en la cabina:
  se ve en la vista de la ventana y también en las gafas, si el alumno las lleva puestas.
- Mientras dura, los controles (los mismos que en las gafas) sustituyen a las métricas en
  directo. **Cerrar repetición** vuelve a la vista normal.
- Solo se puede abrir con el alumno en el menú o en resultados, no mientras pinta.
- Si el alumno está en la pantalla de resultados, en sus gafas también aparecen los controles: los
  dos los pueden manejar.

![Ventana del profesor con una repetición](capturas/repeticion-4-profesor.png)

## Dónde se guardan las grabaciones

Junto al informe de cada intento, en la carpeta del alumno (botón **Carpeta de datos** de la
ventana del profesor), con el mismo nombre y la extensión `.repeticion`:

```
informes/<alumno>/intento_003_panel_plano_20261105_102030.json        informe
informes/<alumno>/intento_003_panel_plano_20261105_102030.csv         informe para Excel
informes/<alumno>/intento_003_panel_plano_20261105_102030.png         mapa de calor
informes/<alumno>/intento_003_panel_plano_20261105_102030.repeticion  grabación
```

- Solo se guarda si la práctica se termina y se evalúa (los intentos cancelados no tienen).
- Ocupa poco (un fichero comprimido; ver el tamaño real en `replay/README.md`).
- Se puede copiar a otro ordenador junto con el informe y abrirlo allí desde el historial, siempre
  que el historial de ese ordenador apunte a ese informe.
- Los intentos hechos antes de esta versión no tienen grabación: "Ver repetición" sale apagado.

## Ajustes

En `data/repeticion/por_defecto.tres` (se abre con cualquier editor de texto; no son valores de
pintura, son de manejo):

| Ajuste | Valor | Qué hace |
|---|---|---|
| `velocidades` | 0,25 · 0,5 · 1 · 2 · 4 | Las velocidades que se ofrecen. |
| `velocidad_inicial` | 1 | Velocidad al abrir. |
| `salto_s` | 5 s | Lo que saltan « y ». |
| `antelacion_defecto_s` | 3 s | Al pulsar un defecto, cuántos segundos antes empieza. |
| `pausar_en_defecto` | sí | Pararse justo en el momento del defecto. |
| `resolucion_maxima_mapa` | 1024 | Detalle de la pintura de la repetición (más bajo = saltos más rápidos). |
| `presupuesto_reconstruccion_ms` | 4 ms | Cuánto de cada frame se dedica a repintar tras un salto atrás. |
| `color_pistola`, `mostrar_cono`, `color_marca_defecto`, `radio_marca_defecto_m` | | Aspecto. |

## Qué hay que saber

- La pintura de la repetición **se recalcula** con la grabación y las fichas de `data/`: si después
  de la práctica se cambia una ficha (caudal de la pistola, sólidos del producto…), la repetición
  usa los valores nuevos y puede no coincidir con lo que vio el alumno. La nota y el informe no
  cambian (ya están guardados).
- Saltar **hacia atrás** obliga a repintar desde el principio: en prácticas largas tarda un poco
  (el panel dice "Repintando la pieza… %"). Hacia delante es inmediato.
- Lo que falta comprobar con las gafas está en `pruebas-pendientes-gafas.md` (apartado
  "Repetición").
