# xr/ — rig de realidad virtual y modo escritorio

**Responsabilidad:** el "cuerpo" del alumno: cabeza y mandos en VR (OpenXR) o, sin
gafas, una cámara y una pistola controladas con ratón y teclado (modo escritorio,
obligatorio para desarrollar en el Mac). Traduce la entrada de cada plataforma a una
pose de herramienta y una apertura de gatillo comunes.

## Interfaz pública prevista

Escena `xr/rig.tscn` (script `RigAlumno`):

- `es_vr() -> bool` — si se está usando con gafas.
- `obtener_anclaje_herramienta() -> Node3D` — nodo donde core/ cuelga la pistola
  (mano derecha en VR, delante de la cámara en escritorio).
- `obtener_apertura_gatillo() -> float` — 0 = suelto, 1 = a fondo (gatillo analógico
  del mando o botón del ratón en escritorio).
- Señal local `modo_cambiado(es_vr: bool)`.

No emite nada en `EventBus`: la pistola (gun/) es quien publica gatillo y telemetría.
