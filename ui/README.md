# ui/ — menús VR y de escritorio

**Responsabilidad:** elegir pieza y producto, empezar y terminar la práctica, y mostrar
los resultados (nota, métricas, mapa de calor, defectos). Los mismos menús deben
funcionar en VR (paneles 3D con puntero del mando) y en escritorio (ratón).

## Interfaz pública prevista

- Emite en `EventBus`: `pieza_seleccionada(ficha_pieza)`.
- Llama a `GestorSesion.iniciar_sesion(pieza_id)` / `terminar_sesion(motivo)` (core/).
- Escucha en `EventBus`: `sesion_iniciada`, `sesion_terminada`, `evaluacion_lista`.
- `PanelResultados.mostrar(resultado: ResultadoEvaluacion) -> void`.
