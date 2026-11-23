# Valores pendientes de validar (Fede)

Todos los valores de `data/` marcados `PENDIENTE VALIDAR (Fede)`, en una sola lista, para
revisarlos de una vez. Son **114 filas** (algunas filas agrupan campos que van juntos, como un mínimo y un
máximo; las de producto agrupan todos los valores de una ficha).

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

## 1. Productos — `data/productos/` (hojas técnicas, 9 nov 2026)

Seis productos, cada uno con una hoja técnica real publicada (el enlace de cada valor está en
los comentarios de su fichero). El alumno **solo ve el nombre genérico**: las marcas están
únicamente en los comentarios. Los sólidos en volumen, cuando la hoja no los da, se **deducen**
del rendimiento teórico (m²/l a un espesor seco): sólidos = espesor × rendimiento ÷ 1000.

| ID | Producto (lo que ve el alumno) · fichero | Espesor seco objetivo (mín–máx) · manos | Sólidos | Boquillas · presión de entrada | €/l · COV | Hoja técnica de la que sale | Tu valor |
|---|---|---|---|---|---|---|---|
| PR-01 | *Anclaje wash primer 2K* · `anclaje_wash_primer.tres` | 8 µm (6–10) · 1 mano fina | 12 % (dato de la hoja) | 1,2–1,6 mm · 2–3 bar (rec. 2,0) | 35 € (estimado) · 780 g/l | [Celerol Wash-Primer 913-21](https://epawebapp.epa.ie/licences/lic_eDMS/090151b280727973.pdf) (AMS 3095 / MIL-C-8514); contraste: [PPG 2K Wash Primer](https://www.nonpaints.com/en/ppg-2k-wash-primer), [Glasurit 283-150](https://techinfo.glasurit.com/en_UK/PKW/Chapter_G/GG/283-150.pdf) | |
| PR-02 | *Imprimación epoxi 2K* · `imprimacion_epoxi.tres` | 20 µm (15–23) · 1 mano cerrada | 59 % (deducido: 23,6 m²/l a 25 µm) | 1,2–1,4 mm · 2–2,5 bar (rec. 2,0) | 45 € · 340 g/l | [10P20-13, AkzoNobel Aerospace](https://asc.brand.akzonobel.com/m/3b0b4b3ccb3b1afb/original/10P20-13_tds_en-pdf.pdf); precio: [kit de 224,58 $ en Skygeek](https://skygeek.com/akzonobel-10p20-13-primer-coating-gallon.html) | |
| PR-03 | *Aparejo 2K de alto espesor* · `aparejo_2k.tres` | 57 µm (38–76) · 2 manos | 51 % (deducido: 20,44 m²/l a 25 µm) | 1,4 mm · 2–2,5 bar (rec. 2,0) | 30 € (estimado) · 420 g/l | [20P20-3, AkzoNobel Aerospace](https://asc.brand.akzonobel.com/m/35aa5f82cdfd73a1/original/20P20-3_tds_en-pdf.pdf); contraste: [aparejo 4:1 de U-POL](https://u-pol.com/wp-content/uploads/S2021G-3-TDS-AU.pdf) | |
| PR-04 | *Base bicapa (color)* · `base_bicapa.tres` | 17,5 µm (15–20) · 2 manos | 16 % (deducido: 210–300 ft²/gal a 1 mil → 13–19 %) | 1,3–1,5 mm · 1,7–2,2 bar (rec. 2,0) | 70 € (estimado) · 865 g/l (los 420 g/l de la UE para repintado) | [35 Basecoat, BASF/Baslac](https://techinfo.baslac.com/NA/TDS/en/35%20Basecoat%20Metallic_Solid.pdf); boquillas y presión: [Basecoat SB MM 120](https://msp.images.akzonobel.com/prd/dh/aidlsn/documents/l5.1.04_basecoat_sb_mm_120_apac_0.pdf) | |
| PR-05 | *Barniz 2K* · `barniz_2k.tres` | 55 µm (50–60) · 2 manos (una fina y una completa) | 60 % (deducido: 10–12 m²/l para 50–60 µm) | 1,2–1,3 mm · 2–2,2 bar (rec. 2,0) | 29 € · 420 g/l | [2K-HS-Klarlack CC 6, Mipa](https://www.mipa-paints.com/fileadmin/product/gb/pi/lm/Mipa_2K-HS-Klarlack_CC_6_EN.pdf); contraste: [4CR 7265](https://ressources.carross.eu/62f89bda32978c08ab6a5546b3e1538c/7265_eng(1).pdf), [288 HS](https://msp.images.akzonobel.com/prd/dh/aidlsn/documents/l1.05.28_2k_pu_clearcoat_288hs_apac.pdf); precio: [nonpaints.com](https://www.nonpaints.com/es/crop-2k-barniz-de-alto-brillo-ultra-alto-solido-lata-5-litros) | |
| PR-06 | *Esmalte monocapa 2K* · `acabado_poliuretano.tres` | 60 µm (51–76) · 2 manos (la hoja dice 2–3) | 55 % (deducido: 22 m²/l a 25 µm) | 1,2–1,4 mm · 2–2,5 bar (rec. 2,0) | 70 € (estimado) · 420 g/l | [Eclipse Gloss, AkzoNobel Aerospace](https://asc.brand.akzonobel.com/m/4f02d6eddf1db38f/original/Eclipse-Gloss_tds_en-pdf.pdf); contraste: [Aerodur 5500 Gloss](https://asc.brand.akzonobel.com/m/692d284bac9da170/original/Aerodur-5500-Gloss_tds_en-pdf.pdf) | |

**Qué cambia respecto a CLAUDE.md:** la epoxi pasa de 15–25 a **15–23 µm** (objetivo 20 µm, igual) y
sus sólidos de 35 a 59 %; el monocapa pasa de 50–75 a **51–76 µm** (objetivo 60 µm, igual) y sus
sólidos de 45 a 55 %. Los sólidos altos (los productos aeronáuticos son «high solids» y de bajo
COV) hacen que hagan falta menos micras húmedas: epoxi 34 µm húmedas (antes 57), monocapa 109 (antes 133).

**Datos de la hoja técnica que no tienen campo propio** (van como `metadata/…` en cada ficha; los
lee el test de calibración y se muestran en el manual): viscosidad de pulverización, relación de
mezcla, oreo entre manos, distancia de la pistola y la boquilla con la que se calibra.

| Producto | Viscosidad | Mezcla (en volumen) | Oreo entre manos | Boquilla de calibración |
|---|---|---|---|---|
| Anclaje wash primer | ISO 4 mm: 20–35 s | 4 : 1 + 50 % de diluyente (PPG: 1 : 1) | 5–10 min (PPG); repintable a los 30–60 min | 1,5 mm |
| Imprimación epoxi | Ford 4: 12–16 s (ISO 4: 21–30 s) | 3 : 1 (diluyente opcional); inducción 30 min | una sola mano; repintable con acabado a las 5 h | 1,2 mm |
| Aparejo 2K | Ford 4: 18 ± 4 s | 3 : 1 | 15 min (de inicio de mano a inicio de la siguiente) | 1,4 mm |
| Base bicapa | Ford 4: 18–22 s | 2 : 1 con diluyente | 2–10 min, hasta que quede mate | 1,4 mm |
| Barniz 2K | DIN 4: 19–22 s | 2 : 1 (0–5 % de diluyente) | 1–10 min | 1,3 mm |
| Esmalte monocapa 2K | Ford 4: 15–23 s | 2 : 1 : 1 | 15–120 min según el diluyente | 1,4 mm |

La **distancia de la pistola** no la da ninguna hoja de producto: se usa la de las HVLP del libro de pintura
(10–15 cm; ud. 3, pp. 91–92; ud. 13, p. 379; antes 15–20 cm, la del taller de CLAUDE.md). Las hojas de las pistolas HVLP dan 10–21 cm (SATAjet 5000 B, recomendada 10–15 cm).

**Precios:** solo tienen fuente pública la epoxi (kit de 1,25 gal por 224,58 $) y el barniz (barniz
UHS de 5 l + endurecedor de 2,5 l, 217 € sin IVA por 7,5 l). El resto son **estimaciones** de lo que
cuesta ese tipo de producto mezclado; dímelos tú si tienes los de tu proveedor.

## 2. Pistolas — `data/pistolas/`

Datos de pistolas HVLP de gravedad reales (enlaces en los comentarios de cada ficha):

| Pistola real | Boquillas | Presión | Caudal | Abanico |
|---|---|---|---|---|
| [JAT-500 HVLP](https://www.manualslib.com/manual/2445710/Jet-Jat-500.html?page=6) | 1,3 mm | 2 bar (28 psi) | 170 cc/min | 280 mm (máx.) |
| [Iwata LPH-400 LVX/LVB/LVC](https://www.manualsdir.com/manuals/317587/anest-iwata-lph400-lvx.html) | 1,2–1,8 mm | 1,0–1,1 bar (0,7 bar en la boquilla de aire) | 90–190 ml/min (1,3 mm: 95–120) | 320–335 mm |
| [Iwata Wider1 1,3](https://www.jbtools.com/anest-iwata-10030-wider-1-gravity-spray-gun/) | 1,3 mm | 2,4 bar | 160 ml/min | 175 mm |
| [SATAjet 5000 B HVLP](https://totalfinishingsupplies.com/collections/sata-applying/products/satajet%C2%AE-5000-b) | 1,3 mm | 2,0 bar (máx. homologado) | no publicado | no publicado; distancia 10–21 cm |

Las hojas dan el abanico **máximo** y casi nunca la distancia a la que se mide.

| ID | Campo | Valor actual | Qué significa | Origen | P | Tu valor |
|---|---|---|---|---|---|---|
| PI-01 | `tipo` | `"HVLP de gravedad"` | Solo el nombre que se muestra; no cambia ningún cálculo. | CLAUDE.md | A | |
| PI-02 | `diametro_boquilla_mm` | `1.3` (1,3 mm) | Boquilla de serie. Pegado a la pieza, el abanico nunca es más estrecho que la boquilla. | CLAUDE.md | B | |
| PI-03 | `caudal_maximo_ml_min` | `135.0` (135 ml/min; antes 200) | Pintura que sale con el gatillo a fondo, la aguja abierta y la boquilla de serie. Es lo que más cambia el espesor: el doble de caudal, el doble de espesor. **Las pistolas reales dan 90–190 ml/min** (Iwata LPH-400 con boquilla de 1,3: 95–120). Se bajó de 200 a 135 al pasar la distancia óptima de 15–20 a 10–15 cm: más cerca el abanico es más estrecho y llega más pintura por pasada, y con 200 la velocidad correcta habría subido un 50 % (epoxi 0,9 m/s). Con 135 se queda donde estaba (ver «Calibración» abajo). | Provisional (calibrado) | A | |
| PI-04 | `distancia_referencia_m` | `0.15` (15 cm) | Distancia a la que se miden la anchura del abanico (PI-05) y la eficiencia base (PI-08). | Provisional | B | |
| PI-05 | `anchura_abanico_m` | `0.18` (18 cm; antes 22 cm) | Anchura del abanico a 15 cm (24 cm a 20 cm; el real máximo es de 175–335 mm). Más ancho = franja más ancha y menos espesor por pasada. **Se ha estrechado** de 22 a 18 cm para que el espesor por mano cuadre con las hojas técnicas. | Provisional (calibrado) | A | |
| PI-06 | `relacion_aspecto_abanico` | `0.25` | Alto / ancho de la mancha del abanico: a 15 cm, 18 × 4,5 cm. | Provisional | B | |
| PI-07 | `sigma_relativa_abanico` | `0.4` | Cómo se reparte la pintura dentro del abanico: más bajo = más cargada en el centro; más alto = más repartida hasta los bordes. | Provisional | B | |
| PI-08 | `eficiencia_transferencia_base` | `0.65` (65 %) | Fracción de la pintura que llega a la pieza a 15 cm y perpendicular. También es la eficiencia «perfecta» del apartado *eficiencia* de la nota. | Provisional | A | |
| PI-09 | `hvlp_gravedad_economica_1_3.tres` (otra pistola) | 115 ml/min (**valor ajustado**, no el 170 del JAT-500) · abanico 17 cm a 15 cm · eficiencia 60 % | Pistola económica (basada en la JAT-500, cuya hoja da 170 cc/min). Para usarla: `pistola_id` en `data/sesion/por_defecto.tres`. El caudal se ajustó en la misma proporción que PI-03 (200 → 135) al pasar a 10–15 cm: **no es el dato de la hoja**. Con ella la velocidad correcta baja a 0,34–0,42 m/s. | Ajustado (no es dato de la JAT-500) | B | |
| PI-10 | `boquillas_disponibles_mm` (las dos pistolas) | 1,2 · 1,3 · 1,4 · 1,5 · 1,7 · 2,0 | Las que se pueden montar. 1,2–1,5 son las de las hojas técnicas; 1,7 y 2,0 quedan grandes para todos los productos (descuelgan antes). Antes: 1,0 · 1,3 · 1,4 · 1,7 · 2,0. | Provisional | B | |

### Calibración: cómo cuadra el espesor con la velocidad

Una mano con 50 % de solape a distancia óptima (12,5 cm) deja `caudal × eficiencia ÷ (velocidad ×
separación entre pasadas)` de espesor húmedo. Con la pistola de serie, boquilla de cada producto,
esa velocidad sale entre **0,40 y 0,51 m/s** (la «correcta» está dentro de los 0,3–0,6 m/s de
CLAUDE.md):

| Producto | Espesor húmedo por mano | Boquilla | Velocidad que da el espesor de la ficha |
|---|---|---|---|
| Anclaje wash primer | 67 µm | 1,5 mm | 0,40 m/s |
| Imprimación epoxi | 34 µm | 1,2 mm | 0,51 m/s |
| Aparejo 2K | 56 µm | 1,4 mm | 0,42 m/s |
| Base bicapa | 55 µm | 1,4 mm | 0,43 m/s |
| Barniz 2K | 46 µm | 1,3 mm | 0,44 m/s |
| Esmalte monocapa 2K | 55 µm | 1,4 mm | 0,43 m/s |

Con la pistola económica la velocidad correcta es 0,34–0,42 m/s. **Antes de bajar la distancia óptima a 10–15 cm** (15 nov 2026)
las cifras de esta tabla eran las mismas con caudal 200 y distancia 17,5 cm. **Antes de las hojas técnicas** (caudal 200, abanico 22 cm, sólidos
35 y 45 %) una mano a 0,45 m/s daba 12,7 µm secas de epoxi (objetivo 20) y 16,4 µm de acabado por mano.

**Lo que no se ha podido calibrar solo con datos** (hace falta código, no se ha tocado):

1. ~~Manos, oreo entre manos y aspecto por tipo de producto~~: **resuelto en la Fase 2** (11 nov 2026).
   Ahora son de cada producto (sección 8): el barniz orea en 3 min, el esmalte en 15, y el aparejo y la
   base se dibujan mate.
2. **La presión de entrada es de cada producto, pero también de cada pistola**: las Iwata LPH-400
   trabajan con 1,0–1,1 bar y las hojas de producto piden 2–2,5 bar para una HVLP convencional. El
   simulador no tiene presión por pistola, así que no hay ficha de pistola de bajo volumen: con
   120 ml/min, además, habría que pasar a 0,2 m/s.
3. **El menú de producto solo admite 3 productos por pieza** (con 6 mide 975 px y el panel tiene
   800). Cada pieza ofrece los suyos + uno más: panel plano + wash primer, carenado + barniz,
   remachado + aparejo, alerón + base bicapa.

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
| EV-01 | `distancia_optima_min_m` / `distancia_optima_max_m` | `0.1` / `0.15` (10–15 cm; antes 15–20) | Distancia óptima: puntúa entera y sale en verde. Es también la distancia con la que se calcula la velocidad correcta (`metadata/distancia_pistola_cm` de cada producto, 10–15 cm). | Libro de pintura (ud. 3, pp. 91–92; ud. 13, p. 379) | A | |
| EV-02 | `distancia_aceptable_min_m` / `distancia_aceptable_max_m` | `0.08` / `0.2` (8–20 cm; antes 12–25) | Distancia aceptable: sale en ámbar y puntúa la mitad (EV-16). Fuera de aquí, rojo y 0. | Libro de pintura (mismas páginas) | A | |
| EV-03 | `velocidad_tolerancia_pct` (la velocidad correcta se calcula, no se escribe) | `30.0` (± 30 %) | Anchura de la ventana de velocidad óptima «sin nivel» (tests y herramientas): la velocidad correcta ± 30 %. La velocidad correcta es la que deposita el espesor objetivo por mano con el equipo de la práctica (con el de serie: wash 0,30 · epoxi 0,60 · aparejo 0,36 · base 0,37 · barniz 0,44 · monocapa 0,37 m/s). Antes eran 0,3–0,6 m/s fijos. | Provisional | A | |
| EV-04 | `solape_objetivo_pct` | `50.0` (50 %) | Solape ideal entre una pasada y la anterior. | CLAUDE.md | A | |
| EV-05 | `solape_tolerancia_pct` | `15.0` (±15 %) | Un solape entre 35 % y 65 % cuenta como correcto. La puntuación baja hasta 0 al llegar a 20 % o a 80 %. | Provisional | A | |
| EV-06 | `angulo_maximo_grados` | `10.0` (±10°) | Inclinación máxima respecto a la perpendicular de la pieza. | CLAUDE.md | A | |
| EV-07 | `factor_descuelgue` | `2.0` | Hay descuelgue donde la película **húmeda** de una mano pasa de 2 × la húmeda objetivo de una mano, en una superficie vertical (en una tumbada hace falta más y con un producto poco viscoso menos: FA-11 a FA-13). También decide dónde cae el descuelgue en la pieza. Es física: no cambia con el nivel ni con el tipo de mano. | CLAUDE.md | A | |
| EV-08 | `fraccion_sin_cubrir` | `0.1` (10 %) | "Sin cubrir" = menos del 10 % del espesor objetivo: menos de 2 µm de imprimación o de 6 µm de acabado. | Provisional | A | |
| EV-09 | `area_minima_defecto_cm2` | `2.0` (2 cm²) | Una mancha más pequeña no se cuenta como defecto (sí cuenta en los porcentajes de espesor). | Provisional | A | |
| EV-10 | `penalizacion_defectos` | descuelgue `0.5`, exceso de espesor `0.2`, falta de espesor `0.2`, sin cubrir `0.4`, piel de naranja `0.15`, pulverizado seco `0.25` | Lo que resta del apartado *defectos* (que va de 0 a 1) un defecto de gravedad máxima en una zona de peso 1. Se multiplica por la gravedad (0–1) y por el peso de la zona: un descuelgue grave en los remaches (peso 2) deja el apartado en 0. | Provisional | A | |
| EV-11 | `tiempo_parada_causa_s` | `0.5` (0,5 s) | Si la pistola estuvo parada al menos 0,5 s encima de un defecto, la causa que se da es "te paraste". | Provisional | A | |
| EV-12 | `pasadas_excesivas` | `3` | 3 pasadas o más sobre el mismo sitio → causa "demasiado solape". | Provisional | A | |
| EV-13 | `peso_espesor` / `peso_uniformidad` / `peso_tecnica` / `peso_eficiencia` / `peso_defectos` | `0.3` / `0.15` / `0.35` / `0.1` / `0.1` | Peso de cada apartado en la nota (30 / 15 / 35 / 10 / 10 %; antes 35 / 20 / 25 / 10 / 10). | Provisional (Fase 2) | A | |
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
| AP-07 | ~~`tiempo_oreo_imprimacion_s`~~ | — | **Quitado en la Fase 2:** el brillo húmedo dura lo que el oreo de cada producto (FA-02). | — | — | |
| AP-08 | ~~`espesor_cubricion_imprimacion_um`~~ | — | **Quitado en la Fase 2:** cada producto tiene su poder cubriente (FA-04). | — | — | |
| AP-09 | `rugosidad_seca_imprimacion` | `0.6` | Brillo de la imprimación seca: 0 = espejo, 1 = mate total. Casi mate. | Provisional | C | |
| AP-10 | ~~`tiempo_oreo_acabado_s`~~ | — | **Quitado en la Fase 2** (FA-02). | — | — | |
| AP-11 | ~~`espesor_cubricion_acabado_um`~~ | — | **Quitado en la Fase 2** (FA-04). | — | — | |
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
| DI-01 | `dificultad/facil.tres`, `medio.tres`, `dificil.tres` | distancias, ángulo | ver la tabla del manual (2.2 bis). Distancias (óptima / aceptable): Fácil 8–17 / 6–23 cm · Medio 10–15 / 8–20 · Difícil 10–15 / 9–18 (antes 13–22 / 10–28 · 15–20 / 12–25 · 15–20 / 13–23) | Lo que es correcto en cada nivel. *Medio* = los de CLAUDE.md. Fácil y Difícil se movieron igual que Medio. | A |
| DI-02 | los mismos | `solape_tolerancia_inferior_pct` / `_superior_pct` | 25/30 · 25/30 (antes 15/20) · 10/12 | Margen del solape (objetivo 50 %) por debajo y por encima sin perder nota. | A |
| DI-03 | los mismos | `factor_tolerancia_espesor` | 2 · 1,77 (antes 1,5) · 1 | Anchura de la tolerancia de espesor respecto a la ficha: Fácil permisivo, Medio razonable, Difícil = la hoja técnica. Antes 1,5 · 1 · 0,8. | B |
| DI-04 | los mismos | `factor_penalizacion_defectos`, `area_minima_defecto_cm2`, `longitud_minima_chorrera_m` | 0,6/4 cm²/10 mm · 0,6/4 cm²/10 mm (antes 1/2/5) · 1,4/1/3 | Lo que restan defectos y chorreras y lo que cuenta como tal. | B |
| DI-05 | los mismos | `velocidad_tolerancia_pct` | 45 · 44 (antes 30) · 20 | Anchura de la ventana de velocidad óptima: ± este % de la velocidad correcta (en proporción, no en m/s fijos). Sustituye a `velocidad_optima_min_m_s` / `_max_m_s` (0,25–0,70 · 0,30–0,60 · 0,35–0,55). | A |
| DI-06 | los mismos | `factor_penalizacion_uniformidad` | 0,4 · 0,401 (antes 0,7) · 1 | Cuánto resta la falta de uniformidad (1 = lo de `coeficiente_variacion_maximo`, EV de la nota): en Fácil y Medio resta menos. | A |
| SE-01 | `sesion/por_defecto.tres` | `dificultad_por_defecto` / `dificultad_tutorial` | `facil` / `facil` | Nivel con el que empieza el menú (antes Medio) y nivel con el que se evalúa **siempre** el tutorial. | A |
| TU-01 | `tutorial/por_defecto.tres` | paso 4: `nota_minima` / `porcentaje_en_tolerancia_minimo` / `porcentaje_sin_cubrir_maximo` | 5 / 0 (no se mira) / 10 % | La pieza entera se supera con nota 5 o más y como mucho un 10 % sin cubrir. Antes: nota 5, 60 % en tolerancia y 5 % sin cubrir. | A |
| CH-01 | `evaluacion/por_defecto.tres` | `puntos_chorrera` / `puntos_chorrera_por_cm` / `puntos_chorreras_maximo` | 0,3 / 0,1 / 2 | Cada chorrera resta 0,3 puntos más 0,1 por cm; como mucho 2 entre todas (antes 0,15 por cm y 3 como mucho). | A |
| CH-02 | `evaluacion/por_defecto.tres` | `solape_tolerancia_superior_pct` | 20 | Margen por encima del 50 % sin nivel (tests, herramientas). | C |
| EQ-01 | `productos/*.tres` | `boquillas_adecuadas_mm` | ver sección 1 (p. ej. epoxi 1,2–1,4; monocapa 1,2–1,4; aparejo 1,4) | Boquillas de la hoja técnica. Con otra, chorrea antes. | A |
| EQ-02 | `productos/*.tres` | `presion_minima_bar` / `_maxima_bar` / `_recomendada_bar` | ver sección 1 (casi todos 2,0–2,5 con 2,0 recomendada; base 1,7–2,2; wash 2–3) | Rango de presión del producto (manómetro en verde). | A |
| EQ-03 | `pistolas/*.tres` | `boquillas_disponibles_mm` / `exponente_caudal_boquilla` | 1,2 · 1,3 · 1,4 · 1,5 · 1,7 · 2,0 / 2 | Boquillas que se pueden montar; el caudal crece con la sección. | B |
| EQ-04 | `ajustes_pintura/por_defecto.tres` | `factor_descuelgue_boquilla_inadecuada` | 0,6 | Con una boquilla que no es del producto, descuelga con el 60 % del espesor fluido. | B |
| AH-01 | `productos/*.tres` | `precio_eur_litro` / `cov_g_l` | ver sección 1 (epoxi 45 €/l, 340 g/l; monocapa 70 €/l, 420 g/l…) | Precio y COV de la mezcla lista para aplicar. | B |
| AH-02 | `ahorro/por_defecto.tres` | `minutos_preparacion` / `minutos_limpieza` | 15 / 10 | Tiempo de una práctica real además de pintar. | C |
| AH-03 | `ahorro/por_defecto.tres` | `volumen_minimo_mezcla_ml`, `disolvente_limpieza_ml`, `precio_disolvente_eur_litro`, `cov_disolvente_g_l`, `consumibles_eur` | 150 ml, 200 ml, 6 €/l, 850 g/l, 4 € | Mezcla mínima, limpieza y consumibles de una práctica real. | C |

## 7 bis. Medio suavizado (15 nov 2026)

Al bajar la distancia óptima a 10–15 cm, un principiante simulado quedaba en Medio con 2,8–3,5 (antes 5,2–5,8). Se suavizaron solo las tolerancias de la nota de `data/dificultad/medio.tres` (DI-02 a DI-06 de arriba, más ángulo 10 → 14,5°): con ello el principiante saca 5,03 (epoxi, justo en el límite) y 5,47 (esmalte). **Medio queda prácticamente igual que Fácil** salvo en la distancia; decide si es lo que quieres. Detalle y motivo en el comentario del fichero.

## 8. Valores nuevos (11 nov 2026): física de la pintura y nota (Fase 2)

Todos llevan la marca `PENDIENTE VALIDAR (Fede)` y su fuente en el comentario de su fichero.

### 8.1 Cada producto — `data/productos/`

| Producto | Manos | Oreo entre manos (FA-02) | Viscosidad, copa Ford 4 (FA-03) | Cubre del todo con · opacidad (FA-04) | Fondo que deja ver (FA-05) | Aspecto seco (FA-06) | Capa fina: objetivo (mín–máx) (FA-07) | Tu valor |
|---|---|---|---|---|---|---|---|---|
| Anclaje wash primer | 1 | 5 min (PPG: 5–10) | 15 s (la hoja da DIN/ISO 4: 20–35 s) | 12 µm · 75 % (translúcido) | aluminio | mate (del tipo) | **no se da** (ya es una mano fina) | |
| Imprimación epoxi | 1 | 10 min (la hoja no lo da: una sola mano) | 14 s (hoja: 12–16) | 18 µm · 100 % | aluminio | mate (del tipo) | 8 µm (6–10), estimado | |
| Aparejo 2K | 2 | 15 min (hoja) | 18 s (hoja: 18 ± 4) | 40 µm · 100 % | imprimación epoxi | **mate** (hoja: satinado/mate) | 12 µm (8–16), estimado | |
| Base bicapa | 2 | 5 min (hoja: 2–10, hasta mate) | 20 s (hoja: 18–22) | 15 µm · 100 % (hoja: «hasta cubrir») | aparejo 2K | **mate** (sin barnizar) | 4 µm (3–6), estimado | |
| Barniz 2K | 2 | 3 min (hoja: 1–3) | 18 s (hoja: DIN 4 19–22) | 50 µm · **6 %** (transparente) | base bicapa | brillante (del tipo) | 15 µm (10–20): la hoja pide «1,5 pasadas» | |
| Esmalte monocapa 2K | 2 | 15 min (hoja: 15–120) | 19 s (hoja: 15–23) | 45 µm · 100 % | imprimación epoxi | brillante (del tipo) | 12 µm (8–16), estimado | |

- **FA-01 Manos:** las de la hoja (antes por tipo de producto). Campo `manos_recomendadas`.
- **FA-02 Oreo** (`tiempo_oreo_s`): la película húmeda pasa a seca (húmeda × sólidos) con este tiempo:
  al acabarlo queda un 5 % sin evaporar (`fraccion_fluida_tras_espera`, FA-10). Decide cuánto dura el
  brillo húmedo y el riesgo de descuelgue de la mano siguiente (antes: 10 min la imprimación y 7 el
  acabado, y aparte un brillo húmedo de 90 s y 4 min solo visual).
- **FA-03 Viscosidad** (`viscosidad_ford4_s`): menos viscoso, descuelga con menos película (FA-11).
- **FA-04 Poder cubriente** (`espesor_cubricion_total_um`, `opacidad_maxima`): con menos espesor seco se
  mezcla el color del producto con el del fondo según la curva de FA-14. Solo aspecto: no cambia la nota
  (el informe sí dice qué % de la pieza aún deja ver el fondo).
- **FA-05 Capa anterior** (`capa_anterior_id`): el sistema habitual de pintado. Es lo que se ve donde no
  cubre.
- **FA-06 Aspecto seco** (`aspecto_seco`): brillante o mate (las rugosidades de cada aspecto son AP-09 y
  AP-12).
- **FA-07 Capa fina** (`capa_fina_objetivo_um`, `_min_um`, `_max_um`): una mano ligera (de niebla o capa
  abierta) que se elige antes de pintar y se evalúa contra este objetivo. Estimados como ≈ 40 % de una mano
  normal salvo el barniz (hoja técnica: una fina y una completa).

### 8.2 Descuelgue, cubrición y nota

| ID | Fichero | Campo | Valor | Qué significa | P | Tu valor |
|---|---|---|---|---|---|---|
| FA-10 | `ajustes_pintura/por_defecto.tres` | `fraccion_fluida_tras_espera` | 0,05 (5 %) | Lo que queda sin evaporar al acabar el oreo (ya existía; ahora con el oreo de cada producto). | B | |
| FA-11 | `ajustes_pintura/por_defecto.tres` | `viscosidad_referencia_ford4_s` / `exponente_viscosidad_descuelgue` | 18 s / 0,5 | El umbral de descuelgue × (viscosidad / 18 s)^0,5. Fuente del 0,5: velocidad de caída de una película = ρ·g·h²·sen θ / (2·η) (Bird, Stewart y Lightfoot). | B | |
| FA-12 | `ajustes_pintura/por_defecto.tres` | `exponente_pendiente_descuelgue` | 0,5 | El umbral de una superficie vertical ÷ pendiente^0,5: a 45° hace falta un 19 % más de película. | B | |
| FA-13 | — | Umbral de descuelgue que sale (película húmeda por mano, en vertical) | wash 122 · epoxi 60 · aparejo 112 · base 115 · barniz 92 · esmalte 112 µm | Antes: 133 · 68 · 112 · 109 · 92 · 109 (sin viscosidad). | A | |
| FA-14 | `ajustes_pintura/por_defecto.tres` | `forma_curva_cubricion` | 2 | Opacidad = 1 − (1 − espesor / espesor de cubrición)²: con la mitad tapa el 75 %. | C | |
| FA-20 | `evaluacion/por_defecto.tres` | `piel_naranja_distancia_m` / `piel_naranja_factor_velocidad` / `piel_naranja_fraccion_minima` | 25 cm / 1,5 / 50 % | Hay piel de naranja donde la mitad de la pintura salió a más de 25 cm, a más de 1,5 × la velocidad correcta o con la presión por debajo del mínimo del producto. | A | |
| FA-21 | `evaluacion/por_defecto.tres` | `pulverizado_seco_fraccion_minima` / `pulverizado_seco_margen_presion_bar` | 50 % / 0 bar | Hay pulverizado seco donde llegó seca la mitad de la película. La presión se da como causa si pasa del máximo del producto. | A | |
| FA-22 | `evaluacion/por_defecto.tres` | `penalizacion_defectos`: `piel_naranja` / `pulverizado_seco` | 0,15 / 0,25 | Lo que resta cada uno del apartado *defectos* (EV-10). | A | |
| FA-23 | `evaluacion/por_defecto.tres` | `fraccion_eficiencia_buena` | 0,65 | El apartado *eficiencia* puntúa entero con el 65 % de la eficiencia de la pistola (≈ 42 %): una mano perfecta en el panel plano deja en la pieza un 40–44 % porque las pasadas salen por los lados. | A | |
| FA-24 | `evaluacion/por_defecto.tres` | pesos (EV-13) y chorreras (CH-01) | 30 / 15 / 35 / 10 / 10 · 0,3 + 0,1 por cm, máx. 2 | Revisados para que una práctica razonable saque de 5 a 8 y una buena técnica pase del 8. | A | |

---

## 9. Valores nuevos (12 nov 2026): sistemas de pintado y «Dejar secar» (Fase 3)

### 9.1 Los sistemas — `data/sistemas/`

Cada capa parte de la ficha de su producto (sección 1 y 8): producto, manos y espesor. Cuánto hay que dejar
secar es del producto (9.2).

| Sistema | Capa | Manos | Seco objetivo (mín–máx) |
|---|---|---|---|
| Monocapa | Imprimación epoxi | 1 | 20 (15–23) µm |
| | Esmalte monocapa | 2 | 60 (51–76) µm |
| Bicapa | Base de color | 2 | 17,5 (15–20) µm |
| | Barniz 2K | 2 | 55 (50–60) µm |
| Tricapa | Base de color (fondo) | 2 | 17,5 (15–20) µm |
| | Intermedia perlada | 2 | 15 (12–18) µm |
| | Barniz 2K | 2 | 55 (50–60) µm |
| Aeronáutico | Anclaje (wash primer) | 1 | 8 (6–10) µm |
| | Imprimación epoxi | 1 | 20 (15–23) µm |
| | Aparejo 2K | 2 | 57 (38–76) µm |
| | Acabado de poliuretano | 2 | 60 (51–76) µm |

Espesor total (suma de las capas): monocapa 80 (66–99), bicapa 72,5 (65–80), tricapa 87,5 (77–98),
aeronáutico 145 (110–185) µm. Cada capa pesa 1 en la nota de las capas.

**Capa intermedia perlada** (`data/productos/intermedia_perlada.tres`): no hay hoja técnica propia; es la base
bicapa con 15 µm (12–18) en 2 manos y **opacidad máxima del 35 %** (deja ver la base). Capa fina 3 µm (2–5).
Precio 90 €/l (estimado). **Fede:** ¿espesor, manos y cuánto tapa una intermedia perlada de verdad?

**Por qué va cada capa antes** (`motivo_orden` de cada capa): sale en el informe si se aplica una capa de encima
sin la de debajo. **Fede:** ¿son las razones que se explican en clase?

### 9.2 Ventana de repintado de cada producto — `data/productos/`

| Producto | Oreo entre manos (`tiempo_oreo_s`) | Mínimo antes de pintar encima (`tiempo_repintado_min_s`) | Máximo (`tiempo_repintado_max_s`) | Fuente |
|---|---|---|---|---|
| Anclaje (wash primer) | 5 min | 30 min | sin máximo | wash primer de contraste: «repintable a los 30–60 min» |
| Imprimación epoxi | 10 min | **5 h** | **48 h** | hoja de la epoxi: «recoatable min. 5 h, max. 48 h» |
| Aparejo 2K | 15 min | **2 h** | **24 h** | 20P20-3: «repintable a las 2 h (máx. 24 h)» |
| Base bicapa | 5 min | 15 min | sin máximo | 35 Basecoat / SB MM 120: «antes del barniz: 15–20 min» |
| Intermedia perlada | 5 min | 15 min | sin máximo | como la base (estimado) |
| Barniz 2K | 3 min | 3 min | sin máximo | la hoja no da tiempo para pintar encima: su oreo |
| Esmalte de poliuretano | 15 min | 15 min | sin máximo | la hoja no da tiempo para pintar encima: su oreo |

Entre manos, la ventana va del oreo al máximo; antes de pintar encima, del mínimo al máximo. Sin máximo (0), solo
se mira el mínimo. **Fede:** ¿son las de las hojas técnicas? ¿Alguno más tiene máximo de repintado?

### 9.3 «Dejar secar» — `data/secado/por_defecto.tres`

| Valor | Por defecto | Qué hace |
|---|---|---|
| `tiempos_s` | 5 min, 10, 15, 30, 1 h, 2 h, 5 h, 8 h, 24 h, 7 días | Lo que el alumno puede elegir (sin teclear) |
| `ayuda_por_dificultad` | Fácil «ventana», Medio «hoja_tecnica», Difícil «ninguna» | Qué ayuda ve al dejar secar |
| `ayuda_examen` | «ninguna» | En examen, sea cual sea el nivel |

### 9.4 Nota de un sistema — `data/evaluacion_sistemas/por_defecto.tres`

| Valor | Por defecto | Qué hace |
|---|---|---|
| `peso_capas` / `peso_conjunto` | 70 / 30 | Media de las capas (cada una contra su espesor) frente al espesor total |
| `conjunto_peso_tolerancia` / `_uniformidad` | 70 / 30 | Dentro del conjunto: superficie con el total en tolerancia y uniformidad |
| `coeficiente_variacion_maximo` | 0,5 | Uniformidad 0 cuando la desviación es la mitad de la media (como en una capa) |
| `fraccion_sin_cubrir` | 0,1 | «Sin cubrir» en el conjunto: total por debajo del 10 % del objetivo |
| `puntos_error_orden` | 1,5 | Aplicar una capa antes que otra de debajo |
| `puntos_secado_capas` | 1 | Pintar la capa siguiente fuera de la ventana de la de debajo (de menos o de más) |
| `puntos_secado_manos` | 0,5 | Otra mano fuera de la ventana (menos del oreo o más del máximo) |
| `puntos_capa_sin_aplicar` | 2 | Terminar sin una capa (además, esa capa tiene un 0) |
| `puntos_manos_incompletas` | 0 | Menos manos de las pedidas (el espesor ya lo cuenta) |
| `causa_secado_corto` | «disolvente atrapado: riesgo de levantado, hervido y descuelgue» | Causa en el informe |
| `causa_secado_largo` | «mala adherencia: pasado el máximo de repintado hay que lijar antes de pintar encima» | Causa en el informe |

Los puntos son los de **Difícil**: se multiplican por `factor_penalizacion_orden_tiempos` de cada nivel
(`data/dificultad/`: Fácil 0 = solo avisa, Medio 0,5, Difícil 1).

### 9.5 Editor de fichas — `data/editor/por_defecto.tres`

Rangos razonables de cada valor que se puede cambiar desde el simulador (fuera de ellos no se guarda). Por
ejemplo: sólidos 5–100 %, espesores 1–300 µm, manos 1–6, oreo 0,5–120 min, repintado mínimo 1 min–720 h,
máximo 0 (sin máximo)–720 h, caudal 30–600 ml/min, abanico 5–45 cm. **Fede:** ¿algún rango se queda corto o es demasiado ancho?

### 9.6 Tutorial: paso «Bordes primero» — `data/tutorial/por_defecto.tres`

| Valor | Por defecto | Qué hace |
|---|---|---|
| `anchura_franja_bordes_m` | 4 cm | Franja desde el canto que cuenta como borde (la zona «bordes» del panel mide 3 cm) |
| `longitud_tramo_m` | 5 cm | El contorno se divide en tramos de este largo |
| `fraccion_contorno_minima` | 85 % | Contorno repasado antes de empezar la superficie plana |
| `segundos_plano_para_empezar` | 1 s | Pintando lejos de los bordes, cuándo cuenta como «ha empezado el plano» |
| `nota_minima` / `porcentaje_sin_cubrir_maximo` / `_bordes_maximo` | 5 / 10 % / 5 % | Lo que hace falta además al terminar |

## 10. Valores nuevos: modo feria — `data/feria/por_defecto.tres`

Ninguno es técnico de pintura (la pieza, el producto y el nivel son fichas de `data/` y la nota es la de
siempre), pero todos son `PENDIENTE VALIDAR (Fede)`: se afinan con público de verdad. Guía:
[modo-feria.md](modo-feria.md).

| Valor | Por defecto | Qué hace |
|---|---|---|
| `segundos_tutorial` | 45 s | Tiempo máximo del mini tutorial (desde que se puede pintar) |
| `segundos_reto` | 90 s | Tiempo para pintar (no cuenta la cuenta atrás ni las pausas) |
| `segundos_gafas_quitadas` | 5 s | Con las gafas quitadas más de esto, vuelve a la pantalla de espera |
| `segundos_inactividad_mano` / `segundos_resultado_max` | 30 s / 60 s | Sin elegir la mano, o con la nota a la vista, vuelve solo a la espera (0 = nunca, en el resultado) |
| `pieza_id` / `producto_id` / `dificultad_id` | `panel_plano` / `acabado_poliuretano` / `facil` | El reto: pieza sencilla, esmalte monocapa, nivel Fácil |
| `pasos_tutorial` | apuntar 1 s · distancia en verde 2 s · gatillo 1 s · velocidad en verde 2 s | Cada paso se da por hecho al cumplir su condición seguida, o a su máximo (12–15 s) |
| `nota_minima_celebracion` | 40 / 100 | Nota mínima para celebrar «mejor nota del día» (además de superar la mejor) |
| `consejos_max` / `nota_sin_pintar` | 3 / 5 | Consejos que se enseñan; por debajo de esta nota se considera que casi no ha pintado |
| `consejos` | un texto por tipo de fallo | «Te acercaste demasiado», «Pasadas muy rápidas», «Quedaron zonas sin cubrir»… (revisar el criterio técnico) |
| `combinacion_salida_vr` / `tecla_salida_escritorio` / `segundos_salida` | grips izq. + der. + menú izq. / F9 / 5 s | Para salir (y, en la portada, para entrar) |

## 11. Valores nuevos: rutina de preparación (PR 3d-1) — `data/rutina/por_defecto.tres` y `data/productos/`

La **mesa de preparación** (mezclar con vaso graduado y medir la viscosidad con la copa Ford 4). Todos son `PENDIENTE VALIDAR (Fede)` y se
ajustan con las gafas puestas. Explicación: [`data/rutina/README.md`](../../data/rutina/README.md) y
[`propuesta-fase-3d.md`](../propuesta-fase-3d.md), apartado 9.

| Valor | Por defecto | Qué hace |
|---|---|---|
| Agarre: coger / soltar / radio | 0,7 / 0,3 / 8 cm | Con qué fuerza se aprieta el agarre para coger y para soltar, y a qué distancia de la mano se coge un objeto |
| Vertido: inclinación llena / vacía / rango / caudal máximo | 50° / 110° / 40° / 30 ml/s | A qué inclinación empieza a caer una lata llena y una vacía, y cuánto cae al inclinar más |
| Tolerancia de puntería al verter | 5 cm del eje del vaso | Hasta dónde cuenta como «dentro del vaso» el pico de la lata |
| `k_diluyente` / `k_endurecedor` / `k_temperatura` | 2 / 0,5 / 0,025 por °C | La viscosidad de la mezcla: un 10 % más de diluyente baja un 18 %; cada °C más baja un 2,5 % |
| Temperatura del taller | al azar entre 15 y 25 °C en cada intento | **Decidido (decisión 2)**; el termómetro de la mesa la enseña |
| Copa: error de una buena medida | 0,5 s | Cuándo es buena una medida (lo de sumergir la copa se quitó el 18 nov 2026: apartado 13) |
| Puesto de preparación: distancia a la pared / desplazamiento respecto al cartel / altura / tamaño de la mesa | 5 cm / 0 / 90 cm / 80 × 50 cm | **Cambio del 18 nov 2026:** el puesto (mesa, gancho, cubo, probeta, sitio del filtro) está pegado a la pared izquierda, bajo el cartel de titulaciones, no junto al caballete. **Comprueba el sitio en el aula**: ~1,2 m de pared libre y 1 m hacia dentro |
| Puesto: gancho / filtro reservado / de pie / alcance del brazo / zona de juego | 55 cm del centro de la mesa y 1,15 m de altura / a 62 cm, 15 cm de radio / a 25 cm del borde / 70 cm / 1,5 m de radio | Dónde cuelga la pistola, el sitio del filtro del PR 3d-3, dónde se está de pie y hasta dónde llega la mano sin dar un paso; solo para comprobar que todo se alcanza (`docs/colocacion-cabina.md`) |
| Cartel de titulaciones: sitio / tamaño / letra | `x = 0,4 m`, 1,42–2,18 m de altura / 3 × 0,76 m / mayúsculas de 13 y 7,5 cm | `data/cabina/cartel.tres`. Textos: los que dio Fede (centro y ciclos GM/GS). Sin tablero, letras y banda en el azul marino de los menús; ciclos justificados a la izquierda |
| Menús: retroceso común | 0,8 m | `data/anclaje_paneles/por_defecto.tres`: cuánto se acercan todos los menús al alumno (más atrás = más lejos de la pieza). Con 0,8 m quedan a ~73° de la mirada de frente |
| Pintura que pide la pieza (aviso) | superficie × película húmeda ÷ eficiencia × 1,5 | Para el aviso «mezclaste X ml y la pieza pedía unos Y ml» (estimación, no lo que se gasta) |
| Sin pintura: aviso a partir de | 0,5 s | Gatillo apretado con el depósito vacío |
| Niveles con ayuda / niveles sin descuento | `["facil"]` / `["facil"]` | **Decidido**: Fácil con ayuda visual y sin restar por la rutina; Medio y Difícil restan (con `data/dificultad/`); en examen, siempre |
| Piel de naranja por viscosidad (`ajustes_pintura`) | exponente 1,0 · exceso completo 30 % | Una mezcla por encima del máximo de la ficha multiplica la piel de naranja; con +30 %, toda la pintura cuenta como mal salida |
| **Por producto** (`data/productos/`): relación de mezcla, diluyente recomendado y rango, tolerancia del endurecedor, viscosidad mínima y máxima (Ford 4) | epoxi 3 : 1, 0 % (0–10), ± 10 %, 12–16 s · esmalte 2 : 1 : 1, 33,3 % (25–40), ± 10 %, 15–23 s · aparejo 3 : 1, 10 % (0–25), ± 10 %, 14–22 s · barniz 2 : 1, 0 % (0–5), ± 10 %, 16–20 s · wash primer 4 : 1, 50 % (40–60), ± 10 %, 12–18 s · bases (bicapa, intermedia) 2 : 0 + 50 % (40–60), 18–22 s | Salen de las hojas técnicas ya citadas en cada ficha (relación y rango de viscosidad) o están **estimados** (rangos de diluyente, tolerancia del endurecedor, y el rango de viscosidad de los productos cuya hoja la da en DIN 4 / ISO 4 mm). **Copa Ford 4** (decisión 9): si en clase se usa otra, hay que revisarlos (el libro habla de la DIN 4 mm) |

## 12. Valores nuevos: purgar, limpiar, probeta y motas (PR 3d-2) — `data/rutina/por_defecto.tres` y `data/evaluacion/por_defecto.tres`

La pistola se coge del gancho; se **purga** en el cubo, se **limpia** (boquilla girando la muñeca y pistola con el trapo con disolvente), se
hace la **prueba de abanico** en la probeta y, si algo falla, salen **motas**. Todos son `PENDIENTE VALIDAR (Fede)` y se ajustan con las
gafas puestas. Explicación: [`data/rutina/README.md`](../../data/rutina/README.md) y [`propuesta-fase-3d.md`](../propuesta-fase-3d.md), apartados 3.6, 4
(pasos 3 y 4) y 9.

| Valor | Por defecto | Qué hace |
|---|---|---|
| Purga: `ml_purga` / residuo bueno | 1,9 ml / 0,05 | El residuo de la pistola baja como e^(−ml ÷ 1,9) con la pintura que sale **al cubo**; la purga es buena con 0,05 o menos (~5,7 ml, **~2,5 s** con la pistola de serie a 135 ml/min; **decidido por Fede: 2–3 s**) |
| Pistola sin limpiar: factor de purga | ×2 | Solo entre capas de un sistema: si la pistola viene sin limpiar de la capa anterior hace falta purgar el doble hasta que se frota con el trapo (**~5 s**). Entre intentos («Repetir») y con alumno nuevo llega limpia |
| Distancia al cubo | 25 cm | La boquilla tiene que apuntar a la boca del cubo (radio 9 cm) desde menos de 25 cm |
| Limpiar la boquilla | 720° (2 vueltas) de giro acumulado con la boquilla a menos de 20 cm del centro de la boca del cubo | En escritorio, la rueda gira 30° por muesca (24 muescas) |
| Limpiar la pistola con el trapo | 50 cm de frotado con el trapo a menos de 6 cm de la boquilla; a más de 1 m/s cuenta la mitad | Quita los restos |
| Aviso «¿Has purgado la pistola?» | niveles `["medio"]`, 8 s | **Decidido** (en Medio, una vez por capa); en Fácil hay una barra de «limpio» en el cubo; en Difícil y examen, nada |
| Probeta: tamaño / rejilla / distancia buena / ángulo / ml mínimos | 30 × 20 cm / 64 × 32 celdas / 8–20 cm / 10° / 0,3 ml | Cuándo cuenta como hecha una pasada o un disparo (0,5 s sin disparar separan una prueba de la siguiente) |
| Boquilla sucia «sembrada» | Fácil 0 · Medio 0,25 · Difícil 0,25 | **Decidido (decisión 3)**: 1 de cada 4 intentos en Medio y Difícil, nunca en Fácil ni en feria. Por no limpiar la pistola del intento anterior sale en **cualquier** nivel |
| Asimetría del abanico con la boquilla sucia | 20–40 % | Un lado carga hasta un 20–40 % más y el otro otro tanto menos (misma masa total). Con ≥ 5 % de reparto desigual entre los dos lados la mancha de la probeta se ve «torcida» |
| Motas: densidad máxima / espesor / rejilla de sitios | 3 por dm² / 80 µm / 128 × 128 | Sitios posibles por dm²; con la carga de suciedad s salen motas en una fracción s de ellos. Cada mota suma 80 µm húmedos en su texel (~1 mm). Los sitios no dependen de la resolución del mapa (PC 2048, Pico 512: la misma cuenta) |
| Zona afectada (`data/evaluacion/`) | radio 3 cm · densidad mínima 1 por dm² · al menos 2 motas | Cada zona conectada es **un** defecto, con su área y su número de motas; cuenta si el área llega a `area_minima_defecto_cm2` del nivel (1–4 cm²) |
| `penalizacion_defectos["mota"]` | 0,2 | **Decidido (decisión 6)**: un descuelgue grave resta 0,5. En Fácil se enseñan a tamaño real y restan 0 |

## 13. Valores nuevos: arreglos de la mezcla (18 nov 2026) — `data/rutina/por_defecto.tres` y `data/controles/por_defecto.tres`

Todos `PENDIENTE VALIDAR (Fede)`. No había fotos de referencia: son medidas de catálogo.

| Qué | Valor de hoy | Para qué sirve |
|---|---|---|
| Botes | Pintura: lata de 1 l (Ø 10 × 12,5 cm) · endurecedor: lata de 0,5 l (Ø 8,5 × 9,5 cm) · diluyente y disolvente: botella de 1 l (9 × 18 × 6 cm, boca de 1,5 cm de radio) | Cuánto lleva cada uno y por dónde se vierte |
| Vaso de mezcla | Tronco de cono alto y estrecho: Ø 5,4 cm abajo, Ø 7,2 cm arriba, 24 cm de alto (753 ml al borde; se derrama a partir de 700; antes Ø 8,6 → 10 × 11,5 cm) | Alturas de las marcas y nivel del líquido |
| Escalas del vaso | ml cada 50 con número cada 100, hasta 550 · escalera de relaciones: parte de 70 ml, 3:1 = 210 → 280 ml (ver la sección 14) | Lo que se lee en el vaso (las alturas salen de su forma) |
| Copa Ford 4 | 100 ml: cuerpo Ø 5 cm × 4,59 cm, cono de 1,4 cm hasta el orificio de 4 mm; borde Ø 7,2 cm; orificio a 13 cm de la tapa | Forma de la copa y dónde se tapa |
| Tapar el orificio | Mano a menos de 4 cm · tapado al menos 1 s antes de soltar | Cuándo está tapado y cuándo vale la medida |
| Vaso de recogida | Ø 6,6 × 9 cm, 300 ml · `devolver_copa_sola` = no (hay que volcarlo en el vaso) | Qué pasa con los 100 ml de la copa |
| Pulsador «Empezar la mezcla de nuevo» | Seta de 2,5 cm de radio en la esquina de delante; se pulsa a 1,5 cm o menos por encima, o con el rayo hasta 1,5 m · tecla R sin gafas | Volver a empezar si te equivocas (lo tirado cuenta en el ahorro) |
| Etiquetas | Letra de 1,2 cm («ENDURECEDOR», ~0,9 cm) · textos y nombres cortos de producto en `textos` y `nombres_etiqueta` | Que se lean a 50 cm |
| Rendimiento (no es de pintura) | Avisos y textos 10 veces por segundo · vibración cada 0,1 s | FPS al verter |

## 14. Valores nuevos: arreglos de la mezcla, 2.ª tanda (18 nov 2026) — `data/rutina/por_defecto.tres`

Todos `PENDIENTE VALIDAR (Fede)`; ajustar con las gafas puestas.

| Qué | Valor de hoy | Para qué sirve |
|---|---|---|
| Líquido de la rutina | Gris azulado oscuro (0,09 · 0,17 · 0,28), **opaco** · anillo de nivel amarillo (verde con el recipiente lleno) de 3 mm · borde de las bocas rojo anaranjado de 2 mm · orificio de la copa iluminado en verde | Que el nivel se lea con cualquier color de pintura (también la blanca) |
| Escalera del vaso (foto de un vaso Mafer) | **Parte fija de 70 ml**; relaciones 1:1 a 5:1: base hasta n partes, endurecedor hasta n + 1 (3:1 = 210 → 280 ml) · regla de diluyente del 5 al 30 % cada 5 %, con número en 10 y 20 · marcas extra: 2:1 con el 33,3 % (2:1:1, esmalte) y 4:1 con el 50 % (wash primer) · letras de 5 mm · una ficha «encaja» en una marca a ±1,5 puntos | La escalera se aprende contando; las alturas salen de la forma del vaso |
| Vaso alto y estrecho | Ø 5,4 → 7,2 cm × 24 cm (700 ml útiles) · escalera de cara (−25°) y escala de ml a −105° · se agarra a 7 cm del fondo | Que las marcas de 5 % queden a ≥ 3,5 mm y se lean |
| Coger la pistola | Radio de agarre **15 cm** (el de los demás objetos: 8 cm) · bola de la mano de 1,2 cm · zona de agarre visible de 15 cm de radio · vibración 25 % al tener algo al alcance y 40 % con la mano equivocada · aviso de 3 s | Que coger la pistola sea cómodo y se vea |
| Gancho de la pistola | 50 cm del centro de la mesa, **95 cm** de altura, 10 cm del centro del fondo hacia el alumno, sobre un poste hasta el suelo · la pistola cuelga con la taza hacia arriba | Que se alcance sin dar un paso y se pueda verter en su taza (antes 50 cm, 1,15 m y taza hacia la pieza) |
| Depósito de la pistola | **600 ml** (0,61 l en las de gravedad, libro ud. 3 p. 72) en una taza de Ø 7,8 × 12,6 cm · boca a 16,8 cm por encima y 12 cm por detrás de la boquilla · se vierte a 4,5 cm del eje de la boca como mucho | Cuánto cabe y dónde se vierte (medido en el modelo de la pistola) |
| Guía del cuadro | Fácil: título y qué hacer · Medio: solo el título · Difícil y examen: nada · «casi vacío» = menos del 30 % de la capacidad | Orientar sin obligar a un orden |
| Mesa del puesto | **55 cm de la pared** (antes 5): el puesto se acerca al centro de la cabina para no salirse del área de las gafas (de pie a 0,7 m de donde empieza el alumno; gancho a 1,2 m) | Que quepa en el área de juego |
| Escritorio | **Ctrl + rueda** gira lo que se lleva 15° por muesca · la mano llega hasta 55 cm sobre la mesa (antes 45) | Leer las columnas del vaso y llegar a la boca del depósito sin gafas |

## 15. Valores nuevos: pintar los cantos (23 nov 2026)

Los cantos de las piezas (el grosor de la chapa) ahora se pintan y se evalúan (ver `paint/README.md`, *Cantos*).

| ID | Fichero · campo | Valor actual | Qué significa | Origen | P | Tu valor |
|---|---|---|---|---|---|---|
| CA-01 | `data/piezas/*.tres` · `radio_canto_m` | `0.0005` (0,5 mm) | Redondeo del canto de la chapa (desbarbado). Con la pistola a 45° la pintura le cae de frente; pintando solo de frente, el canto plano (el resto del grosor) se queda sin pintar. | Provisional | B | |
| CA-02 | `data/ajustes_pintura/por_defecto.tres` · `radio_minimo_arista_m` | `0.001` (1 mm) | Ninguna arista se trata como más viva que 1 mm de radio: en el canto queda como mínimo el ~56 % del espesor por la tensión superficial (el 30 % de «arista viva», `espesor_arista_viva`, solo con radio 0). | Provisional | A | |
| CA-03 | `data/ajustes_pintura/por_defecto.tres` · `fraccion_minima_canto_45` | `0.5` (50 %) | Lo que se exige (en los tests) a una pasada a 45° del canto: en el canto, su arista y la cara de al lado, al menos el 50 % de lo que deja la misma pasada de frente (hoy sale 54–71 %). | Provisional | A | |
| CA-04 | `data/evaluacion/por_defecto.tres` · `angulo_extra_canto_grados` | `45.0` (45°) | Apuntando a un canto se permiten 45° más de inclinación (la bisectriz): con el nivel Medio, hasta 59,5°. | Provisional | A | |
| CA-05 | `data/evaluacion/por_defecto.tres` · `distancia_canto_m` | `0.01` (1 cm) | Una muestra «apunta a un canto» si su punto de impacto está a menos de 1 cm del borde de la pieza. También une la franja del canto a la zona de al lado. | Provisional | A | |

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

Con los valores actuales, el simulador da estas cifras (medidas con el código real; ver
`tests/calibracion/`). Si alguna no se parece a lo que ves en el taller, es la pista de qué valor cambiar.

| Situación | Resultado del simulador | Valores que más influyen |
|---|---|---|
| Pistola parada 1 s a 15 cm | Unas 800 µm húmedas en el centro: descuelgue seguro | PI-03, PI-05, PI-06, PI-07 |
| Una pasada a 15 cm y 0,45 m/s | Unas 39 µm húmedas en la línea central (a 12,5 cm: 49 µm) | PI-03, PI-05, PI-08 |
| Una mano completa con 50 % de solape a 12,5 cm y 0,45 m/s | 45 µm húmedos de media con la boquilla de serie (rayas de ± 7 % entre pasadas) | PI-07, AP-01 |
| Velocidad correcta (la que da el espesor por mano) a 12,5 cm, 50 % de solape, boquilla de serie 1,3 mm y 2 bar | Wash 0,30 · epoxi 0,60 · aparejo 0,36 · base 0,37 · barniz 0,44 · monocapa 0,37 m/s (con boquilla de 1,5 mm, la epoxi: 0,80 m/s) | PI-03, PI-05, PI-07, sección 1 |
| Nota de una práctica simulada siguiendo la bola guía / de un principiante decente que no la sigue | Guía: Fácil 8,3–9,7 · Medio 7,9–9,5 · Difícil 6,0–7,9. Principiante (a 8,5–16,5 cm; media sin zonas críticas sin cubrir): Fácil 5,5 (epoxi) a 5,9 (esmalte) · Medio 5,0 a 5,5 (**ya suavizado**, sección 7 bis; sin suavizar: 2,8 y 3,5) · Difícil 1–2. Con 15–20 cm: guía 9,1–9,7 · 8,3–9,6 · 7,3–8,8 y principiante 7,2–7,5 · 5,2–5,8 · unos 4 | DI-01…DI-06, FA-24 |
| Espesor seco de una mano a 0,45 m/s, boquilla de la ficha | Wash 7,2 µm · epoxi 22,6 µm · aparejo 26,6 µm · base 8,4 µm · barniz 27,0 µm · monocapa 28,7 µm | sección 1, PI-03, PI-05 |
| Manos para llegar al objetivo a 0,45 m/s | Las de cada hoja (wash 1, epoxi 1, aparejo 2, base 2, barniz 2, monocapa 2): quedan dentro de tolerancia | sección 1 |
| Mancha del abanico a 15 cm | 18 × 4,5 cm | PI-05, PI-06 |
| Eficiencia de transferencia (pistola perpendicular, toda la mancha dentro de la pieza) | 70 % a 10 cm, 65 % a 15 cm, 60 % a 20 cm, 56 % a 25 cm | PI-08, AP-02 |
| Umbral de descuelgue (película húmeda por mano que ya descuelga, en vertical) | Wash 122 µm · epoxi 60 · aparejo 112 · base 115 · barniz 92 · monocapa 112 (tumbada a 45°: un 19 % más) | EV-07, FA-11, FA-12, sección 1 |
| Umbral de «sin cubrir» (10 % del objetivo) | Wash < 0,8 µm secas · epoxi < 2,0 · aparejo < 5,7 · base < 1,8 · barniz < 5,5 · monocapa < 6,0 | EV-08 |
| Boquilla de 1,7 mm (fuera de la hoja de todos) a la velocidad correcta | El espesor de la mano sube un 70–100 % y descuelga (3–4 cm) | EQ-04, PI-10 |
| Presión de 1,0 bar (por debajo del rango) | Espesor un 45 % mayor y descuelgue (película más húmeda) | AP-02… (exponentes de presión) |
| Presión de 3,5 bar (por encima del rango) | Espesor un 26 % menor (más rebote), sin descuelgue | exponentes de presión |
| Práctica bien hecha (nivel Medio) con cada producto | Nota de «bien» o más (mano perfecta con la epoxi: 9,9); espesor medio en el objetivo; 100 % en tolerancia | todo lo anterior |
| Cuatro casos con la epoxi en Medio (`test_casos_nota.gd`) | Perfecta 9,9 · demasiado rápida (1,8 ×) 5,8 · a 6 cm parándose 1,5 s 3,5 · a 36 cm 4,8 | FA-20…FA-24 |

Una prueba sencilla con una pistola real para validar PI-03, PI-05 y PI-07: una pasada
sobre papel o chapa a 12,5 cm y 0,45 m/s (1 m en algo más de 2 s), y medir el ancho de la
banda y el espesor húmedo en el centro con una galga de peine (debería dar unos 49 µm).
