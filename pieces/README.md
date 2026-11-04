# pieces/ — sistema de piezas

**Responsabilidad:** construir la pieza que se pinta a partir de su `FichaPieza`:
con un generador procedural (panel plano, cilindro, perfil alar…) o cargando un `.glb`
de `assets/`. Toda pieza sale con UV válidas y con el componente `SuperficiePintable`
de paint/ ya añadido.

## Interfaz pública prevista

- `CatalogoPiezas.crear(ficha: FichaPieza) -> Node3D` — instancia la pieza.
- Generadores: un script por tipo (`generador_panel_plano.gd`…) con
  `generar(ficha: FichaPieza) -> ArrayMesh`. El nombre coincide con `FichaPieza.generador`.

Escucha en `EventBus`: `pieza_seleccionada` (si se usa para previsualizar en el menú).
