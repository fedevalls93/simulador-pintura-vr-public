# Base técnica del libro de pintura (para el simulador)

Resumen con **palabras propias** de los datos útiles del libro *Tratamiento y recubrimiento de superficies*
(Ediciones Paraninfo; PDF escaneado de 508 páginas, con prólogo de Mercedes-Benz España).
El PDF **no está en el repositorio** ni debe añadirse: es material con derechos de autor. Aquí solo hay
datos, cifras y la cita de dónde salen.

## Cómo leer las citas

- «ud. 3, p. 73» = unidad 3, **página impresa** del libro 73. La página del PDF es la impresa **+ 16**.
- El PDF es una imagen sin texto: se ha leído con OCR. Las cifras que conviene mirar a ojo en el libro están
  marcadas con ⚠ y recogidas en el apartado 9.
- **Alcance:** es un libro de **repintado de carrocería de automoción**, no de aeronáutica. No trae wash
  primer + epoxi + aparejo + poliuretano como sistema aeronáutico, ni espesores de esos productos. Sus fichas
  técnicas reproducidas son de pintura de automoción (PPG, Glasurit, etc.).
- Todo lo de este documento es **propuesta para validar por Fede**; no se ha cambiado nada en `data/`.

---

## 1. Estructura del libro y qué sirve al simulador

| Ud. | Título | Pág. inicio | Utilidad |
|---|---|---|---|
| 1 | Seguridad y salud laboral | 1 | Baja (EPI, residuos) |
| 2 | Equipo básico y maquinaria del área de pintura | 31 | **Alta**: aire comprimido, viscosímetro, filtros, cabina, secado |
| 3 | Pistolas aerográficas | 63 | **Alta**: tipos, boquillas, regulación, HVLP, defectos de pistola |
| 4 | Los abrasivos | 101 | Media (rugosidad y lijado entre capas) |
| 5 | La corrosión en el vehículo (fabricación) | 151 | Baja |
| 6 | Tratamientos anticorrosivos en reparación | 185 | Baja |
| 7 | El enmascarado | 217 | Baja |
| 8 | Las pinturas | 251 | **Alta**: composición, efectos, mono/bi/tri/cuatricapa |
| 9 | Imprimaciones | 277 | **Alta** |
| 10 | Materiales de relleno (masillas) | 293 | Baja (solo contexto) |
| 11 | Aparejos | 323 | **Alta** (incluye una ficha técnica completa) |
| 12 | El color (apreciación, colorimetría, ajuste) | 347 | Media (metalizados) |
| 13 | Procesos de reparación y pintado | 365 | **Alta**: proceso, regulación de pistola, secuencias |
| 14 | Estudio de defectos de la pintura | 399 | **Alta**: causas y soluciones |
| 15 | Reparación de pequeños desperfectos (pulido) | 419 | Media |
| 16 | Control de calidad | 429 | Media (viscosidad, espesor, poder cubriente; todo cualitativo) |
| 17 | La técnica del difuminado | 441 | **Alta**: presiones, manos y oreos de bi/tri/cuatricapa |
| 18 | Sistemas de personalización | 461 | Baja |
| 19 | Control del área de pintura | 479 | Baja |

---

## 2. Productos y sistemas de pintado

### 2.1 Fondos

- **Familias de fondo** (ud. 8, p. 268): masillas, aparejos e imprimaciones.
- **Imprimaciones** (ud. 9, pp. 283–285). Protegen la chapa contra la corrosión y dan anclaje.
  - Por secado: **1K** (normalmente aerosol, sin mezcla) y **2K** (con catalizador; las epoxi y las fosfatantes).
  - Por naturaleza: fosfatantes (*wash primer*), epoxi, de aerosol y para plásticos.
  - **Fosfatante/wash primer:** vale para acero, galvanizado y cincado, pero **no admite masilla de poliéster
    encima**: al endurecer, la masilla la ataca y se desprende (ud. 9, p. 284).
  - **Epoxi:** admite masilla encima, gran adherencia en acero, aluminio y plástico, buen relleno (ud. 9, pp. 284–285).
  - **Para plásticos:** película seca de muy pocas micras; no se lija (ud. 9, p. 285).
  - **Electrocincado:** capa de unas 10 µm (ud. 9, p. 283).
  - Mezcla genérica con catalizador 1:1 y reposo de 15–20 min antes de seguir (ud. 8, p. 269).
- **Aparejos** (ud. 11, pp. 324–327): aíslan masillas y fondos, nivelan y sirven de base al acabado.
  - Por secado: 1K (rápido pero poco usado) y 2K (mejor calidad y fácil de lijar).
  - Por sólidos: estándar, MS, HS y UHS. Estándar necesita 3–4 manos; UHS, una y media (ud. 11, p. 325).
  - Por la capa siguiente: **lijable** (lo habitual) y **húmedo sobre húmedo** (H/H), que conserva «poder
    mordiente» y no se lija si se repinta a tiempo (ud. 11, pp. 325–326).
  - Tipos: HS (relleno), polivalentes (se ajusta con diluyente), tintables (para colores poco cubrientes),
    selladores (aíslan incompatibilidades) e imprimación-aparejo (ud. 11, pp. 326–327).
- **Por qué va cada capa antes** (para revisar los `motivo_orden` de `data/sistemas/`):
  - el aparejo aísla la porosidad de la masilla y la acidez de la imprimación y evita rechupados y pérdida de
    brillo (ud. 11, p. 324);
  - el aparejo también protege la imprimación de los rayos UV (ud. 8, p. 269);
  - el wash primer no admite masilla de poliéster (ud. 9, p. 284);
  - sin aparejo/imprimación suficiente aparecen manchas y falta de cubrición (ud. 14, p. 403).

### 2.2 Acabados y efectos (ud. 8, pp. 270–273)

| Sistema | Capas en orden según el libro | Cita |
|---|---|---|
| **Monocapa** | Una sola pintura (2K, color liso con brillo directo) en todas las manos necesarias. Brillo limitado porque el color y el barniz van mezclados | ud. 8, p. 270 |
| **Bicapa** | 1) base de color (sólido, metalizado, perlado, o metalizado + perlado); 2) barniz que sella, da dureza y brillo | ud. 8, pp. 270–271 |
| **Tricapa** | 1) fondo de color, normalmente blanco; 2) capa de efecto con mica translúcida o aluminio; 3) barniz | ud. 8, p. 272 |
| **Cuatricapa** | 1) fondo negro; 2) barniz con aluminio; 3) barniz coloreado; 4) barniz protector | ud. 8, p. 273 |

- Tricapa y cuatricapa se describen **distinto** en ud. 13, p. 370 (ver apartado 8).
- Ejemplo real de cuatricapa con un sistema comercial (ud. 17, pp. 457–459): capa previa 2 manos; fondo 2 manos;
  tercera capa 2–4 manos según el tono; barniz 2 manos. Oreo «hasta mate» tras cada mano y 10 min extra tras la última.
- Secuencia general de una reparación completa (ud. 13, p. 382, tablas 13.2–13.4): limpieza → masilla →
  imprimación anticorrosiva (si falta) → aparejo → color → barniz.
- **Pigmentos de efecto** (ud. 8, pp. 255–257):
  - Metalizados: láminas de aluminio de «unas 5 µm» ⚠ que actúan como espejos; dan el *flop* o cambio de
    luminosidad según el ángulo. Se usan en multicapa porque en monocapa las láminas de la superficie se oxidan.
  - Perlados/mica: láminas de silicato de unas 40 µm, recubiertas de óxido de titanio (≈0,1–0,15 µm) o de hierro;
    el color cambia por interferencia según cuántas láminas atraviesa la luz.
  - Otros: óxido de hierro micáceo (10–15 µm), escamas de ftalocianina (≈25 µm).
  - Para ver el efecto: mucha luz, mirando de frente y luego de lado (ud. 8, p. 272).
- **Qué cambia el efecto al pintar** (tabla 17.2, ud. 17, p. 453 ⚠, legible en parte): más presión de aire →
  más efecto metálico y menos color; menos presión → más color. Humedad baja favorece el efecto y humedad alta
  el color. También influyen la boquilla, el diluyente (rápido/lento), la distancia y la velocidad.
- **Evolución** (ud. 8, p. 268, tablas 8.3 y 8.4 ⚠): nitrocelulósica 4–5 manos, sintética 3–4, acrílica 2–3
  (30–40 min en horno); transferencia: tradicional 30–40 %, medios sólidos hasta 50 %, altos sólidos hasta 65 %,
  HVLP hasta 85 %.

---

## 3. Números

Las fichas del libro son de **un producto de automoción concreto**; no son valores genéricos.

### 3.1 Espesores y manos

| Dato | Valor | Producto / contexto | Cita |
|---|---|---|---|
| Película de la base | 10–15 µm | Base al agua (Glasurit serie 90), ficha reproducida | ud. 13, p. 376 ⚠ |
| Manos de la base | 2 para cubrir + ½ para igualar el efecto | Misma ficha | ud. 13, p. 376 |
| Aparejo polivalente 2K | 25–35 µm por mano; una simple o una simple + una completa | Ficha PPG | ud. 11, p. 330 |
| Aparejo de relleno (misma ficha) | 1 fina + 2 completas ≈ 100–110 µm | Ficha PPG | ud. 11, p. 332 |
| Aparejo HS | hasta 200–300 µm secos | Genérico | ud. 11, p. 326 |
| Electrocincado | ≈ 10 µm | Genérico | ud. 9, p. 283 |
| Rugosidad admitida para pintar en bicapa | 5 µm (del lijado) | Genérico | ud. 4, p. 118 |
| Manos de barniz (cuatricapa de ejemplo) | 2 sobre toda la superficie | Sistema RM | ud. 17, pp. 457, 459 |

**No hay** espesor húmedo por mano, ni espesor seco del barniz, de la epoxi, del wash primer ni del esmalte.

### 3.2 Oreo, secado y repintado

| Dato | Valor | Cita |
|---|---|---|
| Base: oreo entre manos | ≈ 5 min, hasta que quede mate | ud. 13, p. 376 |
| Base: antes del barniz | 2–3 min hasta mate | ud. 13, p. 376 ⚠ |
| Aparejo polivalente: antes del acabado | 15 min | ud. 11, p. 330 |
| Aparejo polivalente: repintable | de 15 min a 5 días sin lijar; prelimpiar si pasan 8 h; lijado suave si pasan 3 días | ud. 11, p. 331 |
| Aparejo: secado forzado | 60 °C 30 min; infrarrojo onda media 5 min de evaporación + 10 min | ud. 11, pp. 331–332 |
| Aparejo: vida de la mezcla | 1 h a 20 °C | ud. 11, p. 330 |
| Imprimación para plásticos antes del aparejo | 10 min | ud. 11, p. 332 |
| Masilla de poliéster | trabajable ≈ 10 min; lijable a ≈ 30 min | ud. 8, p. 269 |
| Cabina (ejemplo de barniz) | 60 °C 25–30 min; infrarrojo onda corta 7 min; onda larga 10 min | ud. 17, p. 452 |
| Fases de la cabina | pintado → evaporación (la marca la ficha) → secado/enfriado | ud. 2, pp. 35–36 |
| Retirar la cinta | cuando la pintura acaba de evaporar | ud. 14, p. 405 |

### 3.3 Presiones

| Dato | Valor | Cita |
|---|---|---|
| Convencional: entrada / boquilla | 3,5–4 bar / 3,2–3,7 bar | ud. 3, pp. 66, 73, 90 |
| HVLP: entrada | ≈ 2,5 bar (p. 73) o «dos bares» (p. 66) ⚠ | ud. 3, pp. 66, 73 |
| HVLP: presión en la boquilla | 0,68–0,70 bar | ud. 3, pp. 73, 91 |
| Pistola de ejemplo (GTI) | 2,0 bar (29 psi) de entrada con gatillo apretado | ud. 3, p. 76 |
| Base al agua (ficha) | 1,3–1,4 mm y 2,0 bar ⚠ | ud. 13, p. 376 |
| Difuminado | 2 bar en pieza completa; 1,5 bar en la mano de transición; 1 bar en monocapa de parche; (Standox) 0,8 y 0,5 bar | ud. 17, pp. 444, 449–452, 457–459 |
| Prueba de calidad del aire | 0,8 bar durante 10 min | ud. 2, p. 53 |

### 3.4 Viscosidad y mezclas

| Dato | Valor | Cita |
|---|---|---|
| Medida | copa con orificio de **4 mm**, a 20 °C, tiempo de vaciado en segundos | ud. 2, p. 47; ud. 13, p. 379 |
| Aparejo polivalente | 16–18 s DIN 4 | ud. 11, p. 330 |
| Base al agua | 18–24 s DIN 4 | ud. 13, p. 376 ⚠ |
| Producto de lata | viene más espeso que lo que pide la pistola: hay que diluir | ud. 2, p. 47 |
| Aparejo polivalente | 2 : 1 : 0,5 en volumen (aparejo : catalizador : diluyente) | ud. 11, p. 330 |
| Base al agua (Glasurit 90) | 2 : 1 (100 % serie 90 + 50 % base de ajuste) | ud. 13, p. 376 |
| Sistema RM de cuatricapa | 100 base / 5 activador / 80 diluyente (60 si es efecto) | ud. 17, p. 458 |
| Masilla | 1–3 % de peróxido en peso | ud. 8, p. 269 |
| Catalizador/diluyente según temperatura | verano lento, primavera/otoño normal, invierno rápido | ud. 11, pp. 328, 337 |

### 3.5 Tolerancias

El libro casi no da tolerancias numéricas. Lo que hay:

- Solape: **aproximadamente la mitad** de la pasada anterior (ud. 13, pp. 381, 393).
- Mantener distancia, perpendicularidad y velocidad constantes; empezar antes de la pieza y acabar después
  (ud. 13, pp. 381, 393).
- Primera mano de aparejo: sobrepasa la zona reparada 5–10 cm; las siguientes manos, en un área menor
  (ud. 11, p. 339).
- Margen de enmascarado: ≈ 10 cm (ud. 11, p. 336).
- Tipos de mano: cargada, media o poco cargada (ud. 13, p. 381).

---

## 4. Pistolas y boquillas

- **Clasificación** (ud. 3, pp. 64–66): por proyección (airless, airmix, aire a presión), depósito (succión o
  gravedad), tamaño (estándar, retoques, estilo aerógrafo con línea de 0,8 mm), presión (convencional, híbrida,
  HVLP) y manejo (manual o automática). En repintado se usan sobre todo manuales HVLP de gravedad o succión.
- **Depósito** (ud. 3, p. 72): 1 l en succión, 0,61 l en gravedad, 0,45 l en retoques; la tapa tiene un respiradero.
- **Boquilla de aire** (ud. 3, pp. 67–68): orificio central (arrastra el producto) y orificios laterales de las
  orejetas (forman el abanico). El abanico debe ser simétrico, cubrir de forma homogénea y no provocar descuelgue.
  Con las orejetas paralelas al suelo se mueve la pistola en horizontal; en superficies grandes se ponen en vertical.
- **Pico de fluido y aguja** (ud. 3, pp. 69–70): el diámetro se da en mm. Depende de la viscosidad (más viscoso,
  pico mayor), del tipo de pistola (succión necesita más efecto Venturi) y del caudal. Hay que usar el pico que
  especifique el fabricante de la pintura. Ejemplo de pico/aguja: 1,00 mm; 1,20/1,30 mm; 1,40/1,60 mm.
  Conviene una pistola distinta para cada trabajo (aparejo, color, barniz, retoques).
- **Reguladores** (ud. 3, pp. 70–72):
  - Abanico cerrado = chorro cónico redondo; abierto = elipse achatada que facilita el solape. El abanico
    correcto es el más alargado posible sin que el centro se estreche.
  - Regulador de producto: limita el recorrido de la aguja; más abierto = más caudal.
  - Gatillo escalonado: primero aire, luego producto (evita la gota inicial) (ud. 3, p. 77).
- **Caudal** (cm³/min): depende de la presión de entrada, el diámetro del pico y la presión de pulverización en
  gravedad y succión (ud. 3, p. 75). **No da ningún valor de caudal ni anchura de abanico.**
- **Transferencia** (ud. 3, p. 75): depende de la distancia, la forma y tamaño de la pieza, temperatura y humedad,
  regulación, tipo de pistola, presión en boquilla y ventilación de la cabina.
  Convencional 30–40 % (ud. 3, p. 90); HVLP hasta 85 % (ud. 8, p. 268).
- **HVLP frente a convencional** (ud. 3, pp. 90–92):
  - pico normalmente de menor diámetro, más caudal de aire a menos presión;
  - distancia 10–15 cm (convencional, 25 cm);
  - menos rebote y más transferencia, pero **más riesgo de descuelgue**.
- **Cómo cambian depósito y atomización con la boquilla:** solo cualitativo. Más diámetro de pico y más
  presión = más caudal; demasiada presión da pulverizado seco y no mejora el acabado (ud. 3, p. 77; ud. 14, p. 406);
  se recomienda el abanico lo más abierto posible para pulverizar mejor (ud. 3, p. 77). **No hay ley numérica**
  (el simulador usa exponentes propios, `exponente_caudal_boquilla = 2`).
- **Regulación antes de pintar** (ud. 13, pp. 379–380): fijar presión contando la caída de la manguera; abrir
  producto y abanico; rociar a 10–15 cm en HVLP sobre una superficie de prueba y comprobar una elipse simétrica;
  con las orejetas verticales, rociar sin mover hasta que gotee y comprobar que el goteo es parejo; pasada de prueba y
  ajuste del producto.

---

## 5. Física y defectos

El libro no da umbrales numéricos (ni espesor húmedo máximo). Lo que dice:

- **Señal de que va a descolgar:** la pintura parece «vibrar» sobre la pieza mientras se aplica; cuidado en
  verticales, esquinas y manos cargadas (ud. 13, p. 393). Las esquinas acumulan pintura (ud. 13, p. 381).
- Mejor viscosidad **medida**: demasiado alta provoca piel de naranja (ud. 2, p. 47).

| Defecto | Causas según el libro | Corrección / prevención | Cita |
|---|---|---|---|
| **Descuelgue** | viscosidad, presión o distancia incorrectas; poco oreo entre capas; exceso de dilución | cortar la gota o lijar y pulir; si hay muchos, lijar y repetir la capa; corregir antes de la capa siguiente | ud. 14, p. 409 |
| **Piel de naranja** | viscosidad, presión o distancia incorrectas; poco oreo; capas demasiado cargadas | casi siempre basta pulir; si no, lijar y repetir | ud. 14, p. 409 |
| **Cráteres y ojos de pez** | silicona en el ambiente o la superficie; **agua en la red**; red de aire contaminada; incompatibilidades en el aparejo | desengrasar con antisilicona, revisar filtros del aire, pulir; si hace falta, lijar y sellar | ud. 14, p. 407 |
| **Burbujas** | espesor o viscosidad altos; humedad excesiva; temperatura muy baja o alta; cambio brusco al secar; producto caducado ⚠ | pulir si es leve; si no, lijar y repintar | ud. 14, p. 408 |
| **Ampollamiento** (ampollas cerradas, aparecen con el tiempo) | sales, restos de fosfatado o humedad en el soporte | quitar hasta la capa dañada, pasivar y rehacer | ud. 14, p. 407 |
| **Falta de cubrición / velado** | pocas manos; aparejo inadecuado; aplicación irregular; poco oreo | rehacer el acabado; usar aparejo tintable | ud. 14, p. 405 |
| **Pulverizado seco** | presión muy alta; distancia excesiva; enmascarado | matizar y pulir; ajustar presión y distancia | ud. 14, p. 406 |
| **Falta de brillo / velado** | limpieza incorrecta; presión de aplicación insuficiente; oreo insuficiente; infrarrojos mal usados ⚠ | pulir; si no, lijar y repetir | ud. 14, p. 408 |
| **Cuarteado** | demasiado espesor; diluyente erróneo; exceso de activador | lijar y repintar | ud. 14, p. 412 |
| **Arrugado** | incompatibilidad con la capa de debajo; manos muy cargadas | lijar; sellar y repintar | ud. 14, p. 412 |
| **Pelado / desconchado** | falta de adherencia; espesor excesivo; superficie fría o caliente | lijar y repetir | ud. 14, p. 404 |

Defectos de la pistola (ud. 3, pp. 88–89): pulverización intermitente (poco producto, presión baja, pico flojo),
abanico defectuoso (boquilla o pico sucios) y aguja que no cierra (suciedad, prensaestopas apretado).

---

## 6. Instalación de aire y rutina previa

### 6.1 Instalación (ud. 2, pp. 38–39, 52–54; ud. 3, p. 93)

- Cadena: compresor → secador por refrigeración → acumulador → red → bajantes → grupo de tratamiento → manguera.
- Un metro cúbico de aire de taller puede llevar hasta 140 millones de partículas; el agua y el aceite
  provocan manchas, mala adherencia y burbujas.
- **Grupo de tratamiento junto a cada puesto:** manómetro regulador y filtro que retiene partículas de más de
  0,01 µm, agua y aceite; el filtro centrífugo separa agua y aceite. Evita mangueras largas (caída de presión).
- Mangueras antiestáticas, sin silicona, aptas para la temperatura de la cabina y solo para pistolas.
- **Mínimos para HVLP** (ud. 3, p. 93): compresor de más de 5 CV por pistola; caída en red de 0,5–1 %; tuberías
  de ½" o más; manguera de 8–10 mm de interior; conexiones con más de 700 l/min; filtros de más de
  2500 l/min; filtrado mínimo 8 µm, recomendado 0,01 µm ⚠; sin estrechamientos.
- **Control de calidad del aire** (ud. 2, pp. 53–54): membrana a 0,8 bar durante 10 min y se mira con lupa.
- **Filtro de pintura** al llenar el depósito: tamices de 90 a 220 µm; uno fino retiene el aluminio de los
  metalizados (ud. 2, p. 53).

### 6.2 Rutina antes de pintar

1. Elegir boquilla, pico y aguja según viscosidad y ficha técnica (ud. 3, p. 77).
2. Comprobar juntas y piezas desmontables; purgar la pistola con disolvente.
3. Preparar y filtrar el producto según el fabricante; dejar reposar para que salgan las burbujas (ud. 13, p. 371).
4. Medir viscosidad con copa a 20 °C si hay dudas (ud. 2, p. 47).
5. Conectar al aire y regular la presión: en HVLP, con el comprobador en boquilla (ud. 3, pp. 91–92).
6. Abanico y producto abiertos; comprobar la elipse y el reparto (ud. 13, pp. 379–380).
7. Probeta en las mismas condiciones que la pieza (ud. 13, p. 371).
8. Vehículo/pieza a tierra, gamuza atrapapolvo justo antes (ud. 13, p. 372).
9. Pintar con reglas básicas: distancia, velocidad, perpendicularidad, solape de la mitad, arrancar y parar fuera
   de la pieza, respetar el oreo (ud. 13, p. 381).
10. Limpiar la pistola nada más acabar (ud. 3, p. 77).

---

## 7. Discrepancias con `data/` y `valores-pendientes-validar.md`

No se ha cambiado `data/`. «Actual» = lo que hay hoy.

| # | Parámetro | Valor actual | Valor del libro | Pág. libro |
|---|---|---|---|---|
| 1 | Distancia óptima | **Aplicado (15 nov 2026):** 10–15 cm óptima; 8–20 cm aceptable (antes 15–20 y 12–25) | HVLP 10–15 cm (convencional 25 cm) | ud. 3, pp. 91, 92; ud. 13, p. 379 |
| 2 | Eficiencia de transferencia | 65 % base (pistola de serie) | HVLP hasta 85 %; convencional 30–40 %; altos sólidos 65 % | ud. 8, p. 268; ud. 3, p. 90 |
| 3 | Presión HVLP | 2,0 recomendada (rangos 1,7–3,0 según producto) | ≈ 2,5 de entrada y 0,68–0,70 en boquilla | ud. 3, pp. 66, 73, 91 |
| 4 | Base bicapa: espesor seco | 17,5 µm (15–20) | 10–15 µm (base al agua) | ud. 13, p. 376 |
| 5 | Base bicapa: manos | 2 | 2 + ½ para igualar el efecto | ud. 13, p. 376 |
| 6 | Base: repintado mínimo antes del barniz | 15 min | 2–3 min hasta mate | ud. 13, p. 376 |
| 7 | Aparejo: espesor seco | 57 µm (38–76), 2 manos | 25–35 µm por mano; 100–110 µm como relleno (1 fina + 2 completas) | ud. 11, pp. 330, 332 |
| 8 | Aparejo: boquilla | solo 1,4 mm | 1,2–1,3 mm | ud. 11, p. 330 |
| 9 | Aparejo: mezcla y viscosidad | 3 : 1; Ford 4 18 ± 4 s | 2 : 1 : 0,5; DIN 4 16–18 s; vida 1 h | ud. 11, p. 330 |
| 10 | Aparejo: ventana de repintado | mín. 2 h, máx. 24 h | 15 min a 5 días sin lijar (es polivalente/H-H) | ud. 11, p. 331 |
| 11 | Imprimaciones: oreo | wash 5 min, epoxi 10 min | 15–20 min (genérico) | ud. 8, p. 269 |
| 12 | Imprimaciones: mezcla | wash 4 : 1 + 50 % diluyente; epoxi 3 : 1 | 1 : 1 con catalizador (genérico) | ud. 8, p. 269 |
| 13 | Tipo de copa de viscosidad | Ford 4 (`viscosidad_ford4_s`) | copa de 4 mm (DIN 4) a 20 °C | ud. 2, p. 47; ud. 11, p. 330 |
| 14 | Boquillas montables | 1,2 · 1,3 · 1,4 · 1,5 · 1,7 · 2,0 | el ejemplo de pico/aguja habla de 1,0 · 1,2/1,3 · 1,4/1,6 | ud. 3, p. 70 |
| 15 | Piel de naranja | solo distancia, velocidad y presión baja | también viscosidad alta, poco oreo y capas cargadas | ud. 14, p. 409; ud. 2, p. 47 |
| 16 | Burbujas | no modeladas | espesor/viscosidad altos, humedad y temperatura | ud. 14, p. 408 |
| 17 | Cuatricapa | no existe en `data/sistemas/` | sí, con 4 capas | ud. 8, p. 273; ud. 17, pp. 457–459 |

Coinciden: solape 50 % (pp. 381, 393), perpendicularidad, empezar y parar fuera de la pieza, 2 manos de barniz,
oreo de la base ≈ 5 min, orden y tipo de capas del tricapa (ud. 8) y 2,0 bar de la pistola de ejemplo.

---

## 8. Dudas y contradicciones dentro del libro

- Presión de entrada HVLP: «dos bares» (ud. 3, p. 66) frente a «próximas a 2,5 bar» (ud. 3, p. 73).
- Tricapa y cuatricapa: ud. 8 (pp. 272–273) las describe con fondo de color/negro + efecto + barniz; ud. 13
  (p. 370) habla de fondo + barniz coloreado + barniz, y para cuatricapa añade barniz con partículas de efecto
  en otro orden.
- Tabla 2.4 del control del aire (ud. 2, p. 54): asocia los **cráteres** en la membrana con «partículas secas no
  adhesivas», lo que choca con ud. 14 (p. 407: silicona y agua en la red). Parece error de la tabla.
- Aluminio de los metalizados: «unas 5 µm» en el texto (p. 256) y una figura con 10–15 µm (p. 255).
- Difuminado de ejemplo con segunda mano a **3 bar** (ud. 17, p. 454), por encima de lo habitual en HVLP y de
  los 2 bar del resto del capítulo.
- Transferencia HVLP «hasta 85 %» (p. 268), mucho más alta que la que usa el simulador y sin respaldo en ud. 3.
- Filtrado de aire «mínimo 8 µm, recomendable 0,01 µm» (p. 93): salto de tres órdenes de magnitud.
- **Burbujas por agua**: el libro no las atribuye al agua en la red (eso lo dice de los cráteres, p. 407);
  las atribuye a espesor, viscosidad, humedad y temperatura (p. 408).

---

## 9. Huecos y cifras por revisar

**Huecos** (el libro no lo da):

- Espesor húmedo y seco por mano de barniz, epoxi, wash primer y esmalte monocapa.
- Espesor húmedo máximo antes del descuelgue (solo señales cualitativas).
- Caudal (ml/min) y ancho de abanico por boquilla; relación diámetro de boquilla–depósito.
- Tolerancias de velocidad, ángulo y espesor; presiones mínima y máxima por producto.
- Oreo y repintado del barniz y del esmalte (solo «hasta mate»).
- Todo lo aeronáutico.

**Cifras con OCR dudoso (⚠) para mirar en la página impresa:** ud. 13 p. 376 (ficha de la base: boquilla,
presión, oreo y viscosidad); ud. 8 p. 268 (tablas 8.3 y 8.4); ud. 2 p. 54 (tabla 2.4); ud. 17 p. 453 (tabla 17.2);
ud. 3 p. 93 (filtros y caudales); ud. 3 p. 76 (tabla 3.2); ud. 17 p. 454 (3 bar); ud. 8 pp. 255–256 (tamaños
de pigmentos); ud. 13 p. 371 (tamiz 160–240); ud. 14 p. 408 (reparto de causas entre «burbujas» y
«falta de brillo», que en el escaneo salen en dos columnas mezcladas).
