# Cómo evalúa el simulador

Explicación en lenguaje llano de qué mide el simulador al terminar una práctica, cómo
calcula la nota y dónde guarda los informes. Todos los números que salen aquí se pueden
cambiar en ficheros de texto (ver el final).

## 1. Qué mide

### El resultado (el mapa de espesor)

La pieza se divide en una cuadrícula muy fina (por ejemplo 1024 × 1024 casillas). En cada
casilla el simulador sabe cuánta pintura hay. Con eso calcula, siempre en **película seca
(µm)**:

| Dato | Qué significa |
|---|---|
| Espesor medio, mínimo, máximo | Lo normal de un medidor de espesores, pero en toda la pieza. |
| Desviación | Cuánto varía el espesor de un sitio a otro (uniformidad). |
| % en tolerancia | Parte de la pieza entre el mínimo y el máximo de la ficha. |
| % sin cubrir | Parte con menos del 10 % del objetivo (prácticamente sin pintura). |
| % bajo espesor | Parte con pintura pero por debajo del mínimo. |
| % sobrecargado | Parte por encima del máximo. Incluye el descuelgue. |
| % descuelgue | Parte por encima de 2 × el objetivo. |

Todo esto sale **por zonas** (por ejemplo "general" y "borde"). Los bordes son zona
**crítica**: pesan el doble en la nota y, si quedan sin cubrir más de un 5 %, la nota
máxima es 4,5 (no apto), aunque el resto esté perfecto.

### La técnica (lo que hizo la pistola)

Mientras sale pintura y la pistola apunta a la pieza:

| Dato | Cómo se mide |
|---|---|
| Distancia | Media, variación y % del tiempo a distancia óptima (15–20 cm) y aceptable (12–25 cm). |
| Velocidad de pasada | Media, variación y % del tiempo a 0,3–0,6 m/s. |
| Ángulo | Inclinación media respecto a la perpendicular y % del tiempo dentro de ±10°. |
| Pasadas | El simulador separa las pasadas solo: cada vez que se suelta el gatillo o se cambia de sentido (zigzag). |
| Solape | Entre cada pasada y la anterior: 50 % = cada pasada tapa la mitad de la anterior. Se calcula con la anchura del abanico a la distancia a la que se pintó. |
| Gatillo | Cuántas veces se apretó o se soltó **encima** de la pieza (debe hacerse fuera). |

**Ojo:** para el solape se supone que el abanico va de lado respecto a la pasada (la
forma correcta de sujetar la pistola), porque el simulador todavía no sabe cómo está
girada la pistola sobre su eje.

### Consumo

- **Pintura gastada (ml):** la que salió por la boquilla.
- **Pintura en la pieza (ml):** la que hay en el mapa de espesor.
- **Eficiencia de transferencia:** pintura en la pieza / pintura gastada. Se compara con la
  eficiencia máxima de la pistola (65 % en la HVLP por defecto).

### Defectos con su causa

El simulador busca **manchas** (grupos de casillas seguidas, de al menos 2 cm²) de cuatro
tipos: **descuelgue**, **exceso de espesor**, **falta de espesor** y **zona sin cubrir**.
Para cada mancha mira qué hacía la pistola cuando pintaba encima y da la causa más
probable, por ejemplo:

- "Descuelgue en zona general (16 cm², hasta 50 µm): te paraste 1,5 s a 12 cm"
- "Descuelgue en zona general: pasada a 11 cm y 0,15 m/s (demasiado cerca y demasiado lenta)"
- "Exceso de espesor: 3 pasadas sobre la misma zona (demasiado solape)"
- "Zona sin cubrir en zona borde: alarga las pasadas hasta salir de la pieza"
- "Zona sin cubrir en zona general: hueco entre pasadas (solape medio 0 %)"
- "Zona sin cubrir: pasaste por encima con el gatillo suelto"
- "Falta de espesor: pasada demasiado rápida (0,90 m/s)" / "demasiado lejos (30 cm)"

En el PNG del informe cada defecto lleva un círculo con su número.

## 2. Cómo se calcula la nota

Cinco apartados, cada uno de 0 a 100 %:

| Apartado | Cómo puntúa | Peso por defecto |
|---|---|---|
| Espesor | % de la pieza en tolerancia (los bordes cuentan el doble). | 35 % |
| Uniformidad | 100 % si el espesor es igual en todas partes; 0 % si la variación es la mitad de la media. | 20 % |
| Técnica | Distancia 30 %, velocidad 25 %, ángulo 15 %, solape 20 %, gatillo 10 %. | 25 % |
| Eficiencia | Eficiencia conseguida / eficiencia máxima de la pistola. | 10 % |
| Defectos | 100 % menos lo que resta cada defecto (según su tamaño, gravedad y zona). | 10 % |

**Nota = 10 × suma de (peso × puntuación)**, con el tope por borde sin cubrir si toca.

| Nota | Nivel |
|---|---|
| menos de 5 | no apto |
| 5 a 6,99 | apto |
| 7 a 8,99 | bien |
| 9 o más | excelente |

### Recomendaciones

Al final salen **las 3 mejoras que más nota le han costado** al alumno, en frases como:

- "Aléjate un poco: pinta a 15–20 cm de la pieza. De media estuviste a 10 cm."
- "Mueve la pistola más rápido: tu velocidad media fue 0,15 m/s y lo correcto es 0,3–0,6 m/s."
- "Aprieta el gatillo antes de entrar en la pieza y suéltalo después de salir: lo hiciste encima de la pieza 8 veces."

Si todo está bien: "¡Buen trabajo! Mantén la misma técnica…".

## 3. Dónde se guardan los informes

Cada práctica guarda tres ficheros y apunta una línea en el histórico del alumno:

```
informes/
  maria_jose_nunez/
    historial.csv                                  ← una fila por intento (nota, nivel, espesor…)
    intento_001_panel_plano_20261104_102030.json   ← todos los datos (para programas)
    intento_001_panel_plano_20261104_102030.csv    ← todos los datos (para Excel)
    intento_001_panel_plano_20261104_102030.png    ← mapa de calor con leyenda en µm
```

La carpeta `informes/` está en la carpeta de datos de usuario de Godot:

- **Mac:** `~/Library/Application Support/Godot/app_userdata/Simulador de pintura VR — IES Vall d'Alba/informes/`
  (en el Finder: menú *Ir → Ir a la carpeta…* y pegar la ruta).
- **Windows:** `%APPDATA%\Godot\app_userdata\Simulador de pintura VR — IES Vall d'Alba\informes\`
  (pegar la ruta en la barra del Explorador).

Los CSV se abren con doble clic en Excel: usan `;` y coma decimal, como Excel en español.

El nombre de la carpeta del alumno se escribe sin tildes ni mayúsculas, así que
"María José Núñez" y "maria jose nuñez" son el mismo alumno. El número de intento sigue
solo: 1, 2, 3…

En el mapa de calor: **azules** = falta pintura (oscuro = sin cubrir), **gris claro** = en
tolerancia, **rojos** = sobra pintura (oscuro = descuelgue).

## 4. Cambiar los valores

Hay dos ficheros (se abren con cualquier editor de texto, punto como decimal):

- `data/evaluacion/por_defecto.tres`: rangos de buena técnica (distancia, velocidad,
  ángulo, solape), umbrales de descuelgue y "sin cubrir", y los **5 pesos principales**
  de la nota.
- `data/criterios_evaluacion.tres`: peso de cada zona (bordes), qué zonas son críticas y
  el tope de nota, el reparto dentro de la técnica, lo que resta cada defecto, el área
  mínima de un defecto, los umbrales de los niveles (5 / 7 / 9) y cuántas recomendaciones
  se dan.

Todos los valores marcados `PENDIENTE VALIDAR (Fede)` son provisionales. Después de
cambiar algo, pasar `tools/check.sh` para comprobar que los ficheros siguen siendo
coherentes.
