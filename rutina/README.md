# rutina/ — la mesa de preparación y los gestos de la rutina física (fase 3d)

**Responsabilidad:** que el alumno **prepare la pintura con las manos** antes de pintar, en una mesa junto al caballete, y que
lo que haga (cuánto vierte de cada lata, qué mide con la copa) cuente de verdad en la pintura. Diseño completo en
[`docs/propuesta-fase-3d.md`](../docs/propuesta-fase-3d.md); este es el **PR 3d-1** (la mesa, «Mezclar» y «Medir la viscosidad con
la copa»). Purgar, limpiar, probeta, filtro de aire, colar y desengrasar llegan en los PR 3d-2 y 3d-3.

No decide qué pasa con la pintura: **cuenta** lo que hace el alumno y lo cuenta por señales. `GestorSesion` (core/) lo convierte en
viscosidad, depósito y defectos. Tampoco sabe de gafas ni de ratón: recibe las manos como `EntradaMano` (`core/tipos/`) de quien se
las dé (el rig de `xr/`, que las fabrica con los mandos o con el ratón), así que **el mismo código decide el resultado con los dos
manejos**.

## Qué hace el alumno

| Paso | Con los mandos (Pico) | Con ratón y teclado |
|---|---|---|
| **Coger** una lata o la copa | Botón de **agarre** (squeeze) con la mano cerca; se suelta soltando (con histéresis); lo soltado vuelve solo a su sitio | **Clic izquierdo** sobre el objeto; otro clic lo suelta |
| **Verter** (lata sobre el vaso) | **Inclinar la muñeca**: cuánto cae depende del ángulo y del tiempo; una lata más vacía pide más inclinación; el mando vibra | **Rueda** inclina (5° por muesca); **Mayús + rueda** sube y baja la mano |
| **Llenar la copa** | Sumergirla en el vaso (un buen trozo bajo el líquido) 1 s | Mayús + rueda para bajarla |
| **Medir** | Sacarla derecha; **gatillo de la otra mano** arranca el cronómetro y lo para al cortarse el chorro | **Espacio** |

La temperatura del taller (al azar entre 15 y 25 °C en cada intento) se ve en el **termómetro** del cuadro de la mesa.

## Cómo está hecho

| Fichero | Qué es |
|---|---|
| `controlador_rutina.gd` | `ControladorRutina` (Node3D): la mesa, sus objetos y el bucle de gestos. `abrir()` / `cerrar()` / `procesar()` (los tests le dan gestos sintéticos) |
| `agarre_objetos.gd` | `AgarreObjetos`: coger y soltar sin física (umbral con histéresis, radio, desfase de la mano, vuelta al sitio) |
| `vertido.gd` | `Vertido`: inclinación → caudal; punto por donde sale el líquido |
| `vaso_mezcla.gd` | `VasoMezcla`: ml de cada componente, derrame, nivel |
| `modelo_mezcla.gd` | `ModeloMezcla`: de la mezcla a una **viscosidad** (ley de dilución, endurecedor y temperatura) |
| `copa_viscosidad.gd` | `CopaViscosidad`: máquina de estados de la copa (llenado, chorro, cronómetro, medida válida o no) |
| `mallas_simples.gd` | `MallasSimples`: junta cajas y cilindros en una sola malla con color por vértice |

En otros módulos (la interfaz pública de cada uno, no sus nodos):

- `core/tipos/`: `ConfiguracionRutina` (la ficha), `EstadoRutina` (lo que pasó en el intento), `EntradaMano`.
- `core/gestor_sesion.gd`: pide la mesa (`pedir_mesa`), recibe lo que cuenta (`registrar_mezcla`, `registrar_medida`), decide quién pide la
  rutina (`rutina_pedida`), «Rellenar» (`abrir_relleno` / `cerrar_relleno`) y manda el estado a gun/, paint/ y evaluation/
  (`EventBus.rutina_aplicada`).
- `xr/`: `RigAlumno.entrada_mano()` (mandos o ratón), `xr/manos_escritorio.gd` (el adaptador del ratón).
- `gun/`: depósito de la pistola (`establecer_deposito_ml`, `establecer_colgada`).
- `paint/` y `evaluation/`: la viscosidad de la mezcla entra en el modelo de viscosidad que ya había; causas y defectos en el informe.
- `core/principal.gd`: conecta todo (la mesa se ve/oculta con `GestorSesion.mesa_cambiada`, la pistola cuelga del gancho, el rig da
  las manos, la cámara de escritorio se acerca a la mesa).

## Qué pasa con lo que hace el alumno

- **Viscosidad de la mezcla** = la de la ficha × ley de dilución × endurecedor × temperatura (`data/rutina/README.md`). Con la mezcla de la
  ficha a 20 °C, exactamente la de la ficha (error cero → ningún defecto).
- **Mucho diluyente** (pocos segundos de copa): el umbral de descuelgue baja con el modelo de hoy (`AjustesPintura.factor_viscosidad_descuelgue`):
  descuelga antes, proporcional al error. **Poco diluyente o frío** (más segundos que el máximo de la ficha): más piel de naranja
  (`AjustesPintura.factor_viscosidad_piel_naranja`, en el dibujo y en el detector). La causa sale en el informe con el vocabulario del libro:
  *«la mezcla estaba muy diluida (11,2 s de copa; la ficha pide 12–16 s): descuelga antes»*, *«viscosidad alta (19,4 s; …): mala atomización»*.
- **Endurecedor** mal dosificado: cambia un poco la viscosidad y sale **solo como aviso** en el informe (no se dibuja).
- **Mezclar de menos**: toda la mezcla del vaso pasa sola al depósito de la pistola; si se acaba, **sale solo aire** → zonas sin cubrir con la
  causa *«te quedaste sin pintura: mezclaste X ml y la pieza pedía unos Y ml»*. **«Rellenar»** abre la mesa pintando, con el reloj en marcha.
- **Niveles:** Fácil con ayuda visual (marca de la relación en el vaso, cifras, zona verde del cronómetro) y sin restar nota; Medio sin ayuda y
  con la nota suavizada por `data/dificultad/`; Difícil y examen, sin ayudas.
- La práctica rápida (salvo el botón «Rutina»), el modo feria y el tutorial **no piden la rutina**: el equipo sale como dice la ficha.

## Presupuesto de dibujo (Pico: Android, Mobile, sin post-procesado pesado)

Mallas sencillas fusionadas (color por vértice), **3 materiales sin sombreado**, sin texturas, luces, sombras, partículas ni fluidos (los
niveles son cilindros escalados y el chorro es un solo cilindro compartido). **Pintando no se dibuja nada**: la mesa se oculta al empezar
la cuenta atrás. Lo vigila `tests/rendimiento/test_coste_escena_pico.gd`; las medidas, en `docs/rendimiento.md`.

La mesa se construye con código (mallas simples), **no está horneada en la malla de la cabina** como decía la propuesta (no hay Blender en este
entorno): hornearla en la cabina es una mejora posterior que dejaría el coste de dibujo de la mesa aún más bajo.

## Probarlo sin gafas

`docs/como-ejecutar.md`: ▶ de `core/principal.tscn`, elegir alumno, pieza y trabajo; en **«Antes de pintar»** aparece la mesa y la cámara
se acerca a ella. Coger una lata (clic), inclinarla con la rueda sobre el vaso, Mayús + rueda para subirla…

## Tests

`tests/rutina/`: ficha y datos, vertido, mezcla y viscosidad, agarre, copa, controlador con gestos sintéticos (también con el adaptador del
ratón), depósito de la pistola, consecuencias en pintura e informe, flujo de la sesión y escena principal. Presupuesto:
`tests/rendimiento/test_coste_escena_pico.gd`. La feria sigue como hoy: `tests/feria/test_feria_sin_rutina.gd`.
