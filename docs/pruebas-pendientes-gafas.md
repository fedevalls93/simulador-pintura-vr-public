# Pruebas pendientes con gafas

Cosas que no se pueden comprobar en el Mac ni con tests automáticos. Cuando Fede las
pruebe, que apunte el resultado (y los errores de consola si los hay).

## Esqueleto del proyecto

- [ ] **PC Windows + Pico 4 Enterprise por cable:** al ejecutar el proyecto con las gafas
  conectadas (SteamVR o Pico Business Streaming activo), la consola debe mostrar
  `[principal] Gafas detectadas (OpenXR): modo VR.`
  Sin gafas debe mostrar `[principal] Sin gafas: modo escritorio.` y seguir funcionando.
  (Todavía no se ve nada en las gafas: falta el rig de xr/.)

## Sistema de pintura (paint/)

Mientras no existan gun/ y pieces/, se prueba con la escena `paint/demo/demo_pintura.tscn`
(ver `paint/README.md`, apartado 5). En el Mac y en un Vulkan por software ya se ha
comprobado que funciona en Forward+ y en Mobile; falta en el hardware real:

- [ ] **PC Windows (RTX 5070):** ejecutar la demo. En la línea de arriba debe poner
  **GPU** (no "CPU (lento)"). Pulsar Espacio (pasadas automáticas) y comprobar que va
  fluido. Apuntar los errores de la pestaña Salida si los hay.
- [ ] **Pico standalone (APK, renderer Mobile):** cuando exista la exportación Android,
  comprobar que la pieza se pinta (motor de GPU con mapa de 512 × 512 para el panel) y
  que la tasa de frames se mantiene. Si va justo, bajar `factor_resolucion_movil` o
  `frecuencia_acabado_hz` en `paint/datos/ajustes_por_defecto.tres`.
- [ ] **Aspecto con las gafas puestas** (ajustes visuales de `paint/datos/ajustes_por_defecto.tres`):
  - ¿Se distingue bien el metal desnudo, la película fina (mate, con poros) y la correcta?
  - ¿El brillo húmedo y el tiempo que tarda en apagarse (`tiempo_oreo_*`) se parecen a la realidad?
  - ¿La piel de naranja y el relieve de las pasadas (`exageracion_relieve`,
    `piel_naranja_*`) se ven a la distancia de trabajo sin parecer exagerados?
  - ¿Los descuelgues tienen un tamaño creíble (`metros_por_micra_exceso`,
    `longitud_maxima_descuelgue_m`)?
  - ¿El borde del abanico real es nítido o difuso (`suavizado_borde_abanico`)?
- [ ] **Valores técnicos:** con una pistola real, comparar el espesor de una pasada a
  15 cm y 0,45 m/s (unas 47 µm húmedas en la demo) y el ancho de la banda pintada con lo
  que da el simulador. Ajustar `caudal_maximo_ml_min`, `anchura_abanico_m` y
  `sigma_relativa_abanico` en `data/pistolas/` si no coincide.
- [ ] **Orientación del abanico:** la telemetría aún no trae el giro de la pistola; el
  abanico se supone vertical. Comprobar con la pistola real de gun/ cuando exista.
