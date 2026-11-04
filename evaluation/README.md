# evaluation/ — métricas, defectos, nota e informes

**Responsabilidad:** convertir el mapa de espesor y la telemetría de la sesión en un
`ResultadoEvaluacion`: espesor por zona frente a especificación, uniformidad, % en
tolerancia, zonas sin cubrir o sobrecargadas, técnica (distancia, velocidad, ángulo,
solape, arranque/parada del gatillo), eficiencia de transferencia, pintura gastada,
defectos con su causa probable y nota final ponderada según `CriteriosEvaluacion`.
Exporta el informe (JSON + CSV + PNG del mapa de calor).

## Interfaz pública prevista

- `Evaluador.evaluar(mapa_espesor: Image, muestras: Array[TelemetriaPistola], pieza: FichaPieza, producto: FichaProducto, criterios: CriteriosEvaluacion) -> ResultadoEvaluacion`
  — función pura, sin escena: es lo que se prueba en headless.
- `Informe.exportar(resultado: ResultadoEvaluacion, carpeta: String) -> Error`
  — escribe `<id_sesion>.json`, `.csv` y `.png` (por defecto en `user://informes/`).
- Nodo `RegistroSesion`: escucha en `EventBus` `sesion_iniciada`, `gatillo_cambiado`,
  `telemetria_pistola_actualizada`, `pintura_aplicada` y `sesion_terminada`, y acumula
  las muestras.

Emite en `EventBus`: `evaluacion_lista(resultado)`.
