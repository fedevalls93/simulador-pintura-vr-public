# Valores pendientes de validar (Fede)

Todos los valores de `data/` marcados `PENDIENTE VALIDAR (Fede)`, en una sola lista, para
revisarlos de una vez. Son **73 filas** en 6 ficheros (algunas filas agrupan campos que
van juntos, como un mínimo y un máximo).

## Cómo usar esta tabla

1. Revisa cada fila. En la última columna, **Tu valor**, escribe **✔** si te vale o el
   **valor nuevo** (y, si quieres, por qué).
2. Pásale el documento rellenado a Claude, que cambia los ficheros, quita las marcas y
   actualiza los documentos que citan esos números (`CLAUDE.md`, `docs/evaluacion.md`,
   `data/README.md` y estos de `docs/docente/`). También puedes cambiarlos tú: ver el
   [manual del profesor, apartado 7](manual-profesor.md#7-cambiar-valores-técnicos-en-data-sin-tocar-el-código).
3. Para responder rápido basta con el identificador: *"EV-05: 20 %"*.

**Prioridad** (columna *P*):

- **A** — Cambia el espesor o la nota. Se puede decidir ya, con tu experiencia de taller.
- **B** — Comportamiento de la pistola. Mejor comprobarlo con las gafas y, si se puede,
  comparándolo con una pistola real.
- **C** — Solo aspecto visual. Únicamente se puede juzgar con las gafas puestas.

**Origen:** *CLAUDE.md* = son los valores que diste al empezar el proyecto (solo falta
confirmarlos). *Provisional* = Claude los puso para que el modelo funcionara.

Al final hay dos apéndices: otros valores provisionales que no llevan la marca exacta, y
las cifras que salen de estos valores (útiles para comparar con la realidad).

---

## 1. Productos — `data/productos/`

| ID | Fichero · campo | Valor actual | Qué significa | Origen | P | Tu valor |
|---|---|---|---|---|---|---|
| PR-01 | `imprimacion_epoxi.tres` · `espesor_seco_objetivo_um` | `20.0` (20 µm) | Espesor de película seca que se pide. | CLAUDE.md | A | |
| PR-02 | `imprimacion_epoxi.tres` · `espesor_seco_min_um` / `espesor_seco_max_um` | `15.0` / `25.0` | Tolerancia: lo que cuenta como "en tolerancia" para la nota. | CLAUDE.md | A | |
| PR-03 | `imprimacion_epoxi.tres` · `solidos_volumen_pct` | `35.0` (35 %) | Parte del volumen húmedo que queda al secar: seco = húmedo × 0,35. Para 20 µm secas hay que aplicar unas 57 µm húmedas. | Provisional | A | |
| PR-04 | `acabado_poliuretano.tres` · `espesor_seco_objetivo_um` | `60.0` (60 µm) | Espesor de película seca que se pide. | CLAUDE.md | A | |
| PR-05 | `acabado_poliuretano.tres` · `espesor_seco_min_um` / `espesor_seco_max_um` | `50.0` / `75.0` | Tolerancia. | CLAUDE.md | A | |
| PR-06 | `acabado_poliuretano.tres` · `solidos_volumen_pct` | `45.0` (45 %) | Seco = húmedo × 0,45. Para 60 µm secas, unas 133 µm húmedas. | Provisional | A | |

## 2. Pistola — `data/pistolas/hvlp_gravedad_1_3.tres`

| ID | Campo | Valor actual | Qué significa | Origen | P | Tu valor |
|---|---|---|---|---|---|---|
| PI-01 | `tipo` | `"HVLP de gravedad"` | Solo el nombre que se muestra; no cambia ningún cálculo. | CLAUDE.md | A | |
| PI-02 | `diametro_boquilla_mm` | `1.3` (1,3 mm) | Pegado a la pieza, el abanico nunca es más estrecho que la boquilla. Influye poco en el resultado. | CLAUDE.md | B | |
| PI-03 | `caudal_maximo_ml_min` | `200.0` (200 ml/min) | Pintura que sale con el gatillo a fondo y la aguja abierta del todo. Es lo que más cambia el espesor: el doble de caudal, el doble de espesor. | Provisional | A | |
| PI-04 | `distancia_referencia_m` | `0.15` (15 cm) | Distancia a la que se miden la anchura del abanico (PI-05) y la eficiencia base (PI-08). | Provisional | B | |
| PI-05 | `anchura_abanico_m` | `0.22` (22 cm) | Anchura de la mancha del abanico a 15 cm. Más ancho = franja más ancha y menos espesor por pasada. | Provisional | A | |
| PI-06 | `relacion_aspecto_abanico` | `0.25` | Alto / ancho de la mancha del abanico: a 15 cm, 22 × 5,5 cm. | Provisional | B | |
| PI-07 | `sigma_relativa_abanico` | `0.4` | Cómo se reparte la pintura dentro del abanico: más bajo = más cargada en el centro; más alto = más repartida hasta los bordes. | Provisional | B | |
| PI-08 | `eficiencia_transferencia_base` | `0.65` (65 %) | Fracción de la pintura que llega a la pieza a 15 cm y perpendicular. También es la eficiencia "perfecta" del apartado *eficiencia* de la nota. Ojo: en la práctica de ejemplo de las capturas, con pasadas de fuera a fuera, el intento sacó un 39 % (el resto sale por fuera de la pieza), así que ese apartado se queda en torno al 60 %. | Provisional | A | |

## 3. Gatillo y reguladores — `data/ajustes_pistola/por_defecto.tres`

| ID | Campo | Valor actual | Qué significa | Origen | P | Tu valor |
|---|---|---|---|---|---|---|
| GA-01 | `umbral_apertura_pintura` | `0.35` (35 %) | El primer 35 % del recorrido del gatillo solo echa aire (con el 10 % de antes no se notaba). | Provisional | B | |
| GA-02 | `exponente_curva_caudal` | `1.0` | Cómo crece el caudal al apretar: 1 = en proporción al gatillo; más de 1 = más control al principio del recorrido. | Provisional | B | |
| GA-03 | `regulacion_caudal_inicial` | `1.0` (100 %) | Aguja de caudal abierta del todo al empezar con cada alumno (los pomos se conservan entre sus intentos). | Provisional | B | |
| GA-04 | `regulacion_caudal_minima` | `0.2` (20 %) | Cerrando el caudal (botón A) se baja como mucho al 20 % del caudal máximo. | Provisional | B | |
| GA-05 | `paso_regulacion_caudal` | `0.1` (10 %) | Lo que cambia el caudal en cada pulsación de A / B. | Provisional | B | |
| GA-06 | `regulacion_abanico_inicial` | `1.0` (100 %) | Abanico abierto del todo al empezar con cada alumno (los pomos se conservan entre sus intentos). | Provisional | B | |
| GA-07 | `regulacion_abanico_minima` | `0.3` (30 %) | Cerrando el abanico (menú de mano) se baja como mucho al 30 % de la anchura (de 22 a 6,6 cm). | Provisional | B | |
| GA-08 | `paso_regulacion_abanico` | `0.1` (10 %) | Lo que cambia el abanico en cada pulsación del menú de mano (o teclas 3 / 4). | Provisional | B | |
| GA-09 | `paso_presion_bar` | `0.1` bar | Lo que cambia la presión de aire en cada pulsación del menú de mano (o teclas 5 / 6). El rango (0,5–4 bar) y la presión inicial (2 bar) están en `data/ajustes_pintura/`. | Provisional | B | |

## 4. Criterios de evaluación — `data/evaluacion/por_defecto.tres`

| ID | Campo | Valor actual | Qué significa | Origen | P | Tu valor |
|---|---|---|---|---|---|---|
| EV-01 | `distancia_optima_min_m` / `distancia_optima_max_m` | `0.15` / `0.2` (15–20 cm) | Distancia óptima: puntúa entera y sale en verde. | CLAUDE.md | A | |
| EV-02 | `distancia_aceptable_min_m` / `distancia_aceptable_max_m` | `0.12` / `0.25` (12–25 cm) | Distancia aceptable: sale en ámbar y puntúa la mitad (EV-16). Fuera de aquí, rojo y 0. | CLAUDE.md | A | |
| EV-03 | `velocidad_optima_min_m_s` / `velocidad_optima_max_m_s` | `0.3` / `0.6` (0,3–0,6 m/s) | Velocidad de pasada correcta. | CLAUDE.md | A | |
| EV-04 | `solape_objetivo_pct` | `50.0` (50 %) | Solape ideal entre una pasada y la anterior. | CLAUDE.md | A | |
| EV-05 | `solape_tolerancia_pct` | `15.0` (±15 %) | Un solape entre 35 % y 65 % cuenta como correcto. La puntuación baja hasta 0 al llegar a 20 % o a 80 %. | Provisional | A | |
| EV-06 | `angulo_maximo_grados` | `10.0` (±10°) | Inclinación máxima respecto a la perpendicular de la pieza. | CLAUDE.md | A | |
| EV-07 | `factor_descuelgue` | `2.0` | Hay descuelgue donde la película húmeda pasa de 2 × la húmeda objetivo: en la imprimación, más de 40 µm secas; en el acabado, más de 120 µm secas. También decide dónde se dibuja el descuelgue en la pieza. | CLAUDE.md | A | |
| EV-08 | `fraccion_sin_cubrir` | `0.1` (10 %) | "Sin cubrir" = menos del 10 % del espesor objetivo: menos de 2 µm de imprimación o de 6 µm de acabado. | Provisional | A | |
| EV-09 | `area_minima_defecto_cm2` | `2.0` (2 cm²) | Una mancha más pequeña no se cuenta como defecto (sí cuenta en los porcentajes de espesor). | Provisional | A | |
| EV-10 | `penalizacion_defectos` | descuelgue `0.5`, exceso de espesor `0.2`, falta de espesor `0.2`, sin cubrir `0.4` | Lo que resta del apartado *defectos* (que va de 0 a 1) un defecto de gravedad máxima en una zona de peso 1. Se multiplica por la gravedad (0–1) y por el peso de la zona: un descuelgue grave en los remaches (peso 2) deja el apartado en 0. | Provisional | A | |
| EV-11 | `tiempo_parada_causa_s` | `0.5` (0,5 s) | Si la pistola estuvo parada al menos 0,5 s encima de un defecto, la causa que se da es "te paraste". | Provisional | A | |
| EV-12 | `pasadas_excesivas` | `3` | 3 pasadas o más sobre el mismo sitio → causa "demasiado solape". | Provisional | A | |
| EV-13 | `peso_espesor` / `peso_uniformidad` / `peso_tecnica` / `peso_eficiencia` / `peso_defectos` | `0.35` / `0.2` / `0.25` / `0.1` / `0.1` | Peso de cada apartado en la nota (35 / 20 / 25 / 10 / 10 %). | Provisional | A | |
| EV-14 | `coeficiente_variacion_maximo` | `0.5` | Uniformidad: 100 % si el espesor es igual en toda la pieza y 0 % cuando la desviación llega a la mitad de la media. Ejemplo: media 20 µm y desviación ±5 µm → 50 %. | Provisional | A | |
| EV-15 | `peso_tecnica_distancia` / `_velocidad` / `_angulo` / `_solape` / `_gatillo` | `0.3` / `0.25` / `0.15` / `0.2` / `0.1` | Reparto del apartado *técnica* (30 / 25 / 15 / 20 / 10 %). | Provisional | A | |
| EV-16 | `credito_distancia_aceptable` | `0.5` | El tiempo pintando a distancia aceptable pero no óptima cuenta la mitad. | Provisional | A | |
| EV-17 | `longitud_minima_pasada_m` | `0.15` (15 cm) | Un movimiento de menos de 15 cm sobre la pieza no cuenta como pasada. | Provisional | A | |
| EV-18 | `aplicar_tope_zona_critica` / `porcentaje_sin_cubrir_zona_critica` / `nota_tope_zona_critica` | `true` / `5.0` / `4.5` | Si una zona crítica queda más de un 5 % sin cubrir, la nota máxima es 4,5. | Provisional | A | |
| EV-19 | `umbral_apto` / `umbral_bien` / `umbral_excelente` | `5.0` / `7.0` / `9.0` | Nota mínima de cada nivel (por debajo de 5, no apto). | Provisional | A | |

## 5. Zonas de las piezas — `data/piezas/`

El **peso** de una zona dice cuánto cuenta en el apartado *espesor* y multiplica lo que
restan sus defectos. Donde dos zonas se solapan, cuenta la más concreta (los bordes, no
"toda la chapa").

| ID | Fichero · zona | Valor actual | Qué significa | Origen | P | Tu valor |
|---|---|---|---|---|---|---|
| PZ-01 | `panel_plano.tres` · *Toda la chapa* · `peso` | `1.0` | Peso de la chapa en general. | Provisional | A | |
| PZ-02 | `panel_plano.tres` · *Bordes (franja de 3 cm)* · `peso` | `1.5` | Los bordes pesan 1,5 veces la chapa. Zona crítica. | Provisional | A | |
| PZ-03 | `panel_carenado.tres` · *Toda la chapa* · `peso` | `1.0` | Peso de la chapa en general. | Provisional | A | |
| PZ-04 | `panel_carenado.tres` · *Bordes (franja de 3 cm)* · `peso` | `1.5` | Zona crítica. | Provisional | A | |
| PZ-05 | `panel_remachado.tres` · *Toda la chapa* · `peso` | `1.0` | Peso de la chapa en general. | Provisional | A | |
| PZ-06 | `panel_remachado.tres` · *Bordes, pestañas y radios de plegado* · `peso` | `1.5` | Zona crítica. | Provisional | A | |
| PZ-07 | `panel_remachado.tres` · *Nervio de rigidez* · `peso` | `1.5` | Zona crítica. | Provisional | A | |
| PZ-08 | `panel_remachado.tres` · *Hilera de remaches* · `peso` | `2.0` | Los remaches pesan el doble que la chapa. Zona crítica. | Provisional | A | |

## 6. Modelo de pintura y aspecto — `data/ajustes_pintura/por_defecto.tres`

Los tres primeros cambian cuánta pintura llega a la pieza. El resto son ajustes visuales:
no cambian el mapa de espesor ni la nota.

| ID | Campo | Valor actual | Qué significa | Origen | P | Tu valor |
|---|---|---|---|---|---|---|
| AP-01 | `suavizado_borde_abanico` | `0.3` (30 %) | La pintura se difumina en el último 30 % del abanico. ¿El borde del abanico real es nítido o difuso? | Provisional | B | |
| AP-02 | `perdida_eficiencia_por_m` | `1.5` | Cuánto baja la eficiencia al alejarse: −14 % por cada 10 cm más allá de 15 cm; +8 % a 10 cm. | Provisional | B | |
| AP-03 | `distancia_maxima_m` | `1.0` (1 m) | Más allá de 1 m no llega pintura a la pieza. | Provisional | B | |
| AP-04 | `metros_por_micra_exceso` | `0.0005` | Largo del descuelgue que se dibuja: 60 µm húmedas de exceso → 3 cm. | Provisional | C | |
| AP-05 | `longitud_maxima_descuelgue_m` | `0.06` (6 cm) | Largo máximo de un descuelgue dibujado. | Provisional | C | |
| AP-06 | `abultamiento_labio_descuelgue` | `0.5` | Lo marcado que se ve el "labio" de abajo del descuelgue. | Provisional | C | |
| AP-07 | `tiempo_oreo_imprimacion_s` | `90.0` (90 s) | Tiempo hasta que la imprimación pierde el brillo de recién pintada (solo aspecto). | Provisional | C | |
| AP-08 | `espesor_cubricion_imprimacion_um` | `4.0` (4 µm) | Cuánto tapa el metal: con 4 µm secas tapa el 63 %; con 20 µm, el 99 %. | Provisional | C | |
| AP-09 | `rugosidad_seca_imprimacion` | `0.6` | Brillo de la imprimación seca: 0 = espejo, 1 = mate total. Casi mate. | Provisional | C | |
| AP-10 | `tiempo_oreo_acabado_s` | `240.0` (4 min) | Tiempo hasta que el acabado pierde el brillo de recién pintado (solo aspecto). | Provisional | C | |
| AP-11 | `espesor_cubricion_acabado_um` | `8.0` (8 µm) | Con 8 µm secas tapa el 63 % del metal; con 60 µm, prácticamente todo. | Provisional | C | |
| AP-12 | `rugosidad_seca_acabado` | `0.08` | Brillo del acabado seco: muy brillante. | Provisional | C | |
| AP-13 | `rugosidad_humeda` | `0.04` | Brillo de cualquier pintura recién aplicada: casi espejo. | Provisional | C | |
| AP-14 | `rugosidad_poco_espesor` | `0.9` | Brillo de una película muy fina: mate. | Provisional | C | |
| AP-15 | `ratio_mate` | `0.3` (30 %) | Por debajo del 30 % del espesor objetivo, la película se ve mate del todo. | Provisional | C | |
| AP-16 | `ratio_brillo` | `0.85` (85 %) | Desde el 85 % del espesor objetivo, la película tiene todo su brillo. | Provisional | C | |
| AP-17 | `porosidad_maxima` | `0.7` | Cuánto metal asoma por los poros de una película fina. | Provisional | C | |
| AP-18 | `oscurecimiento_humedo` | `0.12` (12 %) | La pintura húmeda se ve un 12 % más oscura. | Provisional | C | |
| AP-19 | `exageracion_relieve` | `30.0` | El relieve (pasadas, piel de naranja) se dibuja 30 veces más marcado que el real: unas pocas micras no se verían. | Provisional | C | |
| AP-20 | `piel_naranja_amplitud_um` | `1.0` (1 µm) | Altura de la piel de naranja (antes de exagerarla). | Provisional | C | |
| AP-21 | `piel_naranja_longitud_onda_m` | `0.003` (3 mm) | Tamaño del grano de la piel de naranja. | Provisional | C | |
| AP-22 | `piel_naranja_ganancia_gradiente` | `0.5` | Cuánto más piel de naranja aparece donde el espesor cambia (bordes de pasada, solapes). | Provisional | C | |
| AP-23 | `piel_naranja_factor_humedo` | `0.3` (30 %) | Recién pintado se ve solo el 30 % de la piel de naranja (la pintura húmeda nivela). | Provisional | C | |

## 7. Valores nuevos (8 nov 2026): dificultad, chorreras, equipo y ahorro

Todos llevan la marca `PENDIENTE VALIDAR (Fede)` en su fichero.

| Id | Fichero | Campo | Valor actual | Qué significa | Prioridad |
|---|---|---|---|---|---|
| DI-01 | `dificultad/facil.tres`, `medio.tres`, `dificil.tres` | distancias, velocidades, ángulo | ver la tabla del manual (2.2 bis) | Lo que es correcto en cada nivel. *Medio* = los de CLAUDE.md. | A |
| DI-02 | los mismos | `solape_tolerancia_inferior_pct` / `_superior_pct` | 25/30 · 15/20 · 10/12 | Margen del solape (objetivo 50 %) por debajo y por encima sin perder nota. | A |
| DI-03 | los mismos | `factor_tolerancia_espesor` | 1,5 · 1 · 0,8 | Anchura de la tolerancia de espesor respecto a la ficha. | B |
| DI-04 | los mismos | `factor_penalizacion_defectos`, `area_minima_defecto_cm2`, `longitud_minima_chorrera_m` | 0,6/4 cm²/10 mm · 1/2/5 · 1,4/1/3 | Lo que restan defectos y chorreras y lo que cuenta como tal. | B |
| CH-01 | `evaluacion/por_defecto.tres` | `puntos_chorrera` / `puntos_chorrera_por_cm` / `puntos_chorreras_maximo` | 0,3 / 0,15 / 3 | Cada chorrera resta 0,3 puntos más 0,15 por cm; como mucho 3 entre todas. | A |
| CH-02 | `evaluacion/por_defecto.tres` | `solape_tolerancia_superior_pct` | 20 | Margen por encima del 50 % sin nivel (tests, herramientas). | C |
| EQ-01 | `productos/*.tres` | `boquillas_adecuadas_mm` | epoxi 1,3–1,5; poliuretano 1,3–1,4 | Boquillas de la hoja técnica. Con otra, chorrea antes. | A |
| EQ-02 | `productos/*.tres` | `presion_minima_bar` / `_maxima_bar` / `_recomendada_bar` | epoxi 1,5–2,5 (2,0); poliuretano 1,8–2,5 (2,0) | Rango de presión del producto (manómetro en verde). | A |
| EQ-03 | `pistolas/hvlp_gravedad_1_3.tres` | `boquillas_disponibles_mm` / `exponente_caudal_boquilla` | 1,0 · 1,3 · 1,4 · 1,7 · 2,0 / 2 | Boquillas que se pueden montar; el caudal crece con la sección. | B |
| EQ-04 | `ajustes_pintura/por_defecto.tres` | `factor_descuelgue_boquilla_inadecuada` | 0,6 | Con una boquilla que no es del producto, descuelga con el 60 % del espesor fluido. | B |
| AH-01 | `productos/*.tres` | `precio_eur_litro` / `cov_g_l` | epoxi 45 €/l, 340 g/l; poliuretano 60 €/l, 420 g/l | Precio y COV de la mezcla lista para aplicar. | B |
| AH-02 | `ahorro/por_defecto.tres` | `minutos_preparacion` / `minutos_limpieza` | 15 / 10 | Tiempo de una práctica real además de pintar. | C |
| AH-03 | `ahorro/por_defecto.tres` | `volumen_minimo_mezcla_ml`, `disolvente_limpieza_ml`, `precio_disolvente_eur_litro`, `cov_disolvente_g_l`, `consumibles_eur` | 150 ml, 200 ml, 6 €/l, 850 g/l, 4 € | Mezcla mínima, limpieza y consumibles de una práctica real. | C |

---

## Apéndice A. Otros valores provisionales (sin la marca exacta)

No llevan la marca `PENDIENTE VALIDAR (Fede)`, pero también los puso Claude y conviene
que les eches un vistazo.

| Fichero | Campo | Valor actual | Qué significa |
|---|---|---|---|
| `piezas/*.tres` | `critica` de cada zona | Bordes (las tres piezas), nervio y remaches | Qué zonas activan el tope de nota (EV-18). |
| `piezas/*.tres` | Anchura de la zona de bordes | 3 cm (en el panel remachado: 2,5 cm arriba y abajo; unos 5,4 cm a los lados, con la pestaña y el radio) | Cambiarla obliga a recalcular las coordenadas de la zona: pídeselo a Claude. |
| `piezas/*.tres` | `consejo` de cada zona | Ver cada ficha | Texto que lee el alumno en los resultados. Revisa que sea técnicamente correcto. |
| `piezas/*.tres` | `altura_trabajo_m` | `1.2` (1,2 m) | Altura del centro de la pieza al elegirla; el alumno la ajusta con − / +. |
| `sesion/por_defecto.tres` | `segundos_cuenta_atras` / `segundos_max_espera_evaluacion` / `segundos_alternar_vista` | `3.0` / `15.0` / `4.0` | Cuenta atrás; espera máxima por la nota; cada cuánto se alterna acabado y espesor en los resultados. |
| `sesion/por_defecto.tres` | `altura_soporte_min_m` / `_max_m` / `paso_altura_m` | `0.8` / `1.7` / `0.05` | Rango del caballete y lo que sube o baja en cada pulsación. |
| `sesion/por_defecto.tres` | `duracion_maxima_s` | `0.0` | Tiempo máximo de pintura por intento (0 = sin límite). |
| `evaluacion/por_defecto.tres` | `area_severidad_maxima_pct` | `5.0` (5 %) | Una mancha que ocupa el 5 % de la pieza tiene la gravedad máxima por tamaño. |
| `evaluacion/por_defecto.tres` | `maximo_defectos_por_tipo` | `5` | Como mucho se dan los 5 peores defectos de cada tipo. |
| `evaluacion/por_defecto.tres` | `velocidad_parada_m_s` | `0.05` (5 cm/s) | Por debajo de esta velocidad se considera que la pistola está parada. |
| `evaluacion/por_defecto.tres` | `angulo_cambio_pasada_grados` / `angulo_maximo_pasadas_paralelas_grados` | `60.0` / `30.0` | Giro que separa una pasada de la siguiente; dos pasadas con menos de 30° entre sí se consideran paralelas (para medir el solape). |
| `ajustes_pistola/por_defecto.tres` | `amplitud_vibracion_maxima` | `0.3` | Fuerza de la vibración del mando al apretar el gatillo. Es comodidad: ajustar con las gafas. |
| `calidad/pc_alta.tres`, `calidad/pico_standalone.tres` | `resolucion_mapa_pintura_max`, `frecuencia_objetivo_hz`, `escala_resolucion`, `msaa_3d` | `2048` / `512`; `90` / `72`; `1,0` / `0,8`; 4× / 2× | Marcados `PENDIENTE VALIDAR (gafas)`: son de rendimiento, no de pintura. Ver [../pruebas-pendientes-gafas.md](../pruebas-pendientes-gafas.md). |

## Apéndice B. Cifras que salen de estos valores

Con los valores actuales, el simulador da estas cifras. Si alguna no se parece a lo que ves
en el taller, es la pista de qué valor cambiar.

| Situación | Resultado del simulador | Valores que más influyen |
|---|---|---|
| Pistola parada 1 s a 15 cm | Unas 800 µm húmedas en el centro: descuelgue seguro | PI-03, PI-05, PI-06, PI-07 |
| Una pasada a 15 cm y 0,45 m/s | Unas 47 µm húmedas en la línea central (≈ 16 µm secas de imprimación, ≈ 21 µm de acabado) | PI-03, PI-05, PI-08 |
| Una mano completa con 50 % de solape a 0,45 m/s | Espesor medio parecido al de la línea central de una pasada | PI-07, AP-01 |
| Manos para llegar al objetivo a 0,45 m/s | Imprimación: 1 (algo corta, ≈ 16 µm); acabado: unas 3 | PR-03, PR-06, PI-03 |
| Mancha del abanico a 15 cm | 22 × 5,5 cm | PI-05, PI-06 |
| Eficiencia de transferencia (pistola perpendicular, toda la mancha dentro de la pieza) | 70 % a 10 cm, 65 % a 15 cm, 60 % a 20 cm, 56 % a 25 cm | PI-08, AP-02 |
| Umbral de descuelgue | Imprimación: > 40 µm secas (114 húmedas); acabado: > 120 µm secas (267 húmedas) | EV-07, PR-03, PR-06 |
| Umbral de "sin cubrir" | Imprimación: < 2 µm secas; acabado: < 6 µm secas | EV-08 |

Una prueba sencilla con una pistola real para validar PI-03, PI-05 y PI-07: una pasada
sobre papel o chapa a 15 cm y 0,45 m/s (1 m en algo más de 2 s), y medir el ancho de la
banda y el espesor húmedo en el centro con una galga de peine.
