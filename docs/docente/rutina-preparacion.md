# La mesa de preparación: mezclar y medir la viscosidad (para Fede)

Antes de pintar, el alumno **prepara la pintura con las manos** en una mesa junto al caballete. Es la primera parte de la «fase 3d»
(`docs/propuesta-fase-3d.md`): la **mesa**, **mezclar** con el vaso graduado y **medir la viscosidad** con la copa Ford 4. Purgar la pistola, la
probeta, el filtro de aire, colar y desengrasar llegan después (PR 3d-2 y 3d-3).

## Qué ve y qué hace el alumno

- En el paso **«Antes de pintar»** aparece la **mesa**, al lado de la mano libre (la contraria a la pistola): tres latas (pintura, endurecedor
  y diluyente), un **vaso graduado**, una **copa de viscosidad**, un **termómetro** con la temperatura del taller y un **cronómetro**. La
  **pistola cuelga de su gancho**.
- **Mezclar:** coge una lata con el botón de agarre y la **inclina** sobre el vaso. Cuanto más la inclina, más cae; una lata más vacía necesita más
  inclinación (como una lata de verdad). Lo que cae fuera del vaso se derrama. Con la **ayuda de Fácil** el vaso enseña una marca con la relación
  de la ficha y unas cifras; en Medio, Difícil y examen, solo las marcas impresas del vaso.
- **Medir:** mete la copa en el vaso (hacen falta unos 160 ml de mezcla), la saca derecha y arranca el **cronómetro con el gatillo de la otra mano**;
  lo para cuando se **corta el chorro**. Si no son los segundos de la ficha, corrige la mezcla (más diluyente) y vuelve a medir.
- **El taller no siempre está a 20 °C:** la temperatura sale **al azar entre 15 y 25 °C** en cada intento y el termómetro la enseña. Con frío, la
  pintura sale más espesa: quien mezcla justo la relación de la ficha y no mide, puede pintar con la viscosidad mala.
- Al empezar la cuenta atrás **la mesa desaparece** y la pistola vuelve a la mano. **Lo que ha mezclado pasa solo al depósito.**

Con **ratón y teclado** (sin gafas): clic para coger y soltar, **rueda** para inclinar (5° por muesca), **Mayús + rueda** para subir y bajar, **espacio**
para el cronómetro (`docs/controles.md`).

## Qué pasa con lo que hace mal

| Si… | Qué pasa en la pintura | Qué dice el informe |
|---|---|---|
| Mezcla **demasiado diluida** (menos segundos de copa que el mínimo de la ficha) | La pintura **descuelga antes**, en proporción al error | «Descuelgue: la mezcla estaba muy diluida (11,2 s de copa; la ficha pide 12–16 s): descuelga antes» |
| Mezcla **demasiado espesa** (más segundos que el máximo; o frío y sin medir) | Más **piel de naranja**, en proporción al error | «Piel de naranja: viscosidad alta (19,4 s; la ficha pide 12–16 s): mala atomización» |
| **Endurecedor** de más o de menos | Cambia un poco la viscosidad; el efecto de verdad (curado, brillo) **no se dibuja** | Solo un **aviso**: «Endurecedor de menos: en el taller la pintura quedaría blanda y sin brillo» |
| **Mezcla poco** | La pistola **se queda sin pintura** y solo echa aire: zonas sin cubrir | «Zonas sin cubrir: te quedaste sin pintura: mezclaste X ml y la pieza pedía unos Y ml» |

Con la mezcla de la ficha a 20 °C, la viscosidad es exactamente la de la ficha: **error cero → ningún defecto**. Si se queda sin pintura, el botón
**«Rellenar»** (en el panel, pintando) abre la mesa **con el reloj en marcha** (la mano sigue oreando): mezcla más y la mezcla nueva pasa al depósito.

## Los niveles

| Nivel | Ayuda en la mesa | ¿Resta nota? |
|---|---|---|
| **Fácil** | Marca de la relación en el vaso, cifras de cada componente, zona verde del cronómetro y «añade unos X ml de diluyente» tras medir | **No resta** por los defectos de la rutina (se enseñan igual; el informe dice «sin descuento en Fácil») |
| **Medio** | Ninguna | Sí, con los parámetros suavizados de `data/dificultad/medio.tres` |
| **Difícil** | Ninguna | Sí, con los de `data/dificultad/dificil.tres` |
| **Examen** (con cualquier nivel) | Ninguna | **Sí, siempre**, con los del nivel elegido |

## Dónde no se pide

La **práctica rápida** (tiene un botón **«Rutina»** para practicarla si se quiere), el **modo feria** y el **tutorial** **no piden la rutina**: el
equipo sale preparado como dice la ficha. El modo feria arranca exactamente como antes.

## Qué puedes cambiar tú

Todo está en `data/rutina/por_defecto.tres` (agarre, vertido, mezcla, temperatura, copa, mesa, ayudas por nivel; explicación en
`data/rutina/README.md`) y en las fichas de `data/productos/` (relación de mezcla, diluyente y rango de viscosidad en copa Ford 4). **Todos los
números son provisionales** (`PENDIENTE VALIDAR (Fede)`, lista en `docs/docente/valores-pendientes-validar.md`, sección 11): se ajustan con las
gafas puestas. Para **apagar toda la rutina**: `rutina_fisica_activa = false` en `data/sesion/por_defecto.tres`.

**Compruébalo en el aula:** hace falta ~1 m² libre al lado de la mano libre, dentro del área de juego de las gafas. Si no cabe, cambia
`lado_mesa_m` y `delante_mesa_m`.
