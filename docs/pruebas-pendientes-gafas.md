# Pruebas pendientes con gafas

Cosas que no se pueden comprobar en el Mac ni con tests automáticos. Cuando Fede las
pruebe, que apunte el resultado (y los errores de consola si los hay).

## Esqueleto del proyecto

- [ ] **PC Windows + Pico 4 Enterprise por cable:** al ejecutar el proyecto con las gafas
  conectadas (SteamVR o Pico Business Streaming activo), la consola debe mostrar
  `[principal] Gafas detectadas (OpenXR): modo VR.`
  Sin gafas debe mostrar `[principal] Sin gafas: modo escritorio.` y seguir funcionando.
  (Todavía no se ve nada en las gafas: falta el rig de xr/.)

## Evaluación (evaluation/)

La lógica está probada con datos fabricados. Falta comprobarla con prácticas de verdad
(cuando paint/ y gun/ estén conectados):

- [ ] **Solape:** pintar el panel en zigzag con un solape "a ojo" del 50 % y comprobar que
  el informe da un solape medio parecido. El cálculo supone que el abanico va de lado
  respecto a la pasada; si el alumno gira la pistola 90°, el solape saldrá mal.
- [ ] **Pasadas:** con el pulso real de la mano, comprobar que el número de pasadas del
  informe coincide con las que se han dado.
- [ ] **Causas de defectos:** provocar un descuelgue parándose 1–2 s cerca de la pieza y
  comprobar que el informe dice "te paraste … s a … cm" en la zona correcta.
- [ ] **Nota:** que Fede valore si las notas de varias prácticas (buena, regular, mala)
  coinciden con su criterio, y ajustar pesos en `data/` si no.
- [ ] **Tiempo de cálculo** en las Pico (APK): con un mapa de 1024 × 1024 la evaluación
  tarda ~1–2 s en el PC; medir cuánto tarda en las gafas.
