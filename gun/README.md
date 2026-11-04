# gun/ — pistola aerográfica

**Responsabilidad:** modelo y comportamiento de la pistola: lee la entrada (vía xr/),
calcula el caudal según la ficha (`FichaPistola`) y la apertura del gatillo, lanza
**un único rayo por el eje** para saber distancia y ángulo respecto a la pieza, y
publica la telemetría en cada frame de física. Dibuja el cono de pulverización.

No calcula la pintura depositada (eso es paint/) ni usa partículas físicas.

## Interfaz pública prevista

Escena `gun/pistola.tscn` (script `Pistola`):

- `configurar(ficha_pistola: FichaPistola) -> void`
- `establecer_fuente_entrada(fuente: Object) -> void` — objeto con
  `obtener_apertura_gatillo() -> float` (el rig de xr/).

Emite en `EventBus`:

- `telemetria_pistola_actualizada(telemetria)` — cada frame de física.
- `gatillo_cambiado(pulsado, telemetria)` — al empezar y al dejar de salir pintura.

Escucha: `sesion_iniciada` (para tomar la ficha de pistola y reiniciar el tiempo).
