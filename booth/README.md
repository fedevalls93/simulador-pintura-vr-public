# booth/ — cabina de pintura

**Responsabilidad:** escena estática de la cabina (paredes, rejillas, soporte de pieza),
con **iluminación horneada** (LightmapGI). No se ilumina en tiempo real: el
presupuesto gráfico es para la pieza, la pintura y la pistola.

## Interfaz pública prevista

Escena `booth/cabina.tscn` (script `Cabina`):

- `obtener_punto_pieza() -> Transform3D` — dónde se coloca la pieza.
- `obtener_punto_alumno() -> Transform3D` — dónde aparece el alumno.

No usa `EventBus`.
