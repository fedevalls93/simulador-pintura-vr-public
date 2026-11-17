# data/rutina/ — la mesa de preparación (fase 3d)

Aquí está **todo lo técnico** de la rutina física de preparación (la mesa con las latas, el vaso graduado y la copa de
viscosidad): cómo se coge y se suelta, dónde está la mesa, cómo se vierte, cómo la mezcla da una viscosidad, cómo se mide
con la copa y qué ayuda y qué penalización lleva cada nivel. Nada de esto está en el código.

- Explicación en lenguaje llano para Fede: [`docs/docente/rutina-preparacion.md`](../../docs/docente/rutina-preparacion.md).
- **Ficha:** `por_defecto.tres` (tipo `ConfiguracionRutina`, en `core/tipos/configuracion_rutina.gd`, que también la valida:
  `tests/rutina/test_datos_rutina.gd`).
- **Todos los números son provisionales** (`PENDIENTE VALIDAR (Fede)`): se ajustan con las gafas puestas. Se editan con un
  editor de texto; si se guarda desde Godot se borran los comentarios.
- Lo que sale de la **ficha de cada producto** (relación de mezcla, diluyente recomendado y su rango, tolerancia del endurecedor
  y rango de viscosidad en copa Ford 4) está en `data/productos/` (grupo «Mezcla y viscosidad»). Los rangos de viscosidad son
  de la copa **Ford 4** (decisión 9 de `docs/propuesta-fase-3d.md`): si en clase se usa otra copa, hay que revisarlos.
- El exponente de la piel de naranja por viscosidad alta está en `data/ajustes_pintura/por_defecto.tres`.
- Quién la usa: `rutina/` (los gestos), `core/gestor_sesion.gd` (la viscosidad, el depósito, qué niveles piden qué) y
  `evaluation/` (por el `EstadoRutina` que viaja con la práctica).

## Qué hay en la ficha

| Grupo | Qué fija |
|---|---|
| Agarre | Con qué fuerza se aprieta el agarre para coger y para soltar (con histéresis), a qué distancia, y cuánto tarda en volver un objeto soltado |
| Mesa y objetos | Dónde está la mesa respecto al caballete, su tamaño, el sitio de cada objeto, el cuadro del termómetro y el gancho de la pistola; medidas de latas, vaso y copa |
| Vertido | A qué inclinación empieza a caer una lata llena y una vacía, cuánto caudal da al inclinar más, tolerancia de puntería y vibración |
| Mezcla y viscosidad | Coeficientes de la ley de la viscosidad (diluyente, endurecedor, temperatura), rango de la temperatura del taller (15–25 °C), base mínima, y cómo se estima la pintura que pide la pieza |
| Copa de viscosidad | Cuánto hay que sumergirla, cuánto tiempo, qué inclinación vale, error de una buena medida, gotas |
| Escritorio | Altura de la mano del ratón sobre la mesa, grados por muesca de la rueda, tecla del cronómetro |
| Ayuda visual de Fácil | Volumen de mezcla que sugiere la marca del vaso y tolerancia |
| Niveles | Qué niveles llevan ayuda visual (`["facil"]`) y en cuáles no restan nota los defectos de la rutina (`["facil"]`; en examen restan siempre) |

## La viscosidad de la mezcla

```
viscosidad = viscosidad de la ficha
             × exp(−k_diluyente   × (diluyente − diluyente recomendado))
             × exp(−k_endurecedor × (fracción de endurecedor − la de la ficha))
             × exp(−k_temperatura × (temperatura − 20 °C))
```

Con la mezcla de la ficha a 20 °C sale exactamente la viscosidad de la ficha (error cero → ningún defecto). Esa viscosidad
**entra en el modelo de viscosidad que ya existía** (`paint/ajustes_pintura.gd`): descuelga antes con menos segundos de copa y,
con más segundos que el máximo de la ficha, sale más piel de naranja. No hay un modelo de pintura nuevo.

## Cómo probar un cambio

1. Edita `por_defecto.tres` y guarda.
2. `tools/check.sh` (comprueba la ficha entera: coherencia, tests de la lógica con estos valores).
3. En escritorio (`docs/como-ejecutar.md`): paso «Antes de pintar» → aparece la mesa. Con las gafas: lo de «Pruebas pendientes con
   gafas» (`docs/pruebas-pendientes-gafas.md`).

## Purgar, limpiar, probeta y motas (PR 3d-2)

| Grupo | Qué fija |
|---|---|
| Cubo y probeta | Sitio, tamaño y rejilla (64 × 32) del cubo de purga y de la probeta; sitio del trapo |
| Purgar la pistola | `ml_purga` (residuo = e^(−ml ÷ ml_purga)), residuo con el que la purga es buena, factor si viene sin limpiar, distancia al cubo, vibración y aviso de Medio |
| Limpiar la pistola | Giro de la boquilla en el cubo (720°), y el trapo (radio, frotado mínimo, velocidad máxima) |
| Prueba de abanico | Distancia y ángulo con los que cuenta, ml mínimos, probabilidad de boquilla sucia por nivel (Fácil 0 · Medio 0,25 · Difícil 0,25), asimetría 20–40 % y cuánto reparto desigual se ve «torcido» |
| Motas | Densidad máxima por dm², espesor de cada mota (µm) y rejilla de sitios (128 × 128, independiente de la resolución del mapa) |
| Escritorio | Grados por muesca de la rueda al girar la boquilla (30°) |

Los pesos de las motas (`penalizacion_defectos["mota"]` 0,2) y la agrupación por zona afectada (radio 3 cm, 1 por dm², al menos 2 motas) están en
`data/evaluacion/por_defecto.tres`. La tecla de coger la pistola en escritorio (G, contexto `"rutina"`) está en `data/controles/por_defecto.tres`.
