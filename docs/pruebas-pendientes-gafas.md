# Pruebas pendientes con gafas

Cosas que no se pueden comprobar en el Mac ni con tests automáticos. Cuando Fede las
pruebe, que apunte el resultado (y los errores de consola si los hay).

## Esqueleto del proyecto

- [ ] **PC Windows + Pico 4 Enterprise por cable:** al ejecutar el proyecto con las gafas
  conectadas (SteamVR o Pico Business Streaming activo), la consola debe mostrar
  `[principal] Gafas detectadas (OpenXR): modo VR.`
  Sin gafas debe mostrar `[principal] Sin gafas: modo escritorio.` y seguir funcionando.
  (Todavía no se ve nada en las gafas: falta el rig de xr/.)

## Piezas, caballete y menús (pieces/, ui/, GestorSesion)

Se podrán probar con gafas cuando la escena principal monte el rig de xr/ junto con
`pieces/puesto_pieza.tscn` y `ui/interfaz_sesion.tscn` (con un `PunteroMando` en un mando).

- [ ] **Legibilidad del panel de menú** a la distancia normal de trabajo (≈ 1–1,5 m): textos
  pequeños (rótulos en mayúsculas), números de las métricas y teclado en pantalla. Si cuesta
  leer, apuntar qué texto y a qué distancia.
- [ ] **Rayo del mando:** se ve al apuntar al panel, el punto amarillo cae donde se espera y el
  gatillo pulsa los botones (también los pequeños: − / + de la altura, teclas del teclado).
  Apuntar qué botón del mando se ha usado (se esperan `trigger_click` o `select_button`).
- [ ] **Posición del panel:** en el menú, a la izquierda de la pieza sin taparla; mientras se
  pinta, apartado y más pequeño, sin estorbar a la pistola. Si molesta, decir hacia dónde moverlo.
- [ ] **Altura del caballete:** los botones − / + suben y bajan la pieza de forma cómoda;
  el rango 0,8–1,7 m es suficiente.
- [ ] **Aspecto de las tres piezas:** pestañas, radio de plegado, nervio y remaches se ven
  creíbles; el carenado tiene una curvatura razonable.
- [ ] **Ayudas del modo aprendizaje:** zonas críticas en color durante la cuenta atrás y solo el
  contorno mientras se pinta (se ven, pero no estorban); indicadores de distancia, velocidad y
  ángulo legibles de un vistazo. En modo examen no debe aparecer nada de esto.
- [ ] **Resultados:** el mapa de espesor sobre la pieza se distingue bien y alterna con el acabado
  cada 4 s; los botones Acabado / Espesor lo fijan.
- [ ] **PC con gafas por cable:** la ventana del profesor aparece en el monitor (en una segunda
  pantalla si la hay), muestra la vista en directo y las métricas, y no baja la fluidez en las
  gafas. F2 la oculta y la vuelve a mostrar.
- [ ] **APK en las Pico (standalone):** el menú va fluido (el panel se redibuja en cada frame) y no
  hay tirón al empezar la cuenta atrás (se dibuja la imagen de zonas críticas). No debe aparecer
  la ventana del profesor.
