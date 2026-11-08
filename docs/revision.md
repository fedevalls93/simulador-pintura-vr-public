# Revisión final antes de probar con las gafas

Esta es la revisión hecha al juntar todo el trabajo (5 de noviembre de 2026). Dice qué se ha
comprobado, qué se ha arreglado, lo que **no** se ha podido arreglar y por qué, y lo que
queda pendiente de cada parte. Para empezar a probar: [primer-arranque.md](primer-arranque.md).

## Qué se ha juntado

| PR | Qué trae | Estado |
|---|---|---|
| #8 | Material docente (`docs/docente/`) | Integrado, y corregidos los 5 fallos que encontró (ver abajo). |
| #9 | Sonido (`audio/`) | Integrado. Los clics de los menús pasan ahora por `EventBus.boton_pulsado`. |
| #10 | Realismo físico de la pintura (`paint/`) | Integrado (paint/ está terminado y probado). La parte de evaluación está pendiente (ver abajo). |
| #12 | Repetición de prácticas (`replay/`) | Integrado. `momento_defecto.gd` **sin enganchar** (ver abajo). |
| #13 | Tutorial por pasos (`tutorial/`) | Integrado. |
| #15 | Rendimiento y robustez | Integrado. |
| #16 | Piezas aeronáuticas | Integrado. |
| #11 | Cabina realista | **No integrado**: está a medias. |
| #14 | Portada y menú principal | **Integrado y terminado** en el PR de controles, menús y robustez (noviembre de 2026), que lo sustituye: la portada es la escena de arranque, con Tutorial y Repetir sesiones enlazados, tests y capturas. Ver `portada/README.md`. |

Al juntarlos hubo que resolver choques en la escena principal, el menú, la ventana del
profesor y la pantalla de resultados. Arreglos de convivencia:

- La pantalla de **práctica rápida** («Siguiente alumno», de #15) no tenía el botón
  **Tutorial** (de #13): se ha añadido. «Siguiente alumno» sale del modo tutorial.
- En **resultados**, el botón «Siguiente alumno» (#15) no cabía junto a «Repetición» (#12).
- Si hay un intento interrumpido que recuperar, eso va antes que las pantallas del tutorial.
- `audio/` no suena mientras se rehace un intento interrumpido (la telemetría es una
  repetición a toda velocidad).

## Qué se ha comprobado aquí (sin gafas)

- **Godot 4.7.2 y GUT 9.7.1**, en Linux sin pantalla: `tools/check.sh` → **TODO CORRECTO**,
  unos 510 tests, todos correctos salvo los 4 de la tarjeta gráfica, que en modo sin
  pantalla quedan pendientes.
- **Los tests de la tarjeta gráfica** (pintura en GPU igual que en CPU, con los shaders de
  #10), con Vulkan por software y ventana virtual: **58 de 58** correctos.
- **Recorrido completo en modo escritorio**, como un test automático con la escena principal
  y el ratón (`tests/test_todas_las_piezas.gd`): las **9 piezas** se eligen, se pintan, se
  evalúan, guardan su informe (JSON, CSV y PNG) en una carpeta de prueba y abren y cierran su
  repetición; después, «Siguiente alumno» y entrar en el tutorial desde ahí. Además siguen
  pasando los recorridos de cada módulo: menú → práctica → resultados, tutorial completo,
  repetición yendo al defecto, cambio de alumno, recuperación tras un cierre de golpe.
- **Exportación a Windows**: se ha generado de verdad el `.exe` y el `.pck` con las
  plantillas de 4.7.2 (lleva todo lo necesario y no lleva los tests).
- **Exportación a Android**: se ha generado de verdad el APK con `export/exportar_android.sh`
  (87 MB). Lleva lo que necesitan las Pico: solo arm64, renderizador Mobile, el cargador
  OpenXR de Pico y el plugin *OpenXR Vendors*, la marca de aplicación de VR de Pico
  (`pvr.app.type = vr`) y ningún permiso extra. El primer intento falló por la red (Maven
  respondió «demasiadas peticiones»); al repetirlo salió bien. No se ha podido instalar en
  ninguna gafa. Sale con el icono por defecto de Godot (no hay icono propio todavía).
- **Reflejos del barniz**: capturas con el renderizador del PC y con el de las Pico
  (aproximado, por software) en `docs/capturas/reflejos-barniz-*.png`.
- **El script de los informes de las gafas** (`tools/sacar_informes_gafas.sh`), con un `adb`
  simulado (no había gafas): copia bien y avisa bien cuando una gafa no tiene datos o no deja
  leerlos.

**No se ha podido comprobar** nada que necesite las gafas, ni cómo se ve en un Mac de
verdad. Todo eso está en [pruebas-pendientes-gafas.md](pruebas-pendientes-gafas.md).

## Qué se ha arreglado en la revisión

- **Informes con el modo:** el JSON, el CSV y el `historial.csv` de cada alumno dicen si el
  intento era de aprendizaje, examen o tutorial. Un histórico antiguo gana la columna sin
  perder filas.
- **Examen sin ayudas:** el alumno ya no puede encender el cono (joystick o tecla C) y, sin
  gafas, la pantalla no enseña distancia, ángulo ni velocidad. Además, el modo ya no se
  puede cambiar con la práctica en marcha.
- **Solape por manos:** el solape solo se mide entre pasadas de la misma mano. Una pasada
  empieza mano nueva tras 20 s sin pintar o si vuelve al principio de la pieza (valores en
  `data/evaluacion/por_defecto.tres`, pendientes de validar).
- **Informes de las gafas al Mac:** `tools/sacar_informes_gafas.sh` y
  [informes-gafas.md](informes-gafas.md).
- **Sonido de la interfaz:** nueva señal `EventBus.boton_pulsado`; ui/ (y con ella el
  tutorial y la repetición) la emite y audio/ la escucha. Los botones de la ventana del
  profesor siguen sin sonar.
- **Reflejos del barniz:** en una chapa vertical vista a la altura de los ojos se refleja lo
  que hay detrás y más abajo (la pared de la puerta), nunca el techo, y ahí no había ninguna
  luz. Se han puesto **luminarias verticales** junto a la puerta y en los laterales (solo
  superficies que brillan: no cuestan nada por frame), con más brillo; la sonda de reflejos
  ya no convierte ese brillo en luz ambiente; la sonda va a 512 en el PC y 256 en las Pico
  con 4 huecos en vez de 64 (menos memoria de vídeo); y en las Pico, que no tienen
  *clearcoat*, el barniz refleja algo más para compensar.
- **Tests que escribían donde no debían:** los de la escena principal y del tutorial
  pintaban a más resolución de la prevista y escribían informes en la carpeta real, porque
  Godot descargaba los ajustes cambiados. Ahora los retienen, y usan carpetas de prueba
  también para el historial y la recuperación. El test de la escena principal ha pasado de
  varios minutos a 23 s.
- **Instalación:** `docs/instalacion-mac.md` mandaba descargar "la última" versión de Godot
  (puede no ser la 4.7.2); ahora da el enlace exacto y una tabla de errores del Terminal. Los
  scripts de exportación ponen solos las rutas de Java y Android en Godot (antes había que
  hacerlo a mano y Godot no las cogía si ya se había abierto). GUT se baja con `git` si
  falla la descarga del zip.
- **Documentación:** [primer-arranque.md](primer-arranque.md) (nuevo), manual del profesor al
  día, `docs/README.md` enlaza `docs/docente/`.

## Lo que no se ha arreglado, y por qué

| Qué | Por qué | Qué haría falta |
|---|---|---|
| ~~Tirón de ~1 s al empezar a pintar y de ~150 ms al terminar~~ **Arreglado después** (horneado en otro hilo al elegir la pieza y mapa asíncrono). Queda crear los recursos de la tarjeta al empezar (72–141 ms con Vulkan por software). | Sin gafas no se puede medir en una tarjeta de verdad. | Medirlo en el PC y las Pico (F3 / `logcat`); ver [rendimiento.md](rendimiento.md). |
| **`replay/momento_defecto.gd` sin enganchar.** Al tocar un defecto, la repetición puede ir a la primera pasada que tocó la mancha y no a la parada que la produjo. | No tiene tests, hace su cálculo en el hilo principal justo al salir los resultados (tirón en una práctica larga) y la lista de defectos tendría que enseñar ese mismo momento. No es sencillo. | Ver *Limitaciones* en `replay/README.md`. |
| **La nota no penaliza el pulverizado seco ni la segunda mano prematura** (de #10). | La pintura ya los simula, pero falta la parte de evaluation/: no estaba escrita. | Ver *Pendiente de #10*. |
| **El reparto en manos es sencillo:** si un alumno da la segunda mano de abajo arriba sin parar, la primera pasada de esa mano puede contar como un solape muy alto. En el tutorial, si el alumno tarda más de 20 s entre dos pasadas, ese par no cuenta para el paso del solape. | Para hacerlo bien hay que usar las manos que ya calcula paint/ por texel (#10), que aún no llegan a evaluation/. | Con la parte pendiente de #10. |
| **Capturas de `docs/capturas/`** de menús y resultados son de antes de juntar todo (p. ej. sale «Otro alumno» en vez de «Siguiente alumno»). | Rehacerlas aquí es lento (render por software) y la apariencia hay que juzgarla en el Mac. | `tools/capturas.sh` en el Mac. |
| **La ventana del profesor** sigue enseñando las medidas en directo en examen. | No es una ayuda para el alumno con gafas (está en el monitor del PC). Sin gafas sí la podría ver: F2 la oculta. | Decidir con Fede si se oculta en examen. |
| **El APK no se ha instalado en ninguna gafa** ni se ha medido el rendimiento en el XR2. | No hay gafas aquí. | Parte 2 de [primer-arranque.md](primer-arranque.md). |

## Revisión del código: riesgos que hay que mirar con las gafas

- **Mareo y escala:** el mundo está a escala 1:1 y nada mueve al alumno salvo al arrancar
  (el rig se coloca una vez en su sitio de la cabina). La repetición, el tutorial y los
  menús no mueven la cámara. Lo único que se mueve solo es el panel del menú, que se aparta
  al pintar. Los tirones de arriba son el principal riesgo de malestar.
- **Rendimiento en las Pico (XR2):** el presupuesto es de 13,9 ms por frame (72 Hz). Lo que
  más gasta: pintura en GPU (mapa de 512), oclusión a 128 × 128, acabado a 15 Hz, guías del
  tutorial, panel de menú (36 Hz). La niebla de overspray va apagada en las Pico. El
  monitor (`logcat`) avisa de cada tirón con la fase en que ocurre.
- **Fuselaje en las Pico:** es la malla más grande; comprobar FPS con esa pieza.
- **Interfaces entre módulos:** todos hablan por `EventBus` o por la interfaz pública de
  otro módulo (y por grupos de nodos para encontrar el puesto, la repetición o el
  tutorial). No se ha encontrado ningún módulo que toque nodos internos de otro.

## Trabajo pendiente de los Pull Request en borrador

### #10 · Realismo físico de la pintura (lo que falta)

- [ ] **evaluation/**: detectar *pulverizado seco* y *segunda mano prematura*, con su causa
  ("de lejos: a 32 cm", "segunda mano a los 8 s"), y los descuelgues a partir de la capa de
  película fluida. Está diseñado: `CriteriosAplicacion` en `data/evaluacion/aplicacion/`,
  leer `CapasPintura.META` del mapa y penalizaciones en `data/evaluacion/por_defecto.tres`.
- [ ] Usar las manos de paint/ (por texel) para el solape por manos de evaluation/.
- [ ] Tests de bordes y de niebla; test de guardar y cargar el estado en su versión 2.
- [ ] Teclas de presión de aire en la demo (`paint/demo`).
- [ ] Documentación: `paint/README.md`, `docs/evaluacion.md`.
- [ ] Con gafas o en el Mac: que la niebla no sale girada y cómo se ve el pulverizado seco.

### #12 · Repetición (lo que falta)

- [ ] Enganchar `momento_defecto.gd` (ver arriba) con tests.
- [ ] Medir el tamaño real de un `.repeticion` de una práctica larga (la cifra de
  `replay/README.md` no está medida).
- [ ] Con gafas: manejar la barra de tiempo con el rayo, que la pistola azul no confunda y
  que un salto atrás en una práctica larga no dé tirones en las Pico.

### #13 · Tutorial (lo que falta)

- [ ] Revisar a ojo las pantallas y las guías (capturas en el Mac) y añadirlas a `docs/capturas/`.
- [ ] Líneas guía verticales para las pestañas del panel perfilado (ahora solo horizontales).
- [ ] Validar los umbrales de `data/tutorial/por_defecto.tres` con el pulso real.

### #15 · Rendimiento y robustez (lo que falta)

- [x] Horneado de la pieza y lectura del mapa fuera del hilo principal (ver rendimiento.md).
- [ ] Montar la pieza al elegirla tarda ~75 ms (pieces/).
- [ ] Prueba de resistencia de 30 prácticas seguidas (memoria y tirones).

### #11 · Cabina realista (no integrado)

- [ ] Terminar la cabina y su herramienta de capturas. Al integrarla, conservar las
  **luminarias verticales** y la configuración de la sonda de reflejos de esta revisión, u
  otras equivalentes: sin ellas el barniz vuelve a no reflejar nada.

### #14 · Portada y menú principal (no integrado)

- [ ] Terminarla. Al integrarla, comprobar que desde la portada se llega a práctica,
  tutorial y repetición, y que el test de la escena principal sigue usando carpetas de prueba.

### #16 · Piezas aeronáuticas

- [ ] Validar con Fede alturas de trabajo, medidas y pesos de las zonas (`PENDIENTE VALIDAR`).
