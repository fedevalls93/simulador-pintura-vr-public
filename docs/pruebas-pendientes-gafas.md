# Pruebas pendientes con gafas

Cosas que no se pueden comprobar en el Mac ni con tests automáticos. Cuando Fede las
pruebe, que apunte el resultado (y los errores de consola si los hay).

Ya está todo montado en la escena principal (`core/principal.tscn`): cabina, caballete con
la pieza, menús, rig de VR con la pistola, pintura y evaluación. En modo escritorio se ha
recorrido una práctica completa (ver `docs/como-ejecutar.md`). Con gafas, de momento solo
el APK en una Pico 4 Enterprise (5 nov 2026: arranca, 72 FPS en el menú; ver *Cabina,
calidad y exportación*).

## Pintar cantos a 45° (23 nov 2026) — 15 minutos

Lo nuevo (`paint/README.md`, *Cantos*): el canto de la chapa (su grosor) ahora está en el mapa de espesor, se pinta y
se evalúa; tiene un redondeo de 0,5 mm; y la arista no se vacía según la resolución del mapa. En headless, una pasada
a 45° del canto deja en el canto y en la cara de al lado un 54–71 % de lo que deja la misma pasada de frente (la física
da ~70 %, cos 45°). **Nada se ha visto con las gafas.** Pieza recomendada: *Panel plano* (y después *Puerta de
inspección*, por sus esquinas redondeadas), imprimación epoxi, nivel Medio.

1. [ ] **Canto a 45°**: pasada a lo largo de un canto lateral con la pistola en la bisectriz (a ~45° de la cara y del
   canto), a 10–15 cm. ¿Se ve pintura en el canto (el grosor de la chapa) y en la cara junto a él, sin el aluminio
   asomando? Mirar el canto de cerca y de lado.
2. [ ] **Canto de frente**: otra pieza, pintada solo con pasadas perpendiculares a la cara. ¿El canto se queda casi
   sin pintar (solo el redondeo)? Es lo esperado: en la realidad también. En los resultados debe salir «falta de
   cubrición» en los bordes.
3. [ ] **Que el canto no se cargue de más**: una pasada a 45° y otra de frente que pase por el mismo borde. ¿Hay
   descuelgue o brillo de sobrecarga en el canto o en la arista? (En headless nada pasa de lo que deja una pasada de
   frente.) Probar también con el acabado poliuretano, que descuelga antes.
4. [ ] **Esquinas**: el canto en las esquinas del panel plano (en ángulo recto) y en las redondeadas de la puerta de
   inspección. ¿Se ve una costura o un escalón de color en la esquina o entre la cara y el canto?
5. [ ] **Nota y ángulo**: en la pantalla de resultados, tras pintar los cuatro cantos a 45°, el «ángulo» no debe
   bajar (apuntando a menos de 1 cm del borde se permiten 45° más). Si se pinta el canto a más de ~60°, sí debe salir
   inclinada. El indicador de ángulo **en directo** (mientras se pinta) sigue marcando en rojo los 45° del canto: no
   se ha tocado; decir si molesta.
6. [ ] **Mapa de calor** al terminar: ¿se ve la franja del canto alrededor de la pieza, y no se confunde con un
   borde sin pintar de la cara?
7. [ ] **PC y Pico**: el mismo canto pintado en el PC (mapa 1024–2048) y en el APK (512) debe quedar parecido.
   Repetir también `tests/paint/test_motor_gpu.gd` con GPU (aquí no hay): el shader de bordes ha cambiado.

8. [ ] **Indicador de ángulo en directo en los cantos** (practica en aprendizaje, con las ayudas visuales): apunta al
   canto a unos 45° (menos de 1 cm del borde) y el indicador de **Ángulo** debe salir en verde con «máximo» ampliado
   (por defecto 10° + 45°); a 60° debe salir en rojo. En una cara plana, a 45° debe seguir en rojo (que no quede verde
   de más). Al terminar, el informe debe dar lo mismo que viste en el indicador. El primer segundo de la práctica el
   indicador usa todavía la tolerancia normal mientras llega el mapa de la pieza: comprobar que no se nota.

Valores que decidir (`docs/docente/valores-pendientes-validar.md`, CA-01 a CA-05): radio del canto (0,5 mm), radio
mínimo de arista (1 mm), lo que se exige a 45° (50 %), y la tolerancia de ángulo en cantos (45° más, a menos de 1 cm
del borde).

## Asistente de la práctica: una decisión por pantalla (22 nov 2026) — probar primero, 20 minutos

Lo nuevo (`docs/menus.md`, «Asistente de la práctica»): al elegir **Práctica** en la portada, siete pantallas en orden
(**Nombre → Dificultad → Pieza → Pintura → Producto → Equipo → Resumen**) y, con **Empezar**, «Antes de pintar» como
siempre. Todo probado en headless y con el ratón (`tools/comprobar_menus.sh`: todas caben sin desplazar y cumplen los
mínimos de letra); **nada se ha visto con las gafas**. El alerón se ha corrido 3 cm (ver el punto 8).

1. **Legibilidad, una por una, con el panel acoplado a la pared** (a ~2 m): [ ] Nombre (lista de nombres y teclado),
   [ ] Dificultad, [ ] Pieza (¿se reconocen las piezas por el nombre y el icono, la silueta a escala?), [ ] Pintura,
   [ ] Producto con 1, 2, 3 y 4 capas (bicapa y tricapa con el alerón; monocapa y cuatricapa con el panel plano),
   [ ] Equipo, [ ] Resumen, [ ] la pregunta «¿Salir al menú principal?». ¿Se lee el «PASO 3 DE 7» de arriba a la derecha
   y se ven las rayas del progreso? ¿Las notas de los colores apagados (letra pequeña) se leen?
2. **Manejo con los mandos** en cada pantalla: [ ] el rayo acierta los botones (los de color miden 150 × 82 px de la
   maqueta, los de nombre una columna de tres); [ ] **A** = Siguiente y **B** = Atrás; [ ] en el paso 1 no hay Atrás y B no
   hace nada; [ ] **Siguiente** apagado se nota (y el texto ámbar del pie dice qué falta).
3. **Salir con doble confirmación**: [ ] «Menú principal» (arriba a la izquierda) pregunta y avisa de que se pierde lo
   elegido; «Seguir aquí» y B vuelven al paso con todo igual; «Sí, salir» vuelve a la portada. ¿Se entiende? ¿Hace falta
   que esté más lejos de los botones del paso para no pulsarlo sin querer?
4. **Pulsación larga para borrar un nombre** (1 s, `segundos_pulsacion_larga` de `data/asistente/practica.tres`): [ ] con
   el gatillo mantenido sobre un nombre sale la pregunta; ¿1 s es cómodo o se dispara sin querer (o cuesta)? [ ] Los tres
   botones («Solo de la lista», «Todos sus datos» en rojo, «Cancelar») se leen y se entiende qué borra cada uno. Probar
   «Solo de la lista» con un alumno de prueba y comprobar en la ventana del profesor que su historial sigue; «Todos sus
   datos» con otro y comprobar que desaparecen sus informes.
5. **Contraste de colores** (regla de Fede): [ ] en las gafas, ¿se entiende por qué un color sale apagado (atenuado y la
   nota «Sin contraste con la pieza: …» o «… con la capa de debajo»)? [ ] ¿Los colores elegibles se ven de verdad bien sobre
   la pieza (aluminio con varias capas; la imprimación epoxi con el esmalte de una capa)? Si alguno no contrasta lo
   bastante, o se apagan demasiados, subir o bajar `delta_e_minimo` (40) o `luminancia_minima` (3) en
   `data/contraste_colores/por_defecto.tres`. [ ] El barniz dice «transparente, no lleva color».
6. **Recordar al alumno**: [ ] con un nombre que ya practicó, cada pantalla sale con lo suyo marcado y basta con pulsar
   Siguiente; con un nombre nuevo, nada marcado salvo la dificultad y el equipo de serie.
7. **Empezar**: [ ] la pieza, los colores de cada capa, la pistola y la boquilla son los elegidos al pintar (en el menú de
   mano y en «Antes de pintar»); **Atrás** en «Antes de pintar» vuelve al resumen.
8. **Alerón corrido 3 cm** (`desplazamiento_lateral_m` de `data/piezas/aleron.tres`): [ ] no se nota descentrado y el pie
   del colgador no estorba al ponerse delante de la mesa de preparación.
9. **Rendimiento (Pico)**: [ ] 72 FPS al cambiar de pantalla del asistente y en el paso Pintura con el sistema de 4 capas
   (es el que más botones tiene).

## Mesa de preparación, 2.ª tanda (18 nov 2026) — probar con el APK, 30 minutos

Lo nuevo (`rutina/README.md`): **el nivel del líquido se lee con cualquier color**, el vaso lleva la **escalera de relaciones con la regla de diluyente**, **coger la pistola se ve y se
entiende**, el **depósito de la pistola se llena a mano** con el vaso y el cuadro de la mesa **guía por pasos**. Todo probado en headless y con el ratón; **nada
se ha visto con las gafas ni dibujado** (no hay GPU en los tests). Antes de mirar lo nuevo, **si coger la pistola con el mando no funcionaba** (se volvía a colgar
al instante), era un fallo de `core/principal.gd` ya corregido: comprobar que ahora se coge y se cuelga.

1. **El nivel se lee con pintura blanca** (producto blanco, p. ej. el esmalte):
   - [ ] **A 50 cm** se ve hasta dónde llega el líquido en el **vaso de mezcla**, la **copa**, el **vaso de recogida** y el **depósito de la pistola** (gris azulado
     oscuro + anillo amarillo). Si el tono no contrasta bien con la cabina, `color_liquido` en `data/rutina/`.
   - [ ] El **borde de la boca** (rojo anaranjado) de cada recipiente se ve y ayuda a apuntar; el de la copa y el de su canal también.
   - [ ] La copa **llena** se distingue (el anillo pasa a verde y se ve el exceso en el canal y el hilo hacia la bandeja) y se ve la zona del **orificio iluminada**
     al taparlo. ¿Es suficiente o falta una marca más clara de «tapado» (vibración)?
2. **Vaso medidor con escalera** (foto de un vaso Mafer; letras de 5 mm los porcentajes y 7 mm los números):
   - [ ] **Se entiende contando**: la base hasta el número de la **izquierda** y el endurecedor hasta el mismo número de la **derecha** (3:1 = 210 → 280 ml), y el diluyente
     por la **regla** de al lado (10 y 20 con número; 33 en el 2:1 y 50 en el 4:1). ¿Un alumno nuevo lo capta sin explicación? ¿Falta el «%» o algún rótulo («RELACIÓN»)?
   - [ ] Se leen los **números** y las marcas **a 50 cm**. ¿Se distinguen las marcas de 5 % (a ≥ 3,5 mm en el 2:1; en el 1:1, ~2 mm y solo lleva un número)? Si no,
     `alto_letra_porcentajes_m`, `escalera_parte_ml` más grande o un vaso aún más estrecho (`data/rutina/`).
   - [ ] El vaso **alto** (24 cm) se agarra y se vierte bien; la escalera de delante y la escala de ml a un lado (se gira el vaso con la muñeca) no tapan el nivel del líquido.
   - [ ] En **Fácil** se ilumina el escalón de la ficha y su marca de diluyente (verde al llegar a la marca); en **Medio y Difícil**, nada.
3. **Coger la pistola**, con la **mano derecha** y con la **izquierda** como mano de la pistola:
   - [ ] La **bola** de cada mando se ve (azul claro), **no molesta** y se pone verde con algo al alcance; el mando da **un pulso corto** al llegar.
   - [ ] La **zona de agarre** (esfera de 15 cm) se ve tenue alrededor del gancho y se aclara al meter la mano de la pistola. ¿Es demasiado grande o se solapa con la
     mesa? `radio_agarre_pistola_m`.
   - [ ] El **cartel** sobre el gancho se lee («Mano de la pistola: DERECHA…») y **cambia de lado** al cambiar la mano en Ajustes. Con la otra mano, el **aviso**
     («¡Con esa mano no!») sale y el mando vibra.
   - [ ] **Coger y colgar la pistola es natural** con cada mano (se coge a 15 cm del gancho, se cuelga soltando el agarre); el gancho (95 cm de altura, a 50 cm del centro de la mesa del puesto de la pared)
     queda **al alcance sin dar un paso**. Si no, `posicion_gancho_m`.
4. **Llenar el depósito de la pistola con el vaso** (la pistola colgada, taza hacia arriba; 600 ml):
   - [ ] **Verter el vaso en la boca** de la taza es cómodo con la mano de la pistola (boca a ~1,24 m de altura; la otra mano no llega a ella: coge la pistola y la lleva al centro); el chorro se ve y se nota la
     vibración; el **nivel** del depósito se lee y la marca de **lleno** (borde verde) también.
   - [ ] Con la **pistola en la mano** también se puede (la boca sigue a la pistola). ¿Estorba el cable o el mando?
   - [ ] Lo que se derrama se avisa («Depósito lleno…») y el informe dice «te sobraron X ml en el vaso». Al **empezar sin llenar**, la pistola echa solo aire.
   - [ ] **«Rellenar»** pintando usa el mismo gesto (la pistola parada en el gancho) y solo cabe lo que falta.
5. **Guía del cuadro**: [ ] en Fácil se lee **el título y qué hacer** desde donde se mezcla y **cambia sola** al hacer cada paso; en Medio solo el título; en Difícil nada.
6. **Rendimiento (Pico)**: [ ] **72 FPS** en «Antes de pintar» con todo a la vista (bolas, zona de agarre, niveles, 10 textos 3D): quieto, vertiendo el vaso en la
   copa y en el depósito, y cogiendo la pistola. La transparencia por tramado de la zona de agarre (esfera de 15 cm) puede costar GPU: si baja, quitarla
   (`color_halo_pistola` con alfa 0 la oculta).

## Colocación de la cabina: menús más atrás, cartel y puesto de preparación (18 nov 2026) — probar primero, 15 minutos

Lo nuevo: los **menús** (pared derecha) están **0,8 m más atrás**, hay un **cartel de titulaciones** en la pared izquierda y **todo el puesto de preparación**
(mesa, gancho de la pistola, cubo de purga, probeta) está **pegado a esa pared, debajo del cartel**. Solo está probado en headless. Medidas y
distancias: [`docs/colocacion-cabina.md`](colocacion-cabina.md). Todo se cambia en `data/`.

1. **Menús más atrás** (`retroceso_paneles_m` 0,8 en `data/anclaje_paneles/por_defecto.tres`):
   - [ ] ¿Se alcanza a ver el menú sin torcer el cuello (quedan a ~73° de la mirada de frente, antes ~55°)? Si cuesta, bajar el retroceso (0,4–0,6).
   - [ ] ¿Algún menú queda tapado por la puerta, el caballete o la pieza (el alerón)?
   - [ ] La **pausa**: ahora sale pegada a la pared con la pared hasta a 80° de la mirada (`angulo_pared_visible_max_grados`). ¿Mejor delante de la cara (bajar a 70°)?
2. **Cartel de titulaciones** (`data/cabina/cartel.tres`, textos provisionales):
   - [ ] ¿Se **lee** a la distancia (2 m desde donde empieza el alumno, y a 3 m)? Letras (mayúsculas) de 13 y 7,5 cm; si se lee justo, subir `alto_letra_titulaciones_m` (y ensanchar `tamano_m`).
   - [ ] ¿El **contraste** (letras azul marino de los menús, sin tablero, sobre la pared blanca) es bueno con la luz de la cabina? ¿Deslumbra o se ve apagado?
   - [ ] ¿No tapa la puerta de personal ni el panel de mandos? ¿Se ve **también en la portada y en feria**?
   - [ ] ¿Los 72 FPS se mantienen con el cartel a la vista (10.565 triángulos planos, una malla)?
   - [ ] ¿Se lee la línea más larga (2,8 m de ancho, 3 m de cartel) a 3 m? Si no, bajar el texto o partir líneas con `\n`.
3. **Puesto de preparación pegado al cartel** (`data/rutina/por_defecto.tres`):
   - [ ] **Alcance:** de pie delante de la mesa (a 25 cm del borde), ¿se llega **sin dar un paso** a las tres latas, el vaso, la copa, el pulsador, el cubo, la probeta
     y al **gancho** (con la pistola en la derecha y en la izquierda)? Si no, `distancia_de_pie_m`, `posicion_gancho_m` o los `sitio_*`.
   - [ ] **Distancia a la pieza:** del puesto al caballete hay ~1,4 m (2 pasos). ¿Es cómodo ir y volver con la pistola en la mano? ¿Estorba el cable?
   - [ ] **El alumno no choca con la pared** (queda a 0,8 m de ella) **ni con el cable** de las gafas al ir al puesto: ¿tira del cable al llegar a la pared?
   - [ ] **Zona de juego:** el punto de pie está a 1,2 m de donde empieza el alumno. ¿Cabe en el área de juego de la Pico del aula (`radio_zona_juego_m` 1,5)?
   - [ ] El alumno queda **de cara al cartel** al mezclar; la mesa ya no estorba a la pieza.
   - [ ] **Rellenar** pintando: abre la mesa y el panel de la práctica avisa «Ve al puesto de preparación de la pared izquierda»; ¿se entiende y se encuentra el puesto?
   - [ ] Con la pistola en la izquierda (zurdos): el orden de los objetos y el gancho se espejan, y cada mano alcanza lo suyo.
   - [ ] Al empezar la cuenta atrás, la mesa se oculta y la pistola vuelve a la mano.

## Menús anclados a la pared (18 nov 2026) — probar primero, 20 minutos

Lo nuevo: **todos los paneles** (portada, menú, panel de la práctica, feria y pausa) nacen acoplados a la pared
derecha de la cabina, grandes (~2,0 × 1,5 m a 2,09 m de los ojos, desde el retroceso de 0,8 m), y se sueltan con el grip del mando libre.
Solo está probado en headless; con las gafas hay que mirar:

1. **Legibilidad a la distancia de la pared.** Los márgenes son justos (texto 1,03° frente al mínimo de 1°;
   botones de «Antes de pintar» 2,54° frente a 2,5°).
   - [ ] ¿Se lee bien el texto pequeño de cada pantalla (alumno, pieza, trabajo, equipo, resultados, tutorial)
     de pie en el sitio de la cabina? Apuntar cuál se lee mal.
   - [ ] ¿Se acierta con el rayo a los botones pequeños (los de «Antes de pintar», 64 px de la maqueta)?
   - [ ] ¿Se ve **entero** cada panel sin girar más que unos 73° la cabeza (con el retroceso de 0,8 m)? Si cuesta, probar
     `retroceso_paneles_m` menor o la pared `fondo`/`izquierda` en `data/anclaje_paneles/por_defecto.tres`.
   - [ ] ¿Algún panel queda **tapado** por la pieza o el caballete (el alerón) o por la mesa de preparación?
2. **Rayo en paneles lejanos.**
   - [ ] ¿El rayo (amarillo) llega y acierta a 2,1 m de distancia, con la mano de la pistola y con la libre?
   - [ ] ¿El gatillo de la pistola se bloquea mientras el rayo apunta a un panel (y no pinta sin querer)?
3. **Soltar y acoplar: comodidad del imán.**
   - [ ] Coger con el grip y mover la mano: ¿se suelta bien (6 cm, `umbral_desacople_m`) y viene a 1 m de la mano
     (`distancia_al_coger_m`)? ¿Un toque sin mover no lo suelta?
   - [ ] ¿Se llega con el brazo a la zona donde se acopla (0,9 m, `radio_acople_m`)? ¿El imán (1,4 m,
     `fuerza_iman` 0,6) es suave o molesta? ¿Se ve el aviso amarillo «SE ACOPLARÁ AQUÍ»?
   - [ ] ¿«Volver a la pared» (bajo el panel suelto) se ve y se pulsa bien?
   - [ ] Un panel soltado se queda donde está al empezar a pintar (`regla_cambio_de_pantalla` =
     `mantener_suelto`): ¿es lo cómodo, o mejor `acoplar`? Con un alumno nuevo vuelven a la pared.
4. **Pausa tras quitarse las gafas.**
   - [ ] Quitarse las gafas mirando a la pieza y volver a ponérselas: la pausa sale **acoplada a la pared**.
   - [ ] Volver a ponérselas mirando a otro lado (a más de 80° de la pared): sale **delante** y se acopla con
     «Volver a la pared» o al soltarla.
   - [ ] Tras recentrar el espacio (botón de menú de Pico mantenido) con la pausa abierta, se vuelve a colocar.
   - [ ] El botón de menú del mando y Atrás cierran la pausa sin apuntar.
5. **Panel de la práctica y portada.**
   - [ ] Pintando, ¿se lee de un vistazo el panel desde la pared (semáforos y mapa de calor)? ¿Prefieres otro
     sitio o la pared `izquierda`?
   - [ ] Portada: el menú aparece en la pared; ¿se encuentra al mirar a un lado? (Sin gafas, la cámara lo mira sola.)
6. **Rendimiento (Pico).**
   - [ ] 72 FPS en los menús con los paneles grandes en la pared y en «Pintando». No hay SubViewport nuevo salvo
     el panelito «Volver a la pared» (440 × 72 px, solo visible con el panel suelto).

## Modo feria (14 nov 2026) — probar con el APK en una Pico, 20 minutos

Lo nuevo: **modo feria** (`feria/`, guía en `docs/docente/modo-feria.md`). En el Mac está probado en headless
(flujo completo, reinicio al quitarse las gafas simulado, contador y mejor nota, salida por combinación,
persistencia, legibilidad medida de cada pantalla). **Nada de lo de abajo se ha visto con las gafas** ni se ha
visto dibujado (no hay GPU en los tests): hace falta comprobarlo.

0. **Modo feria en el menú normal** (nuevo, 22 nov 2026; probar con el APK **y** con el PC y las gafas):
   - [ ] En la portada aparece **Modo feria** entre *Repetir sesiones* y *Profesor*, con el mismo aspecto y
     tamaño que las demás, anclado a la pared. Las **8 opciones** caben sin desplazar y se leen a la distancia
     normal. En el APK, *Profesor* sale «Solo en el PC» y *Modo feria* **no**.
   - [ ] Al elegirlo (rayo y gatillo, o joystick + **A**) sale «¿Activar el modo feria?» con **Sí / No**. **B** =
     No. Sin contestar, a los 20 s (`segundos_confirmar_entrada`) se cierra sola. ¿Se acierta **sin querer** al
     pasar el rayo? ¿Son suficientes 20 s?
   - [ ] **Sí** entra en feria (espera) y, con el modo activo, **cerrar la app a la fuerza y abrirla** arranca
     directo en feria. La combinación de la portada (dos grips + menú izquierdo, 5 s) sigue entrando y la
     misma sale.
   - [ ] **Fede:** el texto de la pregunta y el de la descripción (`menu_*` en `data/feria/por_defecto.tres`).
   - [ ] **Ver lo que hace el visitante en el APK** (la vista de espectador no existe en las Pico; ver
     `docs/docente/modo-feria.md`): probar **scrcpy por cable USB** (Windows y Mac) y el **Cast to Browser** de
     Pico con las Pico 4 de Fede. Anotar: ¿se ve un ojo o los dos?, resolución, **retraso**, y si funciona con
     el modo feria y con la pistola en marcha. Ninguna de las dos está probada todavía.
1. **Entrar y salir con los mandos** (APK):
   - [ ] En la **portada**, mantener **los dos grips + botón de menú izquierdo** 5 s entra en modo feria
     (aviso «Entrando en el modo feria…»). ¿La combinación es cómoda y **no se hace sin querer**? Si no,
     cambiar `combinacion_salida_vr` / `segundos_salida`. Confirmar que **`menu_button` llega a la app** (en la
     Pico 4 el botón de menú del mando izquierdo es de la app; el derecho es el botón Pico).
   - [ ] En feria, la misma combinación sale (barra «Saliendo del modo feria…»). Ningún otro botón sale.
   - [ ] Con el modo activo, **cerrar la app a la fuerza y abrirla**: arranca directamente en la espera.
2. **Espera:** [ ] se lee «Ponte las gafas y aprieta el gatillo» desde donde se pone el visitante, con la pieza
   y la cabina detrás. [ ] **Apretar el gatillo de cualquier mando** pasa a la mano (con o sin apuntar al panel).
   [ ] El contador y la mejor nota de la esquina se leen **sin molestar**.
3. **Mano y tutorial:** [ ] los dos botones se aciertan con el rayo sin esfuerzo y la pistola va a la mano
   elegida (**zurdos**: el panel de la práctica va al otro lado). [ ] El tutorial de ~45 s se entiende **sin
   explicar** a quien nunca ha usado VR; ¿los umbrales de los pasos (`pasos_tutorial`) son razonables?
   [ ] «Saltar tutorial» funciona.
4. **Reto:** [ ] el reloj, los semáforos y el **mapa de calor** se ven bien con el panel a un lado; [ ] 90 s son
   suficientes para cubrir la pieza (`segundos_reto`); [ ] la cuenta atrás de 3 s antes del tutorial y del reto
   no desconcierta.
5. **Resultado:** [ ] la nota grande, el mapa y los 2-3 consejos se leen enteros; [ ] los consejos son **los que
   tocan** (probar pintando muy cerca, muy deprisa y dejando huecos) y están bien dichos (`consejos`);
   [ ] el **banner y el confeti** de la mejor nota del día se ven bien y no molestan.
6. **Relevo y robustez:** [ ] «Siguiente persona» deja todo como al principio **en menos de 5 s** (medir; la pieza
   nueva se limpia, no se vuelve a generar). [ ] **Quitarse las gafas** 5 s (en la espera, mano, tutorial, reto
   y resultado) vuelve a la espera; quitárselas 2 s **no**. [ ] Dejar las gafas dormir un minuto y volver: espera.
   [ ] Ninguna pantalla enseña la pausa ni el menú de mano; A, B, X, Y y los grips **no hacen nada** (salvo
   la combinación de salida).
7. **Rendimiento:** [ ] 72 FPS en tutorial, reto y resultado (con confeti). [ ] Batería: ¿cuánto dura una
   gafa en uso continuo de feria? Anotar el tiempo para planificar los relevos.

## Arreglos de la mezcla tras la prueba con las Pico (18 nov 2026) — probar con el APK, 30 minutos

Lo nuevo: **arreglo de los FPS al coger botes y verter** (lo que se hacía en cada fotograma se hace 10 veces por segundo y solo si cambia; detalle en
`docs/rendimiento.md`, «Mesa: coger y verter»); pulsador **«Empezar la mezcla de nuevo»** en la mesa; **etiquetas** en los botes; **formas reales**
(lata de 1 l y de 0,5 l con tapa y asa de alambre, botella de diluyente, copa Ford 4 de aluminio sobre trípode); **vaso de mezcla con escalas** (ml y
columnas 2:1–5:1, alturas calculadas con su forma); y el **paso 2 con la copa sobre el trípode**: se tapa el orificio con la mano, se vierte el vaso en
la copa hasta que rebosa, se suelta y se cronometra. Probado en headless y en escritorio; **nada de lo de abajo se ha visto con las gafas ni dibujado**.

1. **FPS al verter (lo primero)**: con `adb logcat | grep "\[rendimiento\]"` (o `tools/sacar_informes_gafas.sh`), en «Antes de pintar» con la mesa a la
   vista, apuntar FPS y GPU ms en estos momentos, 20 s cada uno:
   - [ ] quieto mirando la mesa;
   - [ ] **cogiendo y soltando** botes (varias veces seguidas);
   - [ ] **vertiendo** un bote en el vaso (chorro a la vista);
   - [ ] **vertiendo el vaso en la copa** con el orificio tapado y **con el hilo de la copa** cayendo;
   - [ ] pulsando **«Empezar la mezcla de nuevo»**.
   Objetivo: **72 FPS sin tirones** («Tirón de … ms durante: …» no debe salir al verter). Si sigue bajando, apuntar qué línea `[rendimiento]` sale y en
   qué momento: con eso se sabe si es la CPU (avisos, textos) o la GPU (triángulos, el vidrio del vaso). **No se da por resuelto sin esta medida.**
2. **Tapar el orificio de la copa** (`distancia_tapar_orificio_m` 4 cm; orificio a 13 cm de la tapa, vaso de recogida debajo):
   - [ ] Poner la mano libre **debajo del orificio** es cómodo y no choca con el vaso de recogida ni con las patas del trípode (delante está libre).
   - [ ] Se nota cuándo está tapado (hoy no hay aviso: ¿hace falta una vibración al tapar?). ¿4 cm es poco o mucho?
   - [ ] Verter el vaso en la copa con una mano mientras la otra tapa: ¿se puede sin frustrar? ¿Se ve cuándo **rebosa por el canal**?
   - [ ] ~~Al soltar, arrancar el cronómetro con el gatillo~~ (desde el 25 nov 2026 el cronómetro va solo: ver «Preparación opcional…», arriba).
3. **Se ve el hilo de 4 mm** (a ~50 cm, unos 9 píxeles) y **se distingue el corte** (pasa a gotas). Si no se ve, subir `diametro_orificio_copa_m` solo para el
   dibujo (avisar: hoy es el mismo dato).
4. **Escalas del vaso** (números de 7 mm; marcas de 7–14 mm de ancho):
   - [ ] Los números 100…500 y los rótulos **2:1, 3:1, 4:1, 5:1** se leen a 50 cm. ¿Se distingue qué marca es la de la base y cuál la del endurecedor?
   - [ ] En **Fácil** se ilumina la columna de la ficha (amarilla; verde al llegar a la marca); en Medio, Difícil y examen, **nada** (solo lo impreso).
   - [ ] El líquido del vaso **toca la pared** a cualquier nivel (el vaso es cónico: el líquido se ensancha con un shader).
5. **Etiquetas de los botes** (letra de 1,2 cm; «ENDURECEDOR» sale algo más pequeña, ~0,9 cm, para no dar la vuelta al bote):
   - [ ] **PINTURA** + nombre del producto, **ENDURECEDOR**, **DILUYENTE** y **DISOLVENTE DE LIMPIEZA** se leen **a 50 cm**. Las de los botes redondos van
     pegadas al bote (enrolladas); las de las botellas y el cartel del pulsador son planas.
6. **Formas**: [ ] la copa Ford 4 (borde ancho con canal, cuerpo cilíndrico y cono, tres patas, «Ford Cup» y número de serie grabados) y los botes (tapa y
   asa de alambre) se reconocen. ¿Falta algo que un alumno eche de menos?
7. **Pulsador «Empezar la mezcla de nuevo»** (esquina de delante, lado de la copa):
   - [ ] Se pulsa **bajando el mando sobre la seta**, con el **rayo y el gatillo** o con el **agarre** junto a ella; **no se pulsa sin querer** al coger el vaso
     o el vaso de recogida. Tras pulsarlo, todo vuelve a empezar y el cuadro dice «Mezcla tirada (X ml)».
   - [ ] En el informe: «Empezaste la mezcla de nuevo N veces: tiraste X ml al reiniciar» y en el ahorro «(tiraste X ml al reiniciar)».
8. **Devolver la copa a la mezcla**: [ ] volcar el vaso de recogida en el de mezcla es cómodo; si no se hace, el informe lo dice («se descontaron»).

## Mesa de preparación: mezclar y medir la viscosidad (fase 3d, PR 3d-1, 16 nov 2026) — probar con el APK, 30 minutos

Lo nuevo: en **«Antes de pintar»** aparece una **mesa** en el **puesto de la pared izquierda, bajo el cartel de titulaciones** (hasta el 18 nov estaba junto al caballete), con tres latas (base, endurecedor y
diluyente), un **vaso graduado**, una **copa de viscosidad Ford 4**, un **termómetro** y un **cronómetro**; la **pistola cuelga de su gancho**.
Se mezcla **cogiendo las latas con el botón de agarre e inclinándolas** sobre el vaso; se mide **metiendo la copa en el vaso, sacándola derecha y
arrancando el cronómetro con el gatillo de la otra mano** (se para al cortarse el chorro). Lo mezclado pasa **solo** al depósito al empezar; si
se mezcla poco, la pistola se queda sin pintura (**«Rellenar»** abre la mesa pintando, con el reloj en marcha). La temperatura del taller
(15–25 °C, al azar en cada intento) cambia la viscosidad. En el Mac está probado en headless y en modo escritorio (ratón y teclado); **nada de lo
de abajo se ha visto con las gafas ni dibujado** (no hay GPU en los tests). Explicación: `rutina/README.md` y `data/rutina/README.md`.

1. **La mesa y el sitio** (hace falta ~1,2 m de pared libre y 1 m hacia dentro, dentro del área de juego; ver el apartado «Colocación de la cabina»):
   - [ ] La mesa aparece **pegada a la pared izquierda, bajo el cartel**, a la altura de la cadera, **al alcance sin dar un paso** y sin salirse del área de juego. Si no
     cabe o queda lejos, ajustar `distancia_pared_mesa_m`, `desplazamiento_cartel_m`, `altura_mesa_m` y los `sitio_*` en `data/rutina/por_defecto.tres`.
   - [ ] Con la pistola en la **izquierda** (zurdos) se espeja el orden de los objetos y el gancho pasa al otro lado; la mesa no se mueve de la pared.
   - [ ] La pistola cuelga bien del gancho (¿al derecho? ¿se ve cómo cuelga?) y **no dispara** aunque se apriete el gatillo.
2. **Coger y soltar** (agarre, `umbral_coger` 0,7 · `umbral_soltar` 0,3 · `radio_agarre_m` 8 cm):
   - [ ] Coger una lata y la copa con el **agarre** se siente natural; no se coge sin querer al pasar la mano; no se cae al apretar un poco menos.
   - [ ] Soltar deja el objeto **volver solo** a su sitio (0,3 s) sin que parezca un fallo.
   - [ ] **El agarre de la mano libre**: si hay un objeto al alcance coge el objeto (no el panel); si no, el panel como siempre.
   - [ ] Con **mando sin señal** (tapar el mando), se suelta lo que se lleva.
3. **Verter** (`inclinacion_lata_llena_grados` 50° · `inclinacion_lata_vacia_grados` 110° · `rango_inclinacion_grados` 40° · `caudal_vertido_max_ml_s` 30):
   - [ ] **Dosificar** con la muñeca es controlable (frenar al acercarse a una marca) y no frustra. ¿Cae demasiado deprisa o hay que inclinar
     demasiado? Anotar qué cambiar.
   - [ ] El **chorro se ve** a la distancia de la mano y **la marca de la relación** (Fácil) y las **escalas del vaso** se leen a 50 cm
     (una marca de 50 ml mide 1 cm: unos 22 píxeles). ¿Se leen los números de la escala?
   - [ ] La **vibración** del mando al verter se nota y no molesta (`vibracion_vertido` 0,6).
   - [ ] **Tolerancia de puntería** (`tolerancia_vertido_m` 5 cm): ¿se derrama sin querer? ¿se entra en el vaso con facilidad?
4. **Medir con la copa** — **cambiado el 18 nov 2026**: ahora la copa está sobre su trípode y se tapa el orificio (ver «Arreglos de la mezcla» arriba);
   lo de sumergir la copa ya no existe (`error_maximo_medida_s` 0,5 sigue):
   - [ ] Sumergir la copa **llena** (hacen falta unos 160 ml en el vaso) y sacarla derecha es natural; el **corte del chorro se ve** (hilo de
     4 mm a 40 cm: ~10 píxeles) y las **gotas** se distinguen.
   - [ ] ~~El cronómetro con el gatillo~~ (desde el 25 nov 2026 va solo, grande sobre la copa: ver «Preparación opcional…», arriba).
     **¿Mejor en la muñeca?** (la propuesta lo ponía en la muñeca; aquí va en el cuadro de la mesa).
   - [ ] Sostener la copa quieta con una mano y pulsar con la otra **no cansa**. Una copa inclinada >10° da «medida no válida».
   - [ ] **En Fácil**: la zona verde del cronómetro y el «añade unos X ml de diluyente» tras medir ayudan de verdad.
5. **Temperatura y consecuencias**:
   - [ ] El **termómetro** se lee a distancia y cambia de un intento a otro (15–25 °C). Con frío (< 17 °C) y la mezcla justa de la ficha, ¿sale piel de
     naranja en la pieza y el informe lo dice? Con mucho diluyente, ¿descuelga antes?
   - [ ] **Sin mezclar nada** («Empezar» con el vaso vacío): la pistola **no echa pintura** (solo aire); aviso en el pie de «Antes de pintar» en
     aprendizaje. **«Rellenar»** mezcla y pasa al depósito con el reloj en marcha.
   - [ ] El **informe** («Antes de pintar» en resultados, JSON y CSV) cuenta bien la mezcla, la viscosidad, lo medido y las causas.
6. **Niveles**: Fácil con la marca del vaso, las cifras y la zona verde; Medio y Difícil, **sin ninguna ayuda** (solo las marcas del vaso); en
   examen, nada. En Fácil los defectos de la rutina salen en el informe pero **no restan nota**.
7. **Rendimiento (obligatorio antes del PR 3d-2)**: medir los FPS con la mesa a la vista (quieto, vertiendo, con la copa) y al «Rellenar»:
   **72 FPS sin tirones**; apuntar el GPU ms. Detalle y qué recortar si no llega: `docs/rendimiento.md`, «Mesa de preparación».
8. **Práctica rápida, modo feria y tutorial**: no piden la rutina (el equipo sale como dice la ficha) y **la feria arranca igual que antes**.
   En la práctica rápida, el botón **«Rutina»** abre «Antes de pintar» con la mesa.

## Preparación opcional, copa automática, trapo antiestático, cartón de pruebas y barra de nivel (PR A, 25 nov 2026) — 40 minutos

Solo probado en headless y en escritorio. Sustituye lo que se decía del cronómetro con el gatillo y de la probeta de papel en los apartados de
abajo (lo demás sigue valiendo).

1. **Paso «Preparación»** (asistente de la práctica, paso 7 de 8, y práctica rápida, paso 2 de 3):
   - [ ] Los dos botones grandes («Mezclar en la mesa», «Ya preparada») se leen y se aciertan con el rayo; sale elegido lo de la última vez.
   - [ ] Con **Ya preparada**: «Antes de pintar» sin mesa (mezcla y viscosidad con ✓), se pinta con la pistola llena y **no sale ningún defecto de
     preparación** (ni motas por purga o polvo, ni abanico torcido, ni descuelgue por viscosidad). La barra de nivel se vacía al pintar y
     **«Rellenar»** la vuelve a llenar al momento.
   - [ ] **Práctica rápida**: nombre → preparación → resumen se hace en pocos segundos; con «Ya preparada» se pinta ya; «Cambiar pieza» y
     «Tutorial» del resumen funcionan; la altura con − / + sigue a mano.
2. **Copa Ford automática** (con mandos):
   - [ ] Tapar con la mano libre, verter hasta que rebose y **soltar**: el cronómetro arranca solo y se para solo cuando se vacía la copa. ¿Se
     siente natural sin pulsar nada?
   - [ ] Soltar sin llenarla avisa «Llena la copa hasta que rebose» y volver a tapar mientras mide avisa «Medición anulada, vuelve a llenar»
     (los avisos salen en el cuadro, 3 s): ¿se ven desde donde se trabaja?
   - [ ] Apretar el gatillo de cualquier mano durante la medida **no cambia nada**.
   - [ ] El **cronómetro grande** sobre la copa (cifras de 5 cm, amarillo mientras corre) se lee sin acercarse; no tapa la copa ni el vaso al verter.
     Si estorba, `cronometro_sobre_copa_m` y `alto_letra_cronometro_m` en `data/rutina/`.
3. **Trapo antiestático**:
   - [ ] Se coge con el agarre (amarillo, junto al trapo con disolvente) y se lleva hasta la pieza (está a unos pasos de la mesa: ¿se suelta por el
     camino?). Pasarlo por la cara de la pieza la va limpiando; al llegar al 80 % el cuadro dice «Pieza limpia de polvo» y el mando vibra al limpiar.
   - [ ] ¿6 cm de radio y el 80 % son razonables? (`radio_trapo_antiestatico_m`, `cobertura_antiestatico`). ¿300 puntos bastan en las piezas grandes
     (sección de fuselaje)? En las piezas curvas se cuenta la cara que mira al alumno: ¿hace falta pasar también la que no se ve?
   - [ ] Sin pasarlo, salen **motas** repartidas por toda la pieza (carga 0,3): ¿se ven y no son exageradas? (`polvo_sin_antiestatico`).
4. **Cartón de pruebas** (sustituye a la probeta):
   - [ ] Una pasada o un disparo corto a 10–15 cm deja en el cartón la **mancha real del abanico** (tamaño y forma, como en la pieza); con la boquilla
     sucia (Medio y Difícil, 1 de cada 4) sale torcida.
   - [ ] El pulsador **«Cartón nuevo»** (en el borde de delante) lo deja en blanco; se llega con cualquier mano.
   - [ ] **Rendimiento**: con la mesa abierta y pintando el cartón, 72 FPS en las Pico (se pinta con la GPU como la pieza, a 256 × 256) y **sin tirón al
     abrir la mesa** (se hornea su geometría, ~50 ms medidos en el Mac). Si hay tirón, bajar `resolucion_mapa_espesor` de `data/rutina/carton_pruebas.tres`.
5. **Barra de nivel del depósito** (pegada a la taza):
   - [ ] Se lee con la pistola en la mano (posición en `barra_nivel_centro_m` de `data/ajustes_pistola/`: detrás de la taza, del lado de quien la sujeta)
     y no estorba al apuntar. Verde por encima del 50 %, amarilla hasta el 20 %, roja por debajo: ¿umbrales bien?
   - [ ] Ya no queda el **círculo** suelto junto a la pistola en la mesa.
   - [ ] Al **rellenar** el depósito con la pistola inclinada, el chorro cae **vertical** dentro de la boca (no «perpendicular» a la taza) y la barra
     sube mientras se vierte.

## Purgar y limpiar la pistola, probeta y motas (fase 3d, PR 3d-2, 17 nov 2026) — probar con el APK y en el PC, 40 minutos

Lo nuevo: en **«Antes de pintar»** la **pistola se coge del gancho** (agarre de la mano de la pistola, acercándola), se **apunta al cubo de purga** y se
dispara hasta que sale limpia; se **limpia** girando la muñeca con la boquilla dentro del cubo (720°) y frotando la boquilla con el **trapo con
disolvente**; y se hace una **pasada o un disparo sobre la probeta** (papel en un soporte) para ver el abanico. Si se purga poco, si la pistola viene
sin limpiar o si la boquilla está sucia, salen **motas** (de ~1 mm, en las primeras pasadas) o un **abanico torcido**. Está probado en headless y con
gestos sintéticos; **nada de lo de abajo se ha visto con las gafas ni dibujado** (no hay GPU). El shader de depósito (`deposito.glsl`) lleva un cambio
(motas y asimetría del abanico) que solo compila aquí: **hay que repetir `tests/paint/test_motor_gpu.gd` en el Mac / PC con GPU**. Explicación:
`rutina/README.md`, `data/rutina/README.md`.

1. **Coger y dejar la pistola** (agarre ≥ 0,7 a menos de 8 cm del gancho; solo la mano de la pistola):
   - [ ] Coger la pistola del gancho y volver a dejarla es **cómodo** (¿el gancho está a buena altura? ¿se ve la pistola colgada?).
   - [ ] Con la pistola en la mano **dispara** y **vibra**; al dejarla vuelve al gancho. «Rellenar» (pintando) **no** deja cogerla.
2. **Purgar** (`ml_purga` 1,9 ml → ~2,5 s a caudal máximo; cubo de 9 cm de radio a 25 cm):
   - [ ] **Apuntar al cubo** desde ~15 cm con el pulso es fácil. ¿Se ve la boca del cubo desde donde se dispara? ¿Se necesita un cubo más grande?
   - [ ] El **chorro** (cilindro gris que pasa al color del producto) y la **vibración** se notan; **la barra de «limpio»** de Fácil se lee a 50 cm.
   - [ ] Con ~2,5 s de purga (lo que pidió Fede: 2–3 s), ¿tiene sentido? Ajustar `ml_purga`.
   - [ ] Disparar a la pieza con la mesa abierta avisa «Aún no estás pintando» y no pinta.
3. **Limpiar la boquilla y la pistola** (720°; 50 cm de frotado):
   - [ ] **Girar la muñeca dos vueltas** con la pistola en la mano (soltando y volviendo a coger si hace falta) **no cansa** ni da giros falsos del seguimiento
     (¿el giro acumulado sube solo?). ¿Es mejor menos de 720°? (`giro_limpiar_boquilla_grados`).
   - [ ] **El trapo**: se coge y se frota la boquilla del gancho o de la mano sin que haga falta puntería fina (radio de 6 cm); la vibración se nota.
4. **Probeta** (papel de 30 × 20 cm, mancha de 64 × 32 celdas de ~5 mm):
   - [ ] **La mancha se lee** a 60 cm (celdas de 5 mm: ¿se aprecia la forma del abanico y que un lado carga más?). En Fácil, **la elipse ideal** verde ayuda.
   - [ ] Con la boquilla sucia (Medio y Difícil, 1 de cada 4) la **asimetría se nota** en la probeta (20–40 %) **pero no es tan exagerada** que salte a la
     vista en la pieza. Tras limpiar la boquilla, **papel nuevo** y mancha recta.
   - [ ] **No hay tirones** al disparar a la probeta (el cálculo va en otro hilo; medir `[rendimiento]` con `adb logcat`).
5. **Motas** (3 por dm² como máximo, ~1 mm, 80 µm):
   - [ ] **Cuánto se ve una mota de ~1 mm en la Pico** (a 12 cm, ~2 mm de ancho de pixel en pantalla). En el PC (mapa de 2048) son varios texels; en la Pico
     (mapa de 512) uno o dos: ¿se distinguen de la suciedad del texel? Si no se ven, subir `espesor_mota_um` o `densidad_maxima_motas_dm2`.
   - [ ] Sin purgar (o con la pistola sin limpiar) salen motas **en las primeras pasadas**; con la purga buena, **ninguna** o casi.
   - [ ] El **informe** («Antes de pintar») dice cuánto purgaste y la causa de las motas («pistola sin purgar (purgaste 0,9 s; hacen falta unos 3 s)…»).
6. **Escritorio**: tecla **G** coge o cuelga la pistola con la mesa a la vista; ratón + clic para disparar; la **rueda gira la boquilla** solo dentro del cubo;
   el trapo se coge con clic y se frota **arrastrando** el ratón sobre la boquilla (Mayús + rueda para subirlo hasta el gancho, a 1,15 m).
7. **Rendimiento**: con la mesa a la vista y disparando a la probeta, **72 FPS**. La mesa suma ahora **+16 mallas** y ~1.450 triángulos (tope 18 y 3.000) y
   **6 materiales** (papel con textura de 8 KB y chorro de la purga): si no llega, recortar el soporte de la probeta y la barra de «limpio» antes del 3d-3.

## «Antes de pintar», equipo entre capas y ayuda de oreo (16 nov 2026) — probar con las gafas, 20 minutos

Lo nuevo: el paso 4 («Equipo») ahora es **«Antes de pintar»**, la rutina previa del libro en **6 pasos numerados**
(1 Lee la ficha → 2 Boquilla → 3 Viscosidad → 4 Presión de aire → 5 Abanico → 6 Mano y color), con ✓ en verde lo
que cumple la ficha y ⚠ lo que no, y abajo «Limpiar la pistola» y «Drenar el filtro de aire» para marcar a mano
(no cuentan para la nota). Entre capas de un sistema hay un botón **«Preparar el equipo»**. Y en aprendizaje, pintando,
un aviso de **oreo**. Todo comprobado en modo escritorio y en headless; con las gafas queda lo que depende de verlo y
de apuntar con el rayo. Explicación: `ui/README.md` y `docs/menus.md`, «Antes de pintar».

1. **Se ve y se lee** (panel principal a 0,96 m):
   - [ ] Los **6 pasos de la izquierda** (botones de 64 px de alto) y el paso elegido a la derecha: ¿se ve todo a
     la vez, sin el aviso «▼ MÁS ABAJO», en cada uno de los 6 pasos? Con la rutina limpia sobra poco: apuntar qué
     paso se corta, si alguno.
   - [ ] Los símbolos **✓ ⚠ ·** de los pasos y de los botones de «hecho»: ¿se ven en las Pico (si la letra Barlow no los
     trae, salen de la de reserva del sistema; ya se usaban en «Entre capas»)? ¿Se distingue el verde (cumple) del ámbar (no cumple) sin
     fijarse solo en el color?
   - [ ] Las filas de la ficha (paso 1: espesor, oreo, repintado, boquillas, presión, viscosidad): ¿se leen?
2. **Apuntar con el rayo:**
   - [ ] **Lista de pasos y «Siguiente paso ›»**: los botones miden 64 px (menos aire arriba y abajo que los demás
     botones del tema, para que quepan los 6 a la vez). ¿Se acierta a la primera, sin pulsar el de al lado?
   - [ ] **Boquillas, − / + de la presión y del abanico** dentro de cada paso (el manómetro ahora está a la izquierda
     del valor): ¿se manejan igual que antes?
   - [ ] **«Limpiar la pistola» / «Drenar el filtro de aire»**: se marcan (✓) y se desmarcan; Empezar sigue activo con
     ambos sin marcar. En **aprendizaje**, el pie dice «Falta marcar: …» y avisa en ámbar de «Boquilla no adecuada» o
     «presión fuera de rango (se puede pintar igual)».
3. **Quién la pide y quién no:**
   - [ ] **Práctica rápida**: nombre → Empezar, sin pasar por la rutina; el botón **Equipo** la abre y **Atrás** vuelve al
     nombre; con ella abierta no insiste en «Falta marcar».
   - [ ] **Examen**: se ve la ficha de cada paso, pero **sin marcas ni avisos** (todos los pasos con «·»).
   - [ ] **Modo feria** y **tutorial**: no pasan por «Antes de pintar».
4. **Entre capas** (sistema aeronáutico completo en el panel plano: 4 capas):
   - [ ] En «Entre capa y capa», **«Preparar el equipo»** (bajo la lista de capas) abre «Antes de pintar» con el
     producto de la capa elegida (título «Antes de pintar · … (capa 3 de 4)»). Cambiar a la boquilla que pide el
     producto de esa capa (el aparejo pide 1,4 mm) y **Listo**: se vuelve a las capas con la misma
     capa elegida; **Atrás** también vuelve, sin abandonar el sistema.
   - [ ] Pintar esa capa y mirar en el informe que la **boquilla usada** es la nueva.
   - [ ] En **examen** el botón está apagado hasta elegir capa (en examen no viene elegida ninguna).
5. **Ayuda de oreo** (solo aprendizaje): pintar una pasada y parar. A los 20 s sin pintura aparece, en el pie del panel
   (entre «Cancelar intento» y «Dejar secar»), **«Mano húmeda: espera 10 min antes de repasar»** (el oreo de la ficha).
   - [ ] ¿Se lee y cabe en dos líneas sin tapar los botones? (He bajado el ancho mínimo de «Terminar» de 380 a 330 px
     para dejarle sitio: ¿sigue bien el botón?)
   - [ ] **Dejar secar 10 min** → el aviso desaparece. Repasar sin esperar y provocar un descuelgue: el informe dice
     «repasaste sin esperar el oreo (10 min en este producto)».
   - [ ] **Fede:** ¿20 s sin pintar (`separacion_manos_s` de `data/ajustes_pintura/`) es el momento adecuado para dar la
     mano por terminada y empezar a avisar?
6. **Vocabulario** (como el libro): la boquilla que no es de la ficha dice «**Descuelga antes**»; en resultados, «Falta de
   cubrición» y «descuelgues con caída». El tutorial **no** se ha tocado y sigue diciendo «sin cubrir».
7. **Rendimiento** (`adb logcat`, línea `[rendimiento]`): 72 FPS con el paso 4 y con «Preparar el equipo». No hay
   coste de render nuevo (pantallas 2D en el mismo panel, sin SubViewport ni textura nuevos).

## Paso «¿Qué trabajo vas a hacer?» (16 nov 2026) — probar con las gafas, 10 minutos

Lo nuevo: el paso 3 del menú ya no es «Producto y modo»; el alumno elige un **trabajo de taller** (**Fondos**
a la izquierda: Anclaje, Imprimación epoxi, Aparejo; **Acabados** a la derecha: Acabado monocapa (esmalte),
Bicapa, Tricapa, Sistema aeronáutico completo) y el **modo** y la **dificultad** van en una franja abajo. Solo
salen los trabajos que admite la pieza. Todo se ha comprobado en modo escritorio y en headless; con las gafas
queda lo que depende de verlo y apuntar con el rayo. Explicación: `docs/menus.md`, «El paso «¿Qué trabajo vas a
hacer?»».

1. **Se ve y se lee con las gafas** (panel principal a 0,96 m):
   - [ ] ¿Se ve **todo a la vez**, sin desplazar, con la pieza que más trabajos ofrece (panel plano: 5; alerón:
     4)? Sobran solo 41 px de 642: si con las gafas algo se corta o se ve el aviso «▼ MÁS ABAJO», apuntar la pieza.
   - [ ] ¿Se lee bien el **detalle de cada botón** (la letra pequeña: «20 µm seco (15–23 µm)», «3 capas · 87,5 µm:
     base + intermedia + barniz»)? Es la letra de 26 px (≥ 1° con el panel a 0,96 m). Si se lee justa, decirlo:
     no se ha reducido nada, pero tampoco hay sitio para agrandarla.
   - [ ] ¿Se distingue el **trabajo elegido** (borde amarillo) del que **pide la pieza** («Lo que pide la
     pieza» en su detalle)?
2. **Apuntar con el rayo:**
   - [ ] Los **botones de modo y dificultad** (64 px de alto, uno al lado de otro): ¿se acierta a la primera, sin
     pulsar el de al lado? Son los más pequeños de la pantalla. Si cuesta, lo siguiente sería ponerlos en dos
     filas, pero entonces el paso no cabría sin desplazar.
   - [ ] **Elegir un trabajo** y volver con **Atrás** y **Siguiente**: se conserva el trabajo, el modo y la
     dificultad.
3. **Trabajos por pieza** (comprobar con las gafas que salen y que se pueden pintar):
   - [ ] **Alerón** y **panel curvo de carenado**: salen **Bicapa** y **Tricapa**. Pintar la primera capa de cada
     una y comprobar que la pieza se evalúa con el espesor de **esa capa** (base 17,5 µm, 15–20), no con el del
     esmalte.
   - [ ] **Panel plano** y **panel remachado**: sale el **Sistema aeronáutico completo** (4 capas) y también
     **Anclaje** y **Aparejo** sueltos. Pintar el aparejo suelto: se evalúa con 57 µm (38–76).
   - [ ] **Modo feria**: no pasa por este paso; sigue arrancando con el panel plano y el esmalte a 60 µm.
4. **Rendimiento** (`adb logcat`, línea `[rendimiento]`): 72 FPS y GPU por debajo de ~11 ms con el menú en
   este paso, y sin tirón al pasar de la pieza a este paso. No se espera diferencia con el paso de antes
   (menos nodos, mismo panel): `docs/rendimiento.md`.

## Menús sin desplazar y panel de la práctica a un lado (13 nov 2026) — probar primero, 15 minutos

Lo nuevo: **los menús ya no se desplazan** (los paneles son más grandes: principal 1,1 × 0,79 m, portada
1,2 × 0,78 m, pausa 0,78 × 0,60 m, menú de mano 0,34 × 0,316 m; las listas largas van en columnas) y el
**panel de la práctica** (reloj, ayudas, mapa de calor) va **a un lado, por debajo de la vista, más cerca y
más grande**. Todo lo de abajo solo se valida con las gafas. Tamaños y razones: `docs/menus.md`.

1. **Menús sin desplazar** (recorrer portada, alumno, pieza, producto, equipo, práctica rápida, tutorial,
   repetir sesiones, pausa y menú de mano):
   - [ ] ¿Se ve **todo a la vez**, sin tener que desplazar y sin girar la cabeza? Apuntar **qué pantalla**
     y qué falta si no.
   - [ ] ¿Los paneles más grandes **tapan la pieza, el caballete o la pistola**, o chocan con la cabina?
     (Panel principal: `ui/interfaz_sesion.tscn`; portada: `Portada.PANEL_TAMANO_M`; pausa y menú de
     mano: `ui/interfaz_sesion.gd`.) ¿Es **demasiado grande** el menú de mano en la muñeca (ahora
     0,34 × 0,316 m, antes 0,34 × 0,204)?
   - [ ] **Repetir sesiones** enseña las 8 últimas prácticas en dos columnas y la lista de piezas, en dos
     columnas: ¿se lee y se acierta bien con el rayo? ¿Echas en falta alguna de las anteriores a las 8?
   - [ ] **Resultados** y **editor de fichas** siguen necesitando desplazar (no caben ni a 60° × 45°;
     `docs/menus.md`, «Pantallas que no caben»): ¿te parece aceptable, o prefieres partirlas?
2. **Panel de la práctica** (pintando, modo aprendizaje, con y sin sistema de capas):
   - [ ] (Desde el 18 nov va **anclado a la pared**, ver «Menús anclados a la pared» arriba: ya no va al lado de
     la mano libre.) **No tapa la pieza** mientras pintas; se ve de un vistazo. Ajustar en
     `data/anclaje_paneles/por_defecto.tres` (panel `practica`).
   - [ ] Se ve **entero** (nada cortado) y se leen el reloj, los tres indicadores, **«Terminar»**,
     **«Dejar secar»** y la capa actual, sin desplazar. Con «Dejar secar» abierto, también.
   - [ ] **Mapa de calor en directo**: ¿es **lo bastante grande y nítido** para controlar la pintura mientras
     trabajas (330 px de la maqueta, ~19 cm; `lado_mapa_px`)? ¿Se distinguen los colores y se lee la leyenda
     «falta / bien / sobra»? ¿Se nota el salto de 48 × 48 a 96 × 96 texels en las Pico?
   - [ ] Con el grip del mando libre se puede **soltar de la pared y mover**, y se queda donde lo dejas.
3. **Rendimiento** (Pico por cable, `adb logcat`, 72 FPS):
   - [ ] **FPS pintando con el panel y el mapa de 96 × 96** (antes 48 × 48): ¿siguen los 72 FPS? ¿Algún tirón
     cada 1,5 s (cada lectura del mapa)? Medido solo en headless (`docs/rendimiento.md`): el hilo principal
     gasta < 0,05 ms por actualización y el cálculo, ~10 ms en otro hilo; **falta medir la lectura de la
     textura (GPU → CPU) y la subida de la textura con las gafas**. Si hay tirones, bajar
     `lado_mapa_panel_cobertura` en `data/calidad/pico_standalone.tres` (a 64 o 48).
   - [ ] En el PC (192 × 192): ¿90 FPS sin tirones? Si no, bajar `data/calidad/pc_alta.tres`.

## Menús más grandes y puntero de la pausa (12 nov 2026) — probar primero, 10 minutos

Lo nuevo (lo que se vio con las gafas puestas): **todos los paneles, letras, botones y márgenes son
más grandes** (el panel principal y la portada pasan de 0,8 m a **1,0 m** de ancho; la pausa, de 0,64
a **0,72 m**; el menú de mano, de 0,24 a **0,34 m**) y el **puntero de la pausa acierta**: la causa era
que los paneles flotantes se dibujan con el 75 % de los píxeles en las Pico y el rayo calculaba el
punto sobre el dibujo, no sobre la maqueta de los botones (el clic caía al 75 % del sitio). Además, la
pausa se **vuelve a poner delante de los ojos** al ponerse las gafas y al recentrar. Los mínimos que
se miden (texto 1°, títulos 1,5°, botones 2,5°, 5 % de aire hasta el borde) están en
`data/legibilidad/por_defecto.tres`. Con el APK en las Pico y, después, en el PC con las Pico por cable.

1. **Tamaños cómodos** (esto solo se valida con las gafas). Recorrer **portada, alumno, pieza,
   producto, equipo, resultados y tutorial**:
   - [ ] ¿Se lee todo **sin acercar la cabeza**, también la letra pequeña (consejos, detalles, «▼ MÁS
     ABAJO», rótulos)? Si alguna cosa sigue pequeña, apuntar **en qué menú** y subir
     `texto_min_grados` en `data/legibilidad/por_defecto.tres` (el comprobador dirá qué hay que agrandar).
   - [ ] ¿Algún texto **pegado al borde** de su cuadro, tarjeta o botón? ¿Alguna cosa cortada?
   - [ ] ¿Se apunta bien a los **botones** y a las teclas del teclado en pantalla sin errar? ¿Son
     demasiado grandes ahora? (Se ajustan en `ui/estilo/tema_industrial.gd`: `ALTO_MIN_BOTON` y márgenes.)
   - [ ] ¿El panel principal de 1,0 m **choca con la cabina, la pieza o la pistola**? (Está en
     `ui/interfaz_sesion.tscn`; mientras se pinta mide lo mismo que antes.) ¿El panel de la **portada**
     se ve entero a la altura de los ojos, sin tapar el título?
2. **Menú de mano** (X): [ ] se ve entero y **a la distancia a la que lo miras** se lee. Apuntar la
   distancia real ojos–muñeca (con el brazo cómodo): ahora se supone **0,4 m**
   (`distancia_menu_mano_vr_m` en `data/legibilidad/por_defecto.tres`). [ ] ¿Es demasiado grande y tapa
   la pieza? (Se cambia `tamano_menu_mano_m` en `ui/interfaz_sesion.gd`.)
3. **Pausa al quitarse las gafas** (lo importante): pintando, quitárselas 10 s y volver a ponérselas.
   - [ ] La pausa aparece **delante de la cara y a la altura de los ojos** (no en el suelo, ni detrás,
     ni lejos).
   - [ ] **El punto del rayo está sobre el botón que se activa**: probar los seis botones, en las dos
     columnas y en los bordes del panel.
   - [ ] **Continuar** sigue la práctica, y el botón de menú del mando izquierdo y **B** (‹ CONTINUAR)
     **cierran la pausa sin apuntar**, desde la pantalla de inicio. (Desde *Ajustes* o *¿Seguro?* el botón
     de menú la cierra del todo y B vuelve atrás.)
   - [ ] Repetirlo **recentrando** (mantener el botón de menú de Pico para recentrar) con la pausa
     abierta: se coloca delante otra vez.
   - [ ] Si el rayo sigue sin acertar: anotar en qué botones falla y si el error es siempre del mismo
     lado (si crece hacia un borde, es de escala; si es un desplazamiento fijo, es de posición).
4. **Menú de mano y portada:** [ ] el rayo acierta igual (el menú de mano se dibuja también al 75 %).

## Pistola nueva (modelo STL de Cults3D, 12 nov 2026) — probar primero, 5 minutos

Lo nuevo: la pistola ya no es la provisional de cajas, sino el modelo STL definitivo (taza arriba, gatillo,
dos pomos atrás, racor de aire), **fijo** (gatillo y pomos no se mueven). **12 nov 2026, segunda versión:**
proporciones corregidas (**~17 cm de largo sin taza, ~37 cm de alto con taza y racor**; antes se veía a la mitad)
y el detalle del STL horneado en un mapa de normales (antes se veían triángulos). En el PC se carga la versión de
~39.000 triángulos y en el APK la de ~6.800. Imagen de perfil con la boquilla marcada:
`docs/capturas/pistola-perfil.png`. La boquilla queda a unos 13 cm por delante del agarre y 12 cm por encima.

1. **Tamaño y proporciones.** Con la pistola en la mano, en las gafas:
   - [ ] ¿Tiene el tamaño de una pistola real? ¿La taza es proporcionada? Si no, medir una pistola real y
     corregir `factor_escala_m_por_unidad` (todo el cuerpo) o `taza_escala_relativa` (solo la taza) en
     `data/modelo_pistola/por_defecto.tres` y regenerar (ver `gun/README.md`).
2. **Agarre.** [ ] ¿La mano del mando queda donde se agarraría el mango (parte recta, a media altura)? Si no,
   mover `agarre_stl` (Z del STL = arriba) y regenerar con Blender (`gun/README.md`).
3. **Boquilla y cono.** [ ] El cono de pulverización sale de la punta de la boquilla (el casquillo delantero), sin
   atravesar la pistola. [ ] Con la pistola derecha, el abanico sale vertical, como antes.
4. **Comodidad.** [ ] La taza no tapa la vista del trabajo (está encima y algo hacia atrás). [ ] Se ve bien de
   cerca: sin facetas, con las estrías del pomo y los nervios del mango; sin manchas raras ni parpadeo de bordes.
5. **Pico.** [ ] En el APK, la versión de ~6.800 triángulos se ve igual de bien que la de PC (salvo el contorno de
   la taza, algo más poligonal) y los 72 FPS del menú y de pintar no bajan respecto a antes (líneas `[rendimiento]`
   de `adb logcat -s godot`).
6. **Material.** [ ] Cuerpo grafito metálico y taza aluminio claro: ¿se distinguen bien con la luz de la cabina?

## Sistemas de pintado por capas (Fase 3, 12 nov 2026) — probar en este orden

Lo nuevo de esta tanda: **sistemas de pintado** (monocapa, bicapa, tricapa y aeronáutico completo) que
se pintan **capa a capa**; **«Dejar secar»** (no hay esperas reales: el alumno elige un tiempo de una lista y el
tiempo salta de golpe), juzgado contra la **ventana de repintado** de cada producto; la **ayuda por nivel**
(Fácil: ventana recomendada; Medio: hoja técnica; Difícil y examen: nada); los **errores de orden y de secado**
en el informe; la **nota por capas**; el **editor de fichas** del profesor y el paso del tutorial **«Bordes
primero»**. Con el APK en las Pico y `adb logcat -s godot` puesto; después, lo mismo en el PC. Si algo falla,
copiar las líneas `[rendimiento]` y el CSV del informe del sistema (`sistema_<sistema>_<pieza>_<fecha>.csv` en la
carpeta del alumno).

1. **Rendimiento primero (72 FPS en las Pico).** Panel plano, aprendizaje, sistema **Bicapa**.
   - [ ] Pintando la primera capa, las líneas `[rendimiento]` dan lo mismo que con un producto suelto
     (72 FPS, GPU por debajo de ~11 ms). El sistema no añade texturas ni trabajo de la tarjeta gráfica: lo
     único nuevo por frame son unas comparaciones con cada muestra de la pistola (0,004 ms medido en el PC).
   - [ ] **Dejar secar** 24 h o 7 días: al confirmar no hay tirón (es un salto: una sola actualización del
     acabado de la pieza).
   - [ ] Al **terminar cada capa** («Evaluando…») no hay un tirón mayor que al terminar una práctica normal.
     Al terminar la **última** se evalúa además el conjunto (suma de las capas): unos milisegundos más, en
     otro hilo.
2. **Elegir el sistema.** Menú → **¿Qué trabajo vas a hacer?** → columna **Acabados**: **Bicapa**, **Tricapa**
   o **Sistema aeronáutico completo** (el de 2 capas ya no sale).
   - [ ] Con el alerón o el panel curvo salen **Bicapa** y **Tricapa**; con el panel plano o el remachado, el
     **Sistema aeronáutico completo** (4 capas). Cada uno con sus capas en pocas palabras y su total en µm, y
     caben en el panel sin desplazar.
   - [ ] Elegir un trabajo de una sola capa (por ejemplo **Imprimación epoxi**) quita el sistema.
3. **Dejar secar en el panel.** Sistema **Bicapa**, aprendizaje, **Fácil**.
   - [ ] La pantalla «elige la primera capa» marca **LA SIGUIENTE** (la base). No hay ningún reloj.
   - [ ] Pintar la base. Arriba: «Capa 1 de 2 · Base bicapa (color) · mano 1 de 2». **Dejar secar** (abajo)
     abre la lista de tiempos en lugar de las ayudas: 5 min, 10, 15, 30, 1 h, 2 h, 5 h, 8 h, 24 h, 7 días.
     Debajo, en azul: «Recomendado: deja secar al menos 5 min (entre manos de «Base bicapa (color)»)».
   - [ ] Elegir **5 min** y confirmar: la base **deja de verse húmeda en el momento** (pierde el brillo húmedo) y se
     vuelve a la pintura. Pintar otra vez: «mano 2 de 2».
   - [ ] **Terminar capa** → entre capas, a la derecha **Dejar secar** con «llevas 0 s» y la recomendación de
     la base antes de pintar encima («al menos 15 min»). Elegir **15 min**, confirmar («llevas 15 min»), elegir el
     barniz y empezar: debajo se ve la base (con el color elegido).
   - [ ] **Fede:** ¿la lista de tiempos sirve para el aula? (`data/secado/` o el editor, pestaña Secado.)
4. **Dejar secar en el menú de mano.** El mismo sistema, pintando.
   - [ ] Arriba del menú de mano: la capa y la mano, **DEJAR SECAR ‹ 5 min ›** y **SECAR 5 MIN**. Con el
     joystick: arriba/abajo hasta «Dejar secar», izquierda/derecha cambia el tiempo; en la fila de debajo,
     izquierda o derecha lo confirma. Con el rayo, − / + y el botón.
   - [ ] Antes de pintar nada, «Secar» está apagado y dice «Pinta primero: no hay nada que secar».
5. **Errores de secado y orden** (aprendizaje, Fácil: solo avisan).
   - [ ] **Sistema Monocapa:** epoxi, **Dejar secar 10 min**, esmalte. Entre capas (en amarillo, al pintar el
     esmalte) y en resultados: ««Esmalte monocapa 2K» sobre «Imprimación epoxi 2K»: dejaste secar 10 min; la
     ficha de «Imprimación epoxi 2K» pide entre 5 h y 48 h: disolvente atrapado…».
   - [ ] Lo mismo dejando secar **7 días**: «…dejaste secar 7 días… pide entre 5 h y 48 h: mala adherencia: pasado el
     máximo de repintado hay que lijar…». Con **8 h**: ningún error.
   - [ ] **Bicapa:** base y barniz a los **7 días**: ningún error (la base no tiene máximo en su ficha).
   - [ ] Segunda mano de la base **sin dejar secar**: error de secado corto entre manos y, en la pieza, ¿descuelga de
     verdad? (es la física de la Fase 2: debería).
   - [ ] El barniz **antes** que la base: error de orden con su motivo.
   - [ ] **Terminar y evaluar** con capas sin aplicar: la capa sale «no aplicada · nota 0» y el error.
   - [ ] **Fede:** ¿las ventanas de repintado de `data/productos/` (o del editor) son las de las hojas técnicas?
     ¿Y las causas (`causa_secado_corto` / `_largo` en `data/evaluacion_sistemas/`)?
6. **Ayuda por nivel.** El monocapa, después de la epoxi.
   - [ ] **Medio:** no sale la recomendación; sale el botón **Hoja técnica** y, al pulsarlo, el espesor, las manos,
     el oreo y «Repintado: 5 h mínimo, 48 h máximo». En el menú de mano, el mismo botón.
   - [ ] **Difícil:** ni recomendación ni hoja técnica.
   - [ ] **Examen** (aunque sea Fácil): nada, entre capas no se marca la capa que toca y los avisos no salen
     hasta el final. En resultados, en Difícil los errores **restan** («−1,0 …») y en Fácil salen como «Aviso:».
7. **Resultados del sistema.**
   - [ ] La nota global, **Capas** y **Conjunto**, cada capa con su nota, su espesor medio y su tolerancia,
     el conjunto (espesor total) y los errores con su causa y sus números. Todo cabe o se desplaza.
   - [ ] **Ver** de cada capa pinta **su** mapa de calor sobre la pieza; **Espesor** (arriba), el del
     conjunto; **Acabado** vuelve a la pieza pintada.
   - [ ] En la carpeta del alumno: el informe de cada capa (como siempre) y el del sistema (`sistema_….json`,
     `.csv`, `.png` y `…_capa1.png`…). El CSV se abre bien en Excel y cada error trae «dejado secar» y «ventana
     de la ficha».
   - [ ] **Repetir sistema** empieza otra vez desde «elige la primera capa»; **Siguiente alumno**, como siempre.
8. **Producto suelto.** Panel carenado con el esmalte (2 manos), aprendizaje.
   - [ ] **Dejar secar** también está: tras la primera mano, 15 min y la segunda mano no descuelga. (Aquí no se
     evalúa la ventana: solo seca la pintura.)
9. **Recuperar y repetir con secados.** En un producto suelto, dejar secar a mitad de práctica y cerrar el
   programa de golpe.
   - [ ] Al volver, **Recuperar**: la pieza queda igual que antes del cierre (lo dejado secar se repite en su
     momento: no aparecen descuelgues que no había).
   - [ ] **Repetición** de una práctica con «Dejar secar»: la pintura se repinta igual (sin descuelgues de más).
10. **Editor de fichas (profesor).**
    - [ ] **En el PC:** panel del profesor → **Editor de fichas**: Productos · Pistolas · Sistemas · **Secado**.
      En la epoxi, cambiar el máximo de repintado a 24 h y **Guardar** (★). La siguiente práctica lo usa (la
      recomendación de Fácil dice «entre 5 h y 24 h»).
    - [ ] Poner el mínimo por encima del máximo, o un valor negativo: no se guarda y dice por qué.
    - [ ] **Secado:** escribir «5 min; 30 min; 2 h; 8 h; 24 h» y Guardar: la lista de «Dejar secar» cambia. Una
      lista desordenada o con «mucho» no se guarda. Cambiar la ayuda de Medio a «ventana recomendada» con − / +.
    - [ ] **Exportar** y, en la otra máquina (o tras **Restaurar todo**), **Importar**: vuelven los cambios.
    - [ ] **En las gafas:** cabecera del menú → **Fichas** (no sale en examen). Se cambian los valores con − / +;
      la lista de tiempos solo se ve. ¿Se lee bien?
    - [ ] Con una práctica en marcha, el botón del editor del panel del profesor está apagado.
11. **Tutorial: paso 5 «Bordes primero».** Superar antes los cuatro pasos (o marcarlo desde el progreso).
    - [ ] Sobre la chapa se ve el **contorno** en ámbar, con las esquinas marcadas; al pasar por cada tramo
      con pintura se pone **verde**.
    - [ ] La línea amarilla y la bola empiezan por el **borde de arriba**, después el **de abajo**; los lados
      se hacen siguiendo el contorno. La bola va a la misma velocidad que en «Pintar una pieza» (la calculada
      con el equipo).
    - [ ] Con el contorno verde (85 %), la línea pasa a la primera pasada de la superficie plana.
    - [ ] Si se empieza por el centro, avisa en rojo en el momento y el paso **no se supera** aunque la nota
      sea buena («No cumple: Contorno repasado antes de la superficie plana…»).
    - [ ] **Fede:** franja de borde (4 cm), tramos (5 cm), 85 % del contorno, 1 s en el plano para «empezarlo»
      y los mínimos (nota 5, 10 % sin cubrir, 5 % de bordes sin cubrir) en `data/tutorial/por_defecto.tres`.

## Física de la pintura y nota (Fase 2, 11 nov 2026) — probar en este orden

Lo nuevo de esta tanda: película **húmeda y seca** con el oreo de cada producto, **poder cubriente**
(una capa fina deja ver el fondo), **capa fina** (mano de niebla) como tipo de mano, **piel de naranja** y
**pulverizado seco** como defectos con su causa, descuelgue según la pendiente y la viscosidad, y la
**nota revisada** con cada descuento explicado. Con el APK en las Pico y `adb logcat -s godot` puesto. Si un
paso falla, copiar las líneas `[rendimiento]` y la nota con sus descuentos (están en el CSV del informe).

1. **Rendimiento primero (72 FPS).** Panel plano, aprendizaje, Medio, pintar 2 minutos seguidos.
   - [ ] Las líneas `[rendimiento]` pintando dan lo mismo que antes de esta tanda (72 FPS, GPU por debajo
     de ~11 ms). Lo único nuevo por frame es una división en el shader de la película y la mezcla con el
     color del fondo en el material: no debería notarse. Si baja, copiar 3 o 4 líneas.
   - [ ] **Terminar:** la pantalla «Evaluando…» no tarda más que antes (la piel de naranja y el pulverizado
     seco se calculan ahí: en el PC, unos 50 ms con una práctica de 2 minutos). Si tarda más de 2 s en las
     Pico, apuntarlo.
2. **Húmedo a seco (oreo).** Panel plano con imprimación epoxi (oreo de 10 min) y con barniz en el
   carenado (3 min).
   - [ ] Recién pintado brilla (húmedo) y el brillo se apaga a lo largo del oreo del producto: la epoxi
     tarda claramente más que el barniz. **Fede:** ¿los tiempos de oreo de `data/productos/`
     (`tiempo_oreo_s`) se parecen a los del taller?
   - [ ] El relieve de las pasadas se nota menos a medida que orea (la película «encoge» al seco).
   - [ ] En resultados y en el CSV salen el **espesor húmedo** depositado y el **seco** (el de la nota).
     Con la galga de peine, el húmedo de una mano bien dada debería parecerse al de la tabla de
     `docs/docente/valores-pendientes-validar.md` (sección 8).
3. **Poder cubriente (transparencia).** Una pasada rápida o lejana sobre el panel plano con epoxi.
   - [ ] Donde hay poca pintura se ve el **aluminio** a través, y el color del producto va tapando a medida
     que hay más espesor; con el espesor de la ficha ya no se ve el metal. Donde no hay pintura se ve el
     metal tal cual.
   - [ ] **Barniz** (carenado): se ve **la base azul** debajo (el barniz es transparente); donde falta barniz
     la base se ve **mate**, y donde lo hay, brillante. **Aparejo:** se ve la imprimación debajo; la **base**
     se ve sobre el aparejo.
   - [ ] **Fede:** ¿el espesor con el que cubre cada producto (`espesor_cubricion_total_um`) y la forma de
     la curva (`forma_curva_cubricion`, en `data/ajustes_pintura/`) se parecen a lo real?
   - [ ] En las Pico la mezcla se ve igual que en el PC (es solo color: no hay transparencia real).
4. **Capa fina.** En «Equipo», **MANO: Capa fina** (con la imprimación epoxi del panel plano).
   - [ ] El texto de debajo dice el objetivo de capa fina (8 µm, de 6 a 10) y la bola guía va **más
     deprisa** que con mano normal.
   - [ ] Dar una capa fina siguiendo la bola: la nota sale con «· CAPA FINA» y el espesor medio en su
     rango. Dar después una mano normal con «Capa fina» elegida: la nota baja y sale el aviso «El espesor
     medio… es el de una mano normal».
   - [ ] Con el **wash primer** el botón de capa fina está apagado.
   - [ ] **Fede:** los objetivos de capa fina de cada producto (`capa_fina_*` en `data/productos/`)
     ¿son los del taller?
5. **Defectos con causa.**
   - [ ] **Descuelgue:** pararse 1,5 s a 10–12 cm: sale «Descuelgue… te paraste 1,5 s a 11 cm» y, si cae,
     la chorrera. En la sección de fuselaje (superficies tumbadas por arriba) hace falta más pintura para
     que cuelgue que en la parte vertical.
   - [ ] **Piel de naranja:** pintar a 28–30 cm, o muy deprisa, o con la presión por debajo del rango del
     producto (menú de mano): se ve más textura y sale el defecto con la causa («pistola lejos (29 cm)»,
     «pasada demasiado rápida…», «presión baja…»).
   - [ ] **Pulverizado seco:** pintar a 35–40 cm o con 3,5 bar: superficie arenosa y mate, y el defecto
     «pistola demasiado lejos…» o «presión alta…».
   - [ ] **Fede:** umbrales de `data/evaluacion/` (`piel_naranja_*`, `pulverizado_seco_*`) y lo que restan
     (`penalizacion_defectos`).
6. **Nota revisada.** Hacer 3 prácticas: una buena, una regular y una mala, en Medio.
   - [ ] La buena pasa del 8, la regular sale entre 5 y 8 y la mala por debajo de 5.
   - [ ] En resultados, **DÓNDE SE HAN PERDIDO LOS PUNTOS** lista los 5 descuentos mayores con su motivo y
     el CSV los trae todos (filas «descuento 1…»). Comprobar que los motivos son justos.
   - [ ] **Fede:** pesos (30 / 15 / 35 / 10 / 10), `fraccion_eficiencia_buena` (65 %) y chorreras
     (0,3 + 0,1 por cm, máx. 2) en `data/evaluacion/por_defecto.tres`.

## Menús: Atrás, Aceptar, desplazar y mover (11 nov 2026) — probar en este orden

Lo nuevo de esta tanda: todos los menús tienen **‹ Atrás** abajo a la izquierda (menos la
portada) y **Aceptar** abajo a la derecha si hay una decisión; si no caben, se desplazan con el
aviso amarillo **▼ MÁS ABAJO**; con un menú abierto **A = Aceptar y B = Atrás** en la mano de la
pistola y **los dos joysticks** desplazan las listas. Explicación y auditoría:
[`menus.md`](menus.md). Capturas de cada menú: `capturas/menus/`. Con el APK en las Pico y
`adb logcat -s godot`; si algo falla, apuntar el menú, el mando y qué se esperaba.

En **todos** los menús, comprobar además: el panel se coge con el **grip del mando libre**
apuntándolo con **cualquiera de los dos rayos**, y se lee sin acercarse.

1. **Portada.**
   - [ ] Menú principal: el joystick de **cada** mano sube y baja la opción resaltada (el mando
     vibra) y **A** entra en ella; el botón amarillo «ENTRAR: …» dice cuál. **B** pregunta si
     salir; **B** otra vez cancela. Caben las 8 opciones sin desplazar.
   - [ ] **Ajustes:** se abre sin errores (antes salía un error de script en logcat), los − / +
     de la estatura se apagan en los límites, **B** vuelve.
   - [ ] **Salir:** B = Cancelar, A = Salir.
   - [ ] **Grip** del mando libre sobre el panel de la portada: se mueve y se queda donde se suelta.
2. **Alumno.** Escribir un nombre nuevo con el teclado de la pantalla y pulsar **B**: sale el
   aviso «Tienes cambios sin aceptar…»; **B** otra vez vuelve a la portada. Volver a entrar y
   pulsar **A**: pasa a la pieza.
3. **Pieza.** Con el rayo de la **pistola** sobre la lista de piezas, mover el joystick del
   **mando libre**: la lista baja (antes no hacía nada). Y al revés: rayo del mando libre y
   joystick de la pistola. **B** vuelve al alumno sin perder el nombre; **A** sigue.
4. **Producto, modo y dificultad** (antes se cortaba por abajo):
   - [ ] Se ven **‹ ATRÁS** y **SIGUIENTE: EQUIPO** siempre, abajo.
   - [ ] La columna de dificultad no cabe entera: sale **▼ MÁS ABAJO** y se baja con
     cualquiera de los dos joysticks (o cogiendo la barra de la derecha con el rayo, que ahora
     es el doble de ancha). **Fede:** ¿molesta tener que bajar aquí? Si sí, se puede quitar el
     título de esta pantalla para que quepa.
   - [ ] **B** vuelve a la pieza y la pieza sigue elegida.
5. **Equipo.** La lista de boquillas se baja con los dos joysticks; **A** = Empezar; **B** vuelve
   al paso del trabajo con todo elegido. Los cambios de presión y abanico no se pierden al volver.
6. **Pintando** (sin menú abierto): **A/B siguen cambiando el caudal** y el joystick de la
   pistola **gira la pieza** (sección de fuselaje), como antes. Con el panel apartado, el
   joystick del mando libre sigue bajando sus listas.
7. **Menú de mano** (X), pintando (antes se cortaba por la derecha: el botón Pausa):
   - [ ] Se ve entero, con **‹ CERRAR** arriba junto a «PISTOLA». **B** lo cierra.
   - [ ] Mientras está abierto, **A/B no tocan el caudal**. El joystick de **cualquiera de las
     dos manos** elige fila (arriba/abajo) y cambia el valor (izquierda/derecha).
   - [ ] **Fede:** ¿resulta natural que, con el menú de mano abierto, B lo cierre en vez de
     abrir el caudal? (Se cambia en `data/controles/por_defecto.tres`.)
8. **Pausa** (botón de menú del mando izquierdo):
   - [ ] **B** = Continuar (abajo a la izquierda, «‹ CONTINUAR»). El botón de menú sigue abriendo
     y cerrando la pausa.
   - [ ] **Ajustes** de la pausa: **B** vuelve. **Terminar práctica** → «¿Seguro?»: **B** = No,
     **A** = Sí.
   - [ ] El panel de la pausa se coge con el grip y se mueve.
9. **Resultados.** Arriba a la derecha, **Acabado / Espesor / Repetición**. Los consejos y la
   columna de la nota se bajan con los joysticks (sale **▼ MÁS ABAJO**). **A** = Siguiente
   alumno; **B** vuelve a la preparación del equipo con la misma pieza y producto. Abrir la
   **Repetición**: **B** la cierra y vuelve a los resultados.
10. **Tutorial.** Pasos: **A** = Empezar paso, **B** = Salir del tutorial. Al terminar un paso:
    **A** = Siguiente paso (o Repetir si no se ha superado), **B** = Ver los pasos.
11. **Repetir sesiones** (desde la portada): la lista baja con los dos joysticks; **B** vuelve a
    la portada; con una práctica abierta, **B** la cierra y vuelve a la lista.
12. **Mano izquierda** (Ajustes → izquierda): repetir 2, 3 y 7. Ahora **X/Y del mando
    izquierdo** son Aceptar/Atrás en los menús (y el caudal pintando); A/B del derecho, el menú
    de mano y las ayudas.
13. **Lectura y FPS:** textos de los pies y del aviso ▼ legibles a la distancia normal; las
    líneas `[rendimiento]` siguen en **72 FPS** en los menús (no se ha añadido ningún panel).

## Rendimiento y funciones de oficio (8 nov 2026) — probar en este orden

Lo nuevo de esta tanda: los tirones de la telemetría, al empezar a pintar, al salir la nota
y al cambiar de pantalla (`docs/rendimiento.md`, *Práctica larga*); el error del botón 734;
niveles de dificultad; chorreras en la nota; solape revisado; preparación del equipo;
colores en la preparación; panel de cobertura en directo; resumen de ahorro; y la vista de
espectador del PC. Con el APK en las Pico y `adb logcat -s godot` puesto desde el principio.
Si un paso falla, copiar para Claude las líneas `[rendimiento]`, `[registro]` y `[controles]`.

1. **Tirones pintando (lo primero).** Panel plano, aprendizaje, nivel medio, con el **menú de
   mano abierto** (X): pintar 2–3 minutos seguidos, en zigzag, soltando el gatillo fuera.
   - [ ] Las líneas `[rendimiento] Tirón …` ya no deberían salir cada pocos segundos. Si sale
     alguna, ahora dice **qué receptor** tardó y cuánto, p. ej. `pintando (telemetría:
     ControladorTutorial._al_recibir_telemetria 18,2 ms, pistola 0,3 ms; medido en el hilo
     principal: 18,9 ms)`. **Copiar esas líneas enteras.**
   - [ ] Si la línea termina en `medido en el hilo principal: 1,0 ms` (poco) con un tirón de
     25 ms, el frame lo alargó el **render (GPU)** o el sistema, no el código: copiar también
     2–3 líneas `[rendimiento]` normales de alrededor (con `GPU … ms`).
   - [ ] Lo mismo con el **panel de cobertura** a la vista (paso 7) y con el menú de mano cerrado.
2. **Tirón al empezar a pintar.** Elegir pieza (se genera en segundo plano: la anterior sigue
   un momento a la vista), pulsar Empezar enseguida.
   - [ ] Sin tirón de 100 ms al acabar la cuenta atrás (antes: `pintura: preparar pieza`).
     Si sale, copiar la línea: dirá cuánto es ya solo `pintura: preparar pieza` (crear las
     texturas; los shaders se compilan ahora en el menú, uno por frame).
   - [ ] En el menú, al elegir la sección de fuselaje o el alerón, sin parón de medio segundo.
3. **Tirón al salir la nota y al cambiar de pantalla.** Terminar una práctica de 2 minutos.
   - [ ] La nota sale primero y el resto de la pantalla aparece en los 2 frames siguientes
     (no debe notarse; si se nota "a saltos", decirlo).
   - [ ] Sin la línea `Tirón de 126 ms durante: resultados`. Si sale algún tirón, copiarlo.
   - [ ] Pasar por los pasos del menú (alumno → pieza → producto → equipo) varias veces: sin
     tirones de 50–70 ms. Los primeros segundos tras arrancar, el menú prepara las letras
     (una cosa por frame): si en ese rato hay algún tirón pequeño, apuntarlo.
4. **Error del botón 734.** Pulsar todos los botones de los dos mandos (también el de menú y
   el de Pico).
   - [ ] En logcat, al arrancar: `[controles] Mandos de juego (gamepad) que ve el sistema: «…»`
     (copiar el nombre).
   - [ ] Si sale el `ERROR: Index (int)p_button = 734…`, justo después debe salir **una vez**
     `[registro] Aviso conocido e inofensivo («JoyButton::MAX»): …` (no se puede evitar que el
     motor lo escriba; ver `docs/controles.md`, *Error del botón 734*).
   - [ ] Ningún botón hace dos cosas a la vez ni pulsa nada en los menús por su cuenta.
5. **Niveles de dificultad.** Hacer la misma práctica (más o menos igual de bien) en fácil,
   medio y difícil.
   - [ ] La nota baja de fácil a difícil; el nivel sale en la nota (`NOTA · APRENDIZAJE · MEDIO`),
     en el historial del profesor y en el informe (`dificultad`).
   - [ ] **Fede:** ¿los márgenes de cada nivel son razonables? (tabla en el manual del
     profesor, 2.2 bis; ficheros `data/dificultad/`).
6. **Chorreras y solape.**
   - [ ] Provocar una chorrera (pararse 1–2 s a 10 cm, o dar la 2ª mano enseguida con el
     acabado): en resultados sale en rojo «1 chorrera (la más larga cae … cm): −… puntos» y en
     los defectos con su causa («te paraste …»).
   - [ ] Que una chorrera que se ve claramente en la pieza **siempre** salga, y que lo que resta
     parezca justo (**Fede:** `puntos_chorrera*` en `data/evaluacion/`).
   - [ ] **Solape:** pintar a ojo al 50 % y dar un repaso vertical del borde a mitad: el
     informe mide todas las parejas de pasadas horizontales y una buena técnica saca el
     apartado de solape completo (CSV, *puntuación técnica: solape*).
7. **Panel de cobertura en directo** (aprendizaje): en el panel apartado, mapa de calor
   pequeño, espesor medio frente al objetivo y avisos.
   - [ ] Se lee con el panel apartado y no tapa la pieza; se actualiza cada ~1,5 s.
   - [ ] Los colores coinciden con lo que se ve pintado (azul falta, gris bien, rojo sobra) y
     las chorreras aparecen al poco de verlas caer.
   - [ ] **En examen no sale.** 72 FPS con el panel a la vista (paso 1).
8. **Preparar el equipo** (nuevo paso «Equipo» tras «¿Qué trabajo vas a hacer?»).
   - [ ] Boquillas: las adecuadas para el producto lo dicen. Con **2,0 mm** sale claramente
     más pintura (la franja carga más) y con el acabado chorrea antes.
   - [ ] **Manómetro:** el rango del producto en verde; la aguja y el número coinciden con el
     menú de mano (abrirlo con X después de Empezar). Con 1 bar se ve más piel de naranja; con
     3,5 bar, más mate/arenoso.
   - [ ] Abanico −/+: la franja pintada se estrecha y se ensancha.
   - [ ] **Colores** en la misma pantalla: el elegido es el que se pinta; con el menú de mano,
     pintando, no se puede cambiar.
   - [ ] **Fede:** boquillas adecuadas y rango de presión de cada producto (`data/productos/`):
     ¿son los de vuestras hojas técnicas?
9. **Resumen de ahorro** en resultados: tiempo, pintura, € y g de COV.
   - [ ] **Fede:** precios, COV, mezcla mínima, disolvente y minutos (`data/productos/`,
     `data/ahorro/`): poner los reales del taller.
10. **Vista de espectador (PC con las Pico por cable).** En el panel del profesor,
    **Proyectar (F4)**.
    - [ ] Se abre otra ventana con lo que ve el alumno, suavizado (no marea en el proyector);
      **Cámara** (o C) cambia a la cabina desde fuera; F11 pantalla completa.
    - [ ] **Con la ventana abierta, las gafas siguen a 90 FPS** (F3 o `[rendimiento]`). Si
      bajan, apuntarlo: se reduce `frecuencia_vista_espectador_hz` o
      `resolucion_vista_espectador` en `data/calidad/pc_alta.tres`.
    - [ ] Arrastrar la ventana al proyector (segunda pantalla) y dejarla a pantalla completa.

## Controles, menús y robustez (noviembre 2026) — probar en este orden

Lo nuevo de esta tanda: portada al arrancar, menú de pausa, menú de mano, mandos según
`data/controles/` (explicados en [`controles.md`](controles.md)), tramo de solo aire del
gatillo más largo y la corrección del bloqueo al quitarse las gafas. Con el APK en las Pico y
`adb logcat -s godot` puesto desde el principio (hace falta para el paso 3). Si un paso
falla, parar y copiar para Claude las líneas `[sesion_xr]`, `[xr]` y `[principal]`.

1. **Arranque y portada:** el APK abre la **portada** (cabina con un tramo de ala azul que
   gira, título que se "pinta", menú a la derecha). En logcat sale `[sesion_xr] … -> FOCUSED`
   y `[sesion_xr] gafas EN USO`. El rayo del mando pulsa las opciones y el mando vibra un
   instante al pasar por cada una.
   - [ ] Las líneas `[rendimiento]` en la portada dan unos **72 FPS** (GPU por debajo de ~11 ms).
     Si no, copiar 3 o 4 líneas: se recorta la neblina de la portada (`data/portada/`).
   - [ ] **Ajustes** de la portada: volumen, mano y estatura (*Medir* con las gafas puestas y de pie).
2. **Práctica, Tutorial y Repetir sesiones** desde la portada: Práctica abre el menú de
   siempre; Tutorial pide el nombre y entra en el tutorial; Repetir sesiones enseña la lista de
   prácticas grabadas (si no hay, lo dice). El botón **Menú** de la cabecera vuelve a la portada.
3. **Quitarse y ponerse las gafas** (lo que antes bloqueaba el simulador). Con logcat puesto:
   - [ ] **En la portada:** quitárselas 10 s y volver a ponérselas. La portada sigue en VR y
     responde al rayo.
   - [ ] **Pintando:** quitárselas 10 s. Al ponérselas, el **menú de pausa** está delante con
     el aviso «Te has quitado las gafas…»; el reloj no ha corrido. *Continuar* y seguir pintando.
   - [ ] Lo mismo **dejándolas 2 minutos** (que se duerman) y **con el botón Pico** (menú del sistema).
   - [ ] Si se bloquea en algún caso: copiar **todas** las líneas `[sesion_xr]` desde que se
     quitaron. Dicen el estado anterior y el nuevo de cada paso (p. ej. `FOCUSED -> VISIBLE`,
     `aplicación: primer plano -> segundo plano`, `STOPPING -> IDLE`) y, con eso, dónde falla.
   - [ ] Apuntar la secuencia que da la Pico al quitárselas (se espera `FOCUSED -> VISIBLE ->
     SYNCHRONIZED -> STOPPING -> IDLE` y al volver `IDLE -> READY -> SYNCHRONIZED -> VISIBLE ->
     FOCUSED`). Si sale otra cosa no pasa nada mientras se recupere, pero conviene saberlo.
4. **Botones** (pistola en la derecha): A/B caudal −/+; botón de menú del izquierdo abre y
   cierra la pausa; X abre y cierra el menú de mano; Y apaga y enciende el cono y el anillo de
   distancia (en examen no hace nada).
   - [ ] Con el **grip** del mando libre, coger el panel del menú y dejarlo en otro sitio; al
     empezar a pintar se aparta, y al volver al menú vuelve donde se dejó.
   - [ ] **Joystick del mando libre** sobre la lista de piezas o de repeticiones: baja y sube
     (desde el 11 nov también el de la pistola con un menú abierto: ver *Menús* arriba).
   - [ ] **Joystick de la pistola** con la *Sección de fuselaje*: la pieza gira sobre el soporte.
     Pintar, girar y pintar el otro lado: la pintura cae donde apunta el cono (no en el sitio
     de antes de girar).
5. **Menú de pausa:** delante y a la altura de los ojos, se lee bien. Probar cada opción:
   *Continuar* (la pistola no pinta hasta soltar el gatillo), *Reiniciar pieza* (la pieza
   queda limpia), *Cambiar de pieza*, *Ajustes* (mano izquierda: la pistola cambia de mano y
   los botones se espejan), *Terminar práctica* y *Volver a la portada*.
   - [ ] **Examen:** pausar 20 s a mitad; en el informe, la duración no incluye esos 20 s.
6. **Menú de mano** (X): sobre la muñeca del mando libre.
   - [ ] **Postura:** se lee girando un poco la muñeca, sin taparse con la pistola. Si no, decir
     hacia dónde moverlo (`transform_menu_mano_vr` en `ui/interfaz_sesion.gd`).
   - [ ] **Legibilidad** con la resolución reducida de las Pico (75 %): números del manómetro,
     de los pomos y de la lectura en vivo. Si cuesta leer, subir `escala_paneles_flotantes` en
     `data/calidad/pico_standalone.tres` (0,85 o 1) y mirar los FPS.
   - [ ] La **aguja del manómetro** gira con la presión; con más presión el abanico pintado es
     algo más ancho y con muy poca la piel de naranja se nota más.
   - [ ] **En vivo** pintando: espesor y cobertura cambian cada ~2 s y son razonables al compararlos
     con la nota del final. Sin tirones cada 2 s (si los hay, apuntar las líneas `[rendimiento] Tirón`).
   - [ ] **Color:** entre piezas se puede elegir; pintando, las muestras están apagadas.
   - [ ] **Examen:** solo presión, caudal y abanico.
   - [ ] **72 FPS** con el menú de mano abierto pintando.
7. **Gatillo:** apretando muy despacio, el primer tercio del recorrido solo echa aire (se oye el
   siseo y el cono se ve, pero no sale pintura) y después empieza la pintura. Fede: ¿se parece
   al de la pistola real? Se ajusta con `umbral_apertura_pintura` (ahora 0,35) en
   `data/ajustes_pistola/por_defecto.tres`.
8. **Mano izquierda completa:** en Ajustes, *Izquierda*. Pistola en la izquierda; A/B de ese
   mando hacen el caudal, X/Y del derecho (ahora A/B) el menú de mano y las ayudas; la pausa
   sigue en el botón de menú del mando izquierdo.
9. **PC con las Pico por cable:** repetir 3 (quitarse las gafas pintando) y desenchufar el cable
   a mitad: pasa al ratón con el menú de pausa abierto; al enchufar, vuelve a VR.

## Orden recomendado para la primera sesión con gafas

Conviene seguir este orden: cada paso necesita que funcione el anterior. Si uno falla,
parar y pasar a Claude los mensajes de la consola.

1. **Arranque en el PC con las Pico por cable** (SteamVR o PICO Business Streaming en
   marcha, ver `docs/instalacion-pc.md`). Sale la portada; elegir *Práctica*. En la consola deben salir
   `[principal] Gafas detectadas (OpenXR): modo VR.`, `[xr] Modo VR: pistola en la mano derecha.`,
   `[calidad] Preset 'PC alta' aplicado.` y `[calidad] Física a 90 Hz (frecuencia de las gafas).`
   (o 72 Hz). En las gafas se ve la cabina, el caballete y el panel de menú a la izquierda,
   con el suelo a la altura correcta.
2. **Seguimiento y pistola en la mano:** cabeza y mandos sin retraso; la pistola en la mano
   derecha, con la boquilla apuntando hacia donde apunta el mando; en la otra mano, una
   bolita azul.
3. **Menú con el rayo del mando:** al apuntar al panel sale un rayo amarillo; el gatillo pulsa
   los botones (también los pequeños y las teclas del teclado en pantalla). Completar alumno,
   pieza (*Panel plano de calibración*), producto, modo *aprendizaje* y nivel *medio*; en
   *Equipo*, dejar la boquilla, la presión y el abanico como vienen.
4. **El clic del menú no pinta:** mientras el rayo de la mano de la pistola apunta al panel,
   apretar el gatillo pulsa el botón pero **no sale pintura** (en la ventana del profesor,
   "Gatillo: cerrado"). Fuera del panel, el gatillo pinta.
5. **Primera práctica:** tras la cuenta atrás (zonas críticas coloreadas), pintar con pasadas
   horizontales de fuera a fuera. La pintura cae donde apunta el cono; con la pistola
   derecha el abanico es **vertical**; recién pintado brilla (húmedo). Las ayudas de
   distancia, velocidad y ángulo del panel se leen de un vistazo.
6. **Terminar y resultados:** botón **Terminar** del panel (que se ha apartado a un lado). En
   pocos segundos: nota, apartados, tres consejos y el **mapa de espesor sobre la pieza**,
   alternando con el acabado (botones **Acabado** / **Espesor**). Comprobar que el informe se
   ha guardado: en la ventana del profesor, el detalle del intento dice la ruta.
7. **Ventana del profesor** en el monitor del PC durante la práctica: vista en directo,
   métricas y gráfica de distancia, sin que bajen los FPS de las gafas. F2 la oculta.
8. **Rendimiento en el PC:** con el monitor (F3) o las líneas `[rendimiento]`, unos 90 FPS
   (frame < 11,1 ms) también mientras se pinta.
9. **Medidas de la pistola:** una pasada de 1 m contando 2 s debe dar unos 0,5 m/s en el
   panel; con la boquilla a un palmo, unos 20 cm. Girar la pistola 90° sobre su eje: la
   franja pintada pasa a ser estrecha (abanico tumbado).
10. **Modo examen:** sin zonas coloreadas, sin indicadores, sin cono y sin las guías del
    tutorial (anillo, bola, línea).
10 bis. **Tutorial:** en la pantalla del alumno, botón **Tutorial**; hacer los cuatro pasos
    (ver el apartado *Tutorial* de abajo).
11. **APK en las Pico (standalone):** generar e instalar el APK (`docs/instalacion-mac.md`) y
    repetir los pasos 1–6 en las gafas sin cable: 72 Hz, foveado activo, la pintura va
    fluida (mapa de 512 × 512) y no aparece la ventana del profesor.
12. Con todo lo anterior funcionando, el resto de apartados de abajo: aspecto visual de la
    pintura, valores técnicos con una pistola real y si las notas coinciden con el criterio
    de Fede.

## Esqueleto del proyecto

- [ ] **PC Windows + Pico 4 Enterprise por cable:** al ejecutar el proyecto con las gafas
  conectadas (SteamVR o Pico Business Streaming activo), la consola debe mostrar
  `[principal] Gafas detectadas (OpenXR): modo VR.`
  Sin gafas debe mostrar `[principal] Sin gafas: modo escritorio.` y seguir funcionando.

## Piezas, caballete y menús (pieces/, ui/, GestorSesion)

Están en la escena principal: el panel de menú lleva un rayo en cada mando.

- [ ] **Legibilidad del panel de menú** a la distancia normal de trabajo (≈ 1–1,5 m): textos
  pequeños (rótulos en mayúsculas), números de las métricas y teclado en pantalla. Si cuesta
  leer, apuntar qué texto y a qué distancia.
- [ ] **Rayo del mando:** se ve al apuntar al panel, el punto amarillo cae donde se espera y el
  gatillo pulsa los botones (también los pequeños: − / + de la altura, teclas del teclado).
  Apuntar qué botón del mando se ha usado (se esperan `trigger_click` o `select_button`).
- [ ] **Clic del menú y pistola:** con el rayo de la mano de la pistola sobre el panel, el gatillo
  no pinta; con el de la mano libre, el menú funciona igual. Decir si resulta natural o si
  es mejor que solo la mano libre maneje el menú.
- [ ] **Posición del panel:** en el menú, a la izquierda de la pieza sin taparla; mientras se
  pinta, apartado y más pequeño, sin estorbar a la pistola. Si molesta, decir hacia dónde moverlo.
- [ ] **Altura del caballete:** los botones − / + suben y bajan la pieza de forma cómoda;
  el rango 0,8–1,7 m es suficiente.
- [ ] **Aspecto de las tres piezas:** pestañas, radio de plegado, nervio y remaches se ven
  creíbles; el carenado tiene una curvatura razonable.
- [ ] **Ayudas del modo aprendizaje:** zonas críticas en color durante la cuenta atrás y solo el
  contorno mientras se pinta (se ven, pero no estorban); indicadores de distancia, velocidad y
  ángulo legibles de un vistazo. En modo examen no debe aparecer nada de esto (ni el cono).
- [ ] **Resultados:** el mapa de espesor sobre la pieza se distingue bien y alterna con el acabado
  cada 4 s; los botones Acabado / Espesor lo fijan. Si la nota se ha limitado por una zona
  crítica sin cubrir, el motivo sale bajo la nota.
- [ ] **PC con gafas por cable:** la ventana del profesor aparece en el monitor (en una segunda
  pantalla si la hay), muestra la vista en directo y las métricas, y no baja la fluidez en las
  gafas. F2 la oculta y la vuelve a mostrar.
- [ ] **APK en las Pico (standalone):** el menú va fluido (el panel se redibuja en cada frame) y no
  hay tirón al empezar la cuenta atrás (se dibuja la imagen de zonas críticas). No debe aparecer
  la ventana del profesor.

## Cabina, calidad y exportación

La cabina ya está en la escena principal. Esto se comprueba con las gafas:

- [ ] **APK en las Pico (Mac):** `export/preparar_mac.sh`, `export/exportar_android.sh` y
  `export/instalar_apk.sh` funcionan siguiendo `docs/instalacion-mac.md` (en el entorno
  de Claude no se pudo instalar el SDK de Android, así que la generación del APK no se
  ha probado de principio a fin). Anotar cualquier paso de la guía que no coincida con
  lo que se ve en pantalla.
- [ ] **El APK arranca en las Pico** y no se cierra solo. Con
  `adb logcat -s godot` deben salir `[calidad] Preset 'Pico standalone' aplicado.` y
  `[principal] Gafas detectadas (OpenXR): modo VR.`
- [ ] **72 Hz en las Pico:** en el registro debe salir `[calidad] Frecuencia de las gafas: 72 Hz.`
  y `[calidad] Física a 72 Hz (frecuencia de las gafas).` Si sale `No se puede pedir 72 Hz…`,
  copiar la lista de frecuencias que ofrece.
- [ ] **Foveado en las Pico:** comprobar que **no** sale `Estas gafas no admiten
  renderizado foveado desde el simulador.` Si sale, el foveado no está activo.
- [x] **El APK arranca en VR** (primera prueba, 5 nov 2026): runtime *Pico(XRT) 3.0.1*,
  OpenXR 1.0, Vulkan Forward Mobile, Adreno 650, 72 Hz. Hicieron falta tres ajustes en
  `project.godot`, sección `[xr]` (motivos en `docs/dependencias.md`; `tests/test_calidad.gd`
  avisa si se pierden):
  - `openxr/foveation_eye_tracked=false` (sin él, el runtime se caía al arrancar);
  - `openxr/foveation_with_subsampled_images=false` (sin él, imagen deformada e ilegible);
  - `openxr/target_api_version="1.0.0"` (con OpenXR 1.1, mandos sin señal y la pistola en el
    suelo).
- [x] **Rendimiento en el menú con escala 0,8:** 72 FPS, GPU 4,5 ms (5 nov 2026). Por eso se
  ha subido `escala_resolucion` a **1,0** en `data/calidad/pico_standalone.tres`.
- [x] **Error multivista en cada frame** (salía en la primera prueba: `Layers of our texture
  doesn't match view count for this framebuffer`…). **Arreglado** al apagar el foveado con
  imágenes submuestreadas (`openxr/foveation_with_subsampled_images=false` en
  `project.godot`): ya no sale en las gafas (comprobado por Fede, noviembre 2026). Por eso se
  ha **quitado el diagnóstico automático** (`core/calidad/diagnostico_multivista.gd` y su
  ajuste `diagnostico_multivista` de los presets). Se conserva el **registro de errores
  repetidos** (abajo) y un test que vigila que ningún SubViewport se dibuje con la vista de
  las gafas (`tests/test_vistas_gafas.gd`). Si algún día vuelve a salir, el registro lo
  escribe una vez y lo calla en las Pico; copiar la línea `[registro] Error repetido …`.
- [ ] **Registro limpio:** con el error anterior presente o no, en `adb logcat -s godot` no
  debe haber cientos de líneas por segundo; un error que se repite sale como mucho unas pocas
  veces, con una línea `[registro] Error repetido en cada frame …`, y luego una vez cada 30 s.
- [ ] **Líneas `[rendimiento]` también pintando:** cada 5 s, con `fase: menu`,
  `fase: cuenta_atras`, `fase: pintando` y `fase: resultados`. Copiar 3 o 4 de cada fase.
- [ ] **Rendimiento en las Pico (tras los recortes):** la primera prueba dio **24 FPS en el
  menú** (GPU 35,5 ms). Se han recortado luces, sonda de reflejos, materiales de la cabina y
  resolución (`docs/rendimiento.md`, *Pico: lo que se ha recortado*). Comprobar:
  - [ ] En el menú, las líneas `[rendimiento]` (cada 5 s) dan **FPS cercanos a 72** y
    **GPU por debajo de ~11 ms** (margen sobre 13,9 ms). Copiar 3 o 4 líneas seguidas.
  - [ ] Lo mismo **pintando** el panel plano y la sección de fuselaje.
  - [ ] Al arrancar sale `[calidad] Resolución de render: … × … por ojo (escala 1.00).`
    Copiar la línea (dice qué resolución recomiendan las gafas).
  - [ ] **Con escala 1,0** (subida tras la primera prueba): FPS y GPU en el menú y pintando.
  - [ ] **Si sobra margen** (GPU < 10 ms): probar `sonda_reflejos_activada = true` en
    `data/calidad/pico_standalone.tres` (volver a generar el APK) y apuntar los FPS.
  - [ ] **Si no llega a 72:** `escala_resolucion = 0.9` o `0.8`; si aún no, `msaa_3d = 0`.
  - [ ] **Aspecto con una sola luz:** la cabina no queda ni muy oscura ni plana; la pieza se
    ve bien iluminada de frente y la pintura tiene brillo. Si la luz es floja o fuerte, se
    ajusta `light_energy` de `LuzSimple` en `booth/cabina.tscn` (ahora 1).
  - [ ] **Nitidez con escala 1,0:** los textos del menú y del teclado se leen bien (con 0,8
    había que comprobarlo; con 1,0 deberían verse mejor).
- [ ] **Teclado en las Pico:** al tocar el campo del nombre **no** se abre el teclado de
  Android/Pico (en la primera prueba tapaba la escena y bloqueaba el simulador). Se escribe
  con el teclado del simulador, con el rayo del mando.
- [ ] **Sin aviso de `hand_tracking`:** en `adb logcat -s godot` ya no sale
  `Property not found: 'xr/openxr/extensions/hand_tracking'`.
- [ ] **PC + Pico por cable:** con `SimuladorPinturaVR.console.exe` (ver
  `docs/instalacion-pc.md`), deben salir `[calidad] Preset 'PC alta' aplicado.` y
  `[calidad] Frecuencia de las gafas: 90 Hz.` (o el aviso con las frecuencias que ofrece
  el streaming: es normal que por streaming la frecuencia la fije el programa de Pico).
- [ ] **Monitor de rendimiento en el PC:** sale arriba a la derecha de la ventana del
  escritorio y F3 lo oculta/muestra. Mirar también si se ve **dentro de las gafas** pegado a
  la vista (Godot no garantiza cómo se ven los elementos 2D en RV); si molesta, apuntarlo.
- [ ] **Aspecto de la cabina** en las gafas (escala, altura del techo, luz, rejilla del
  suelo sin parpadeos ni "moiré" al mover la cabeza).
- [ ] **Reflejos** de los paneles de luz en la pieza brillante.
- [ ] **Iluminación horneada:** tras hornear (ver `booth/README.md`), la cabina se ve
  igual o mejor y el rendimiento en las Pico sube.

## Rig de VR y pistola (xr/ y gun/)

Se prueba en la escena principal. Para guardar la telemetría en un CSV hay además un banco
de prueba: `xr/demo/demo_rig_pistola.tscn` (F6 con las gafas conectadas; la tecla **G** del
teclado del PC guarda el CSV y la consola dice dónde).

- [ ] **Arranque en VR:** la consola muestra `[xr] Modo VR: pistola en la mano derecha.` y
  `[calidad] Física a 72 Hz` (o 90 Hz, según la frecuencia de las gafas). Se ve la escena en las gafas
  y la altura del suelo es correcta.
- [ ] **Seguimiento:** la cabeza y los dos mandos se mueven sin retraso. En la mano libre se ve
  una bolita azul.
- [ ] **Postura de la pistola en la mano:** la boquilla apunta hacia donde apunta el mando y la
  empuñadura queda más o menos en la mano. Si no, decir cuánto hay que girarla/moverla
  (se corrige en `xr/rig.tscn`, nodo `AnclajeHerramienta`).
- [ ] **Gatillo analógico:** con el gatillo suelto no sale nada; hasta el 35 % del recorrido,
  solo "aire" (el cono se ve un poco más fuerte pero el caudal es 0 en el CSV); a fondo, caudal máximo.
  Comprobar que el gatillo del Pico llega a "a fondo" (columna `apertura_gatillo` = 1 en el CSV).
- [ ] **Botones:** en la mano de la pistola A/B cierran/abren el caudal; en la otra mano X abre el
  menú de mano (allí está el abanico) e Y apaga/enciende el cono. Ver `docs/controles.md`.
- [ ] **Abanico:** con la pistola derecha el abanico (y el cono) es vertical; al girar la muñeca
  90° pasa a horizontal y la franja pintada cambia con él.
- [ ] **Vibración:** el mando vibra al apretar el gatillo, más cuanto más se aprieta. Decir si la
  intensidad es cómoda (se cambia en `data/ajustes_pistola/por_defecto.tres`,
  `amplitud_vibracion_maxima`) y si se nota "a tirones".
- [ ] **Cono:** se ve igual en los dos ojos, llega hasta la pieza y no molesta.
- [ ] **Mano izquierda:** en Ajustes (portada o menú de pausa), *Izquierda*. La pistola pasa a la
  mano izquierda y los botones se espejan (la pausa sigue en el mando izquierdo).
- [ ] **Velocidad:** hacer una pasada de 1 m contando 2 segundos y guardar con G (banco de
  prueba). En el CSV, la columna `rapidez_m_s` durante la pasada debería rondar 0,5.
- [ ] **Distancia:** con la boquilla a un palmo (unos 20 cm) de la pieza, `distancia_superficie_m`
  (o el indicador del panel) debería rondar 0,20.
- [ ] **Desconexión:** desconectar las gafas con la escena en marcha: debe pasar a modo
  escritorio sin cerrarse, y el ratón debe manejar el menú.
- [ ] **Recentrar:** al recentrar la vista desde el menú de las gafas, la escena se recoloca.
- [ ] **APK Android (Pico standalone):** los puntos anteriores, también sin cable.

## Sistema de pintura (paint/)

En el Mac y en un Vulkan por software ya se ha comprobado que funciona en Forward+ y en
Mobile, y en la escena principal en escritorio; falta en el hardware real. Para probar solo la
pintura hay además un banco de prueba: `paint/demo/demo_pintura.tscn` (ver `paint/README.md`).

- [ ] **PC Windows (RTX 5070):** pintar en la escena principal y comprobar que va fluido. En la
  demo de pintura, la línea de arriba debe poner **GPU** (no "CPU (lento)"). Apuntar los
  errores de la pestaña Salida si los hay.
- [ ] **Pico standalone (APK, renderer Mobile):** comprobar que la pieza se pinta (motor de GPU
  con mapa de 512 × 512) y que la tasa de frames se mantiene. Si va justo, bajar
  `resolucion_mapa_pintura_max` en `data/calidad/pico_standalone.tres` o
  `frecuencia_acabado_hz` en `data/ajustes_pintura/por_defecto.tres`.
- [ ] **Aspecto con las gafas puestas** (ajustes visuales de `data/ajustes_pintura/por_defecto.tres`):
  - ¿Se distingue bien el metal desnudo, la película fina (mate, con poros) y la correcta?
  - ¿El brillo húmedo y el tiempo que tarda en apagarse (`tiempo_oreo_s` de cada producto en `data/productos/`) se parecen a la realidad?
  - ¿La piel de naranja y el relieve de las pasadas (`exageracion_relieve`,
    `piel_naranja_*`) se ven a la distancia de trabajo sin parecer exagerados?
  - ¿Los descuelgues tienen un tamaño creíble (`metros_por_micra_exceso`,
    `longitud_maxima_descuelgue_m`)?
  - ¿El borde del abanico real es nítido o difuso (`suavizado_borde_abanico`)?
- [ ] **Valores técnicos:** con una pistola real, comparar el espesor de una pasada a
  15 cm y 0,45 m/s (unas 47 µm húmedas en la demo) y el ancho de la banda pintada con lo
  que da el simulador. Ajustar `caudal_maximo_ml_min`, `anchura_abanico_m` y
  `sigma_relativa_abanico` en `data/pistolas/` si no coincide.
- [ ] **Regulador de abanico:** en el menú de mano cerrar el abanico: la franja pintada se estrecha y
  carga más pintura (el modelo usa el abanico real de la pistola, con su giro y su regulador).

## Evaluación (evaluation/)

La lógica está probada con datos fabricados y con prácticas pintadas con el ratón en la
escena principal. Falta comprobarla con prácticas de verdad, con las gafas:

- [ ] **Solape:** pintar el panel en zigzag con un solape "a ojo" del 50 % y comprobar que
  el informe da un solape medio parecido. Se calcula con la franja real del abanico (su giro
  y su regulador); si el alumno gira la pistola 90°, el solape baja, como en la realidad.
- [ ] **Pasadas:** con el pulso real de la mano, comprobar que el número de pasadas del
  informe coincide con las que se han dado.
- [ ] **Causas de defectos:** provocar un descuelgue parándose 1–2 s cerca de la pieza y
  comprobar que el informe dice "te paraste … s a … cm" en la zona correcta.
- [ ] **Zonas de las piezas:** en el panel con pestañas, que los defectos de pestañas, nervio
  y remaches salgan en su zona y que el tope de nota por zona crítica sin cubrir sea justo.
- [ ] **Nota:** que Fede valore si las notas de varias prácticas (buena, regular, mala)
  coinciden con su criterio, y ajustar pesos en `data/evaluacion/por_defecto.tres` y en las
  zonas de `data/piezas/` si no.
- [ ] **Tiempo de cálculo** en las Pico (APK): la evaluación usa un mapa de hasta 256 × 256 y
  en el PC tarda menos de medio segundo; medir cuánto tarda en las gafas (pantalla
  "Evaluando…" entre Terminar y los resultados).

## Sonido (audio/)

Los volúmenes y el comportamiento están en `data/audio/por_defecto.tres` (ver
`audio/README.md`). En el Mac se pueden escuchar con `audio/demo/demo_audio.tscn`, pero el
sonido 3D y el realismo solo se pueden juzgar con las gafas puestas.

- [ ] **Sonido 3D en la boquilla:** con los ojos cerrados, mover la pistola a la izquierda, a
  la derecha y alejarla: el siseo sale de donde está la boquilla y baja al alejarla. Probar
  con el audio de las Pico (cable y APK) y, si se usan, con auriculares.
- [ ] **Gatillo:** apretar muy despacio: primero solo aire (ahora hasta el 35 % del recorrido),
  y al seguir apretando el sonido cambia al salir pintura. ¿Se parece al de una pistola HVLP real? Si el tramo de solo aire
  es más largo o más corto en la pistola real, ajustar `umbral_apertura_pintura`
  (`data/ajustes_pistola/`) y `apertura_aire_pleno` (`data/audio/`).
- [ ] **Caudal:** con los botones del regulador de caudal, la pintura suena más o menos fuerte.
- [ ] **Golpe de la aguja** al empezar a salir pintura: ¿se nota y es creíble? (0 en
  `volumen_golpe_aguja` lo quita).
- [ ] **Compresor:** arranca al abrir el simulador, se para a los ~25 s y vuelve a arrancar
  tras gastar aire un rato. ¿Molesta o da realismo? (`compresor_ciclico`, `volumen_compresor`).
- [ ] **Extracción:** se oye de fondo sin tapar la pistola (`volumen_extraccion`).
- [ ] **Clics del menú:** suenan al pulsar con el rayo; los botones de la ventana del profesor
  no se oyen en las gafas.
- [ ] **Volúmenes en conjunto:** cómodos durante una práctica entera; apuntar los que se cambien.
- [ ] **Arranque en el APK:** los sonidos tardan menos de un segundo en estar listos y la
  imagen no se congela al abrir (se generan en otro hilo).

## Tutorial (tutorial/)

Probado en modo escritorio (tests con el ratón en la escena principal: la línea se pega a la
pieza, el anillo sigue a la pistola, dos pasadas rectas superan el paso 2 y la práctica se
evalúa sola). Con gafas falta todo lo que depende de la vista y de la mano:

- [ ] **Anillo de distancia:** se ve bien sobre la chapa (también pintada y con el cono
  delante), el color cambia en el momento justo al acercarse y alejarse, y el texto (cm,
  ALÉJATE / ACÉRCATE / ENDEREZA) se lee sin forzar la vista. Si es pequeño o tapa la pintura,
  decir cuánto (ahora: anillo de 3 cm de radio, letra de unos 2,5 cm).
- [ ] **Bola de ritmo:** va a la **velocidad correcta calculada** con el equipo (con la pistola de serie:
  0,60 m/s con la imprimación epoxi del panel plano, 0,37 m/s con el esmalte; ya no es 0,45 m/s fijo).
  Con la mano real, seguirla es natural, la capa sale con el espesor pedido (comprobar el espesor
  medio en resultados) y el panel dice «buena 0,60 m/s». Fede: ¿es un ritmo cómodo para enseñar?
- [ ] **Cambiar el equipo con las gafas puestas:** en el menú de mano, subir la boquilla (1,3 → 1,5 mm),
  bajar el pomo de caudal o cerrar el abanico: la bola cambia de velocidad al momento (más caudal o
  abanico más estrecho → más rápida; más presión → más lenta) y el panel («buena …») también.
- [ ] **Niveles:** hacer el tutorial entero (siempre Fácil) y una práctica en Medio siguiendo la bola:
  deben dar 7 o más. Una práctica «a ojo» de alguien que empieza, un 5–6 en Fácil. Si no, apuntar
  la nota y los parciales para ajustar `data/dificultad/`.
- [ ] **Línea de la siguiente pasada:** se ve sobre la chapa sin parpadear, en el carenado sigue
  la curva, y la separación entre líneas da de verdad el 50 % de solape a ojo de Fede.
  Fede: ¿la primera pasada debe apuntar al borde de arriba (ahora) o con el abanico entero
  dentro? (`fraccion_abanico_primera_pasada`).
- [ ] **Paso 1:** 3 s quieto a 10–15 cm con la mano real: ¿demasiado fácil o difícil? Que un
  temblor normal no reinicie la cuenta (margen de 0,3 s).
- [ ] **Paso 2:** con el pulso real, una pasada que Fede considera buena sale como buena. Si no,
  apuntar el motivo que da el panel y la cifra (variación de velocidad, desviación de la
  recta, inclinación) para ajustar los umbrales.
- [ ] **Paso 3:** bajar a la línea con el gatillo suelto y volver resulta natural; el solape
  que dice el panel coincide con lo que se ve pintado.
- [ ] **Paso 4:** los mínimos (nota 5 y como mucho un 10 % sin cubrir) separan bien a quien ya
  sabe pintar una pieza de quien no. Si no se supera, la pantalla dice qué ha fallado, con su valor
  y dónde repasar («Sin cubrir: 12 % (máximo 10 %). Repasa el borde de abajo»): comprobar que el
  «borde de arriba / de abajo» coincide con lo que ve el alumno en la pieza.
- [ ] **Panel mientras se pinta:** el aviso ("Demasiado lenta…") y la barra de avance se leen
  con el panel apartado y pequeño. Si no, decir si es mejor acercarlo o agrandar el texto.
- [ ] **Rendimiento:** con las guías encendidas siguen los 90 FPS en el PC y 72 en el APK.

## Rendimiento y robustez (docs/rendimiento.md)

- [ ] **Tirones:** una clase entera (varios alumnos) con F3 y la ventana del profesor
  («Rendimiento: …»). Apuntar cada línea `[rendimiento] Tirón …` de la consola. Se espera
  ninguno grande al empezar ni al terminar la práctica (el horneado de la pieza y la lectura
  del mapa ya no van en el hilo principal). Si sale alguno «durante: pintando (… pintura:
  preparar pieza …)», anotar sus ms: es lo que queda (crear las texturas y shaders de la
  pintura en la tarjeta), sobre todo con el alerón y el fuselaje (mapa de 2048) y en las Pico.
- [ ] **Cuenta atrás:** elegir la pieza y pulsar Empezar enseguida. Si la pieza aún se está
  preparando, la cuenta atrás se queda en «…» con «Preparando la pieza…» sin congelar la
  imagen, y empieza sola al acabar.
- [ ] **Quitarse las gafas pintando:** se abre el menú de pausa y el reloj se para; al ponérselas,
  *Continuar* y la pistola no pinta hasta soltar el gatillo (detalle en el apartado de
  noviembre, paso 3).
- [ ] **Mando de la pistola sin batería o tapado:** pausa a los 0,5 s y vuelve al recuperarlo.
- [ ] **Desenchufar el cable a mitad:** pasa a ratón con la práctica en pausa; al volver a
  enchufar, ¿vuelve a modo VR? (depende del programa de streaming).
- [ ] **Cerrar el simulador de golpe** (matar el proceso o quitar la batería de la Pico) a
  mitad de una práctica: al abrirlo, ofrece recuperar y la pieza queda como estaba.
- [ ] **F10 y botones del profesor** con las gafas puestas.
- [ ] **Siguiente alumno** con el nombre escrito desde la ventana del profesor.

## Reflejos del barniz (booth/ y paint/)

Capturas de cómo debe verse: `capturas/reflejos-barniz-antes.png` (antes),
`capturas/reflejos-barniz-pc.png` (PC) y `capturas/reflejos-barniz-pico.png` (Pico, aproximado).

- [ ] Pintar entero un panel con acabado y mirarlo de frente y de lado: se ven reflejadas las
  luminarias verticales de la puerta y de los laterales, deformadas por la piel de naranja.
- [ ] Las luminarias no deslumbran ni hacen que la cabina parezca irreal. Si molestan, bajar
  `energia_luminarias` en `data/cabina/por_defecto.tres` (ahora 12) y volver a generar la
  panorámica (`booth/README.md`, «Cambiar la cabina»).
- [ ] En el APK (Pico) el barniz **no refleja la cabina** (recorte de rendimiento): solo el
  brillo de la luz direccional. Ver el apartado *Cabina de Blender* (más abajo) para probar los
  reflejos de la panorámica.

## Cabina de Blender con la luz horneada (12 nov 2026) — probar en este orden

La cabina provisional (cajas generadas por código) se ha cambiado por una modelada en Blender, de
tiro descendente, con la luz horneada con Cycles y dibujada sin sombreado (`booth/README.md`).
Cómo debe verse: `capturas/cabina-alumno.png`, `cabina-puerta.png`, `cabina-lateral.png` y
`cabina-techo.png` (renders de Blender; en las gafas, sin el ruido fino del render).

**En el PC (calidad alta):**

- [ ] **Aspecto:** ¿parece una cabina de taller y no un decorado? Paredes, juntas, rejilla del
  foso, filtro del techo, puertas con su marco verde azulado, panel de mandos y manómetro.
  Anotar lo que chirríe (colores, proporciones, algo que falte o sobre).
- [ ] **Brillo:** ni oscura ni quemada. Si no, cambiar `exposicion_media_atlas` (ahora 0,25) en
  `data/cabina/por_defecto.tres` y volver a generar.
- [ ] **Rejilla del foso:** de pie y mirando al suelo, ¿se ve nítida o "baila" (moiré)?
- [ ] **Escala:** puertas (2,4 m la doble, 2,05 m la de personal) y panel de mandos a una altura
  normal respecto a los ojos.
- [ ] **Reflejos:** pintar un panel con acabado brillante o barniz y mirarlo de frente y de lado:
  se ven las luminarias de los chaflanes y las de los lados de la puerta, deformadas por la piel
  de naranja. Las luminarias del reflejo deben estar donde están las de verdad (si salen giradas
  o en espejo, avisar: es la orientación de la panorámica).
- [ ] **Luz de la pieza:** la pieza y la pistola siguen igual de iluminadas que antes (los 6
  focos ahora salen de las luminarias de los chaflanes).
- [ ] **Portada:** la bruma de pulverizado ahora **baja** hacia la rejilla (el aire va de arriba
  abajo) y los haces de luz cuelgan de las luminarias de los chaflanes. ¿Se ve bien?

**En las Pico (APK):**

- [ ] **FPS** en el menú y pintando con la cabina nueva (antes: 77 mallas en el menú; ahora 19,
  la cabina es una sola malla de ~2.200 triángulos sin sombreado, debería costar menos). Anotar
  las líneas `[rendimiento]` de `adb logcat`.
- [ ] **Reflejos de la panorámica:** poner `reflejos_panoramica = true` en
  `data/calidad/pico_standalone.tres`, instalar y medir pintando. Si no baja de 72 FPS,
  dejarlo así (el barniz reflejará las luminarias también en las Pico); si baja, volver a
  `false` y anotar cuánto bajaba.
- [ ] **Luz simple:** ahora que la cabina no depende de ella, se puede ajustar solo para que la
  pieza se vea bien (energía en `booth/cabina.tscn`, nodo `LuzSimple`, ahora 1).

## Productos y pistolas de hojas técnicas (9 nov 2026)

Valores nuevos de `data/productos/` y `data/pistolas/` (ver `docs/docente/valores-pendientes-validar.md`).
Los tests (`tests/calibracion/`) dan por buenos el caudal de 135 ml/min y el abanico de 18 cm a 15 cm;
solo se pueden validar con una pistola real y las gafas puestas.

- [ ] **Paso «Producto» con 3 opciones** (panel plano, carenado, remachado y alerón): los botones
  caben en el panel 3D, sin cortarse ni solaparse con el pie.
- [ ] **Espesor por mano:** con cada producto, la boquilla de su ficha (la de la tabla de
  calibración del documento docente) y pasadas de 0,40–0,51 m/s a 12,5 cm con 50 % de solape, el
  espesor medio de la pantalla de resultados es el de la ficha (± 10 %).
- [ ] **¿0,40–0,51 m/s se siente natural?** Si el alumno prefiere ir más despacio o más deprisa,
  ajustar `caudal_maximo_ml_min` o `anchura_abanico_m` (PI-03, PI-05). Con una pistola real:
  una pasada a 12,5 cm y 0,45 m/s sobre chapa debería dar unos 49 µm húmedos en la línea central.
- [ ] **Aparejo** se dibuja brillante aunque la hoja dice satinado/mate (el simulador pinta por tipo
  `acabado`): ¿molesta? Si sí, hace falta un campo de aspecto por producto (código).
- [ ] **Boquilla recomendada de cada producto** en la pantalla de equipo (wash 1,5; epoxi 1,2; aparejo
  1,4; base 1,4; barniz 1,3; monocapa 1,4): los botones de las adecuadas salen como tales.

## Distancia óptima 10–15 cm (15 nov 2026)

La distancia óptima pasó de 15–20 a **10–15 cm** y la aceptable de 12–25 a **8–20 cm** (libro de pintura, ud. 3,
pp. 91–92; ud. 13, p. 379). Para que la velocidad correcta siga en 0,3–0,6 m/s se bajó el caudal de la pistola
de serie de 200 a 135 ml/min (y el de la económica de 170 a 115). Solo se puede juzgar con las gafas y, mejor,
con una pistola real:

- [ ] **¿10–15 cm se ve y se siente bien?** A 12,5 cm el abanico mide unos 15 cm y la franja entre pasadas 7,5 cm:
  ¿se aprecian las pasadas y se ve bien la pieza con la pistola tan cerca? El anillo y el texto de distancia
  (ACÉRCATE / ALÉJATE) se calcularon para 15–20 cm: ¿tapan la pintura ahora?
- [ ] **Brazo y muñeca a 12,5 cm:** ¿es cómodo mantener el rango de 5 cm (10–15) con el pulso real? Si resulta
  demasiado estrecho, ensanchar `distancia_optima_*` en `data/evaluacion/` y `data/dificultad/`.
- [ ] **Espesor por pasada a 12,5 cm:** con 135 ml/min, una pasada a 12,5 cm y 0,45 m/s da unos 49 µm húmedos en
  la línea central. Compararlo con una pistola real (ver también PI-03 en `valores-pendientes-validar.md`).
- [ ] **Notas del alumno que se acerca mucho:** a 8–9 cm el simulador ya considera la distancia mala y el
  descuelgue llega antes (el abanico es más estrecho y llega más pintura). ¿Es lo que ocurre en la pieza real?
- [ ] Comprobar con alumnos reales si Medio y Fácil se sienten distintos; si no, volver a separar los tres niveles.

## Vasos medidores por proporción y «Repetir con la misma mezcla» (25 nov 2026) — probar en este orden

1. **Números del vaso**: con el vaso en su sitio de la mesa (de pie donde se trabaja, ~78 cm), ¿se leen de un vistazo los números de tanda (ámbar,
   1,05 cm) y la proporción en grande? (Mínimo calculado: 0,75°.)
2. **Rayas de diluyente sin números**: ¿se cuentan bien (corta en los 5 %, larga en los 10 %)? En la tanda 1 están a ~1–1,6 mm: ¿se distinguen? En el 2:1,
   el 4:1 y el 5:1 las reglas van en 2–3 columnas: ¿se entiende qué regla es de cada tanda?
3. **El nivel a través del vaso**: con pintura clara y oscura (cambia `color_liquido` en `data/rutina/por_defecto.tres` para probar una clara), ¿se ve
   hasta dónde llega el líquido a través de las líneas? ¿Las líneas (blancas con borde oscuro) se ven sobre cualquier color?
4. **Llenar hasta la marca**: ¿es cómodo echar hasta una línea o una raya? ¿Los vasos (Ø ~8 cm, 14,5–18,5 cm) resultan creíbles y manejables?
5. **Rendimiento**: 72 FPS en la mesa con el vaso 4:1 y vertiendo en Fácil.
6. **Repetir con la misma mezcla**: termina un intento preparado en la mesa y pulsa «Repetir con la misma mezcla»: la pieza sale limpia, la barra de
   nivel de la pistola a tope y la misma viscosidad. Repite **sin haber purgado** la pistola: tiene que salir el aviso «No purgaste la pistola: esta vez
   te la damos limpia…» y dejarte repetir. «Rehacer la mezcla» vuelve a la mesa vacía. Con el rayo, que los dos botones se pulsan bien.
