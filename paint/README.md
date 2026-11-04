# paint/ — sistema de pintura en espacio UV

**Responsabilidad:** mantener el **mapa de espesor** de la pieza (textura en espacio UV,
en GPU), depositar pintura cada frame según el modelo de pulverización (abanico
elíptico gaussiano, ley inversa al cuadrado atenuada, coseno del ángulo) y generar
el material de acabado (color, brillo, piel de naranja) **a partir de ese mapa**,
que es la única fuente de verdad.

Antes de programarlo hay que evaluar el addon MIT *GPU Texture Painter*
(github.com/maantho/gpu-texture-painter) como base o referencia.

## Interfaz pública prevista

Componente `SuperficiePintable` (se añade a la malla de la pieza):

- `inicializar(ficha_pieza: FichaPieza, producto: FichaProducto, pistola: FichaPistola) -> void`
- `reiniciar() -> void` — deja la pieza sin pintura.
- `obtener_mapa_espesor() -> Image` — espesor húmedo por texel (µm, formato float).
- `obtener_textura_espesor() -> Texture2D` — la misma información en GPU, para shaders.

Escucha en `EventBus`: `sesion_iniciada`, `telemetria_pistola_actualizada`.
Emite en `EventBus`: `pintura_aplicada(telemetria, volumen_emitido_ml, volumen_depositado_ml)`.

Parámetros del modelo: en las fichas de `data/` (nunca fijos en el código).
