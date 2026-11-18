# docs/ — documentación para Fede

**Responsabilidad:** explicaciones en lenguaje llano de cómo usar, probar y mantener
el simulador. No contiene código.

**Para empezar:** [`primer-arranque.md`](primer-arranque.md), la lista de pasos para
instalar, probar en el Mac y llevar el simulador a las Pico. Lo que queda pendiente está en
[`revision.md`](revision.md).

| Documento | Para qué |
|---|---|
| `primer-arranque.md` | **Primer día:** instalar lo necesario en el Mac, abrir el proyecto, probarlo sin gafas e instalarlo en las Pico, con qué hacer si falla cada paso. |
| `revision.md` | Revisión final: qué se ha comprobado, lo que no se ha podido arreglar y el trabajo pendiente de cada parte. |
| [`docente/`](docente/README.md) | **Material para clase:** manual del profesor, guía rápida del alumno, fichas de práctica y tabla de valores a validar. |
| `docente/modo-feria.md` | Modo feria (ferias y exposiciones): activarlo, salir, qué hacer si falla y consejos para el stand. |
| `controles.md` | Qué hace cada botón de los mandos y cada tecla, el menú de pausa, el menú de mano, mover paneles y cómo se cambia todo en `data/controles/`. |
| `menus.md` | Auditoría de todos los menús y la navegación común: Atrás, Aceptar, desplazar con los dos joysticks, mover el panel; `tools/comprobar_menus.sh`. |
| `colocacion-cabina.md` | Dónde está cada cosa dentro de la cabina: los menús (0,8 m más atrás), el **cartel de titulaciones** de la pared izquierda y el **puesto de preparación** pegado a él; medidas, distancia a la pieza, alcance y zona de juego. |
| `propuesta-menus.md` | Propuesta (sin código) para reorganizar los pasos 3 y 4: elegir el **trabajo** (imprimar, aparejar, monocapa, bicapa…) y preparar el equipo como **rutina previa** del libro. **Aprobada (alternativa C)**, con la tabla pieza → trabajos y la fase 3d (rutina hecha con las manos). |
| `como-ejecutar.md` | Abrir y ejecutar el proyecto en el Mac, y pasar los tests. |
| `instalacion-mac.md` | Preparar el Mac, generar el APK e instalarlo en las Pico (y qué hacer si no las detecta). |
| `instalacion-pc.md` | Ejecutar la versión Windows en el PC del centro con las Pico por cable. |
| `dependencias.md` | Qué programas y plugins usa el proyecto, por qué y cómo se instalan. |
| `evaluacion.md` | Qué mide el simulador, cómo calcula la nota y dónde están los informes de cada alumno. |
| `informes-gafas.md` | Copiar al Mac los informes guardados dentro de las Pico (`tools/sacar_informes_gafas.sh`). |
| `repeticion.md` | Ver otra vez una práctica: controles, ir a cada defecto y dónde se guardan las grabaciones. |
| `tutorial.md` | El tutorial para principiantes: los cuatro pasos, cuándo se supera cada uno, las guías visuales y dónde se cambian los umbrales. |
| `rendimiento.md` | Presupuesto de FPS, qué se ha medido, qué va en segundo plano, robustez (pausa, recuperación) y lo que falta. |
| `pruebas-pendientes-gafas.md` | Lo que solo se puede comprobar con las gafas puestas, empezando por el orden recomendado para la primera sesión. |
| `capturas/` | Cómo se ve el simulador en modo escritorio: cabina, pieza a medio pintar, resultados con el mapa de espesor sobre la pieza, ventana del profesor y cada pantalla del menú (se rehacen con `tools/capturas.sh`); portada, menú de pausa, menú de mano y "Repetir sesiones" (`tools/capturas.sh menus`); un panel por menú en `capturas/menus/` (`tools/capturas.sh navegacion`). |

Los valores técnicos pendientes de validar están en `data/README.md`.
