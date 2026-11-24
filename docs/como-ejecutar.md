# Cómo abrir y ejecutar el simulador en el Mac

Guía paso a paso. No hace falta saber programar.

## 1. Instalar Godot 4.7 (solo la primera vez)

El proyecto usa **Godot 4.7** (en concreto la 4.7.2). Con otra versión puede no funcionar.

1. Entra en **github.com/godotengine/godot/releases/tag/4.7.2-stable** y descarga
   **Godot_v4.7.2-stable_macos.universal.zip** (la normal, *no* la ".NET" / "mono").
2. Abre el `.zip` descargado: aparece **Godot.app**.
3. Arrastra **Godot.app** a la carpeta **Aplicaciones** (si ya había otro Godot, sustitúyelo).
4. Ábrelo una vez con doble clic. Si el Mac avisa de que es una app descargada de
   internet, pulsa **Abrir**.

`tools/check.sh` (apartado 3) comprueba la versión: si encuentra otro Godot, descarga
el 4.7.2 dentro del proyecto (`tools/bin/`) y usa ese.

## 2. Descargar el proyecto (solo la primera vez)

Con **GitHub Desktop** (lo más sencillo):

1. *File → Clone repository…* → elige `simulador-pintura-vr` → *Clone*.
2. Apunta la carpeta donde se guarda (por ejemplo `Documentos/GitHub/simulador-pintura-vr`).

Para traer los cambios nuevos más adelante: botón **Fetch origin** y luego **Pull origin**.

## 3. Preparar los tests (solo la primera vez)

1. Abre la app **Terminal** (Aplicaciones → Utilidades → Terminal).
2. Escribe `cd ` (con un espacio al final), arrastra la carpeta del proyecto a la
   ventana del Terminal y pulsa Intro.
3. Escribe esto y pulsa Intro:

   ```bash
   tools/check.sh
   ```

   La primera vez descarga el framework de tests (GUT). Al final debe aparecer
   **TODO CORRECTO**. Si sale **FALLO**, copia todo el texto del Terminal y pásaselo a Claude.

## 4. Abrir el proyecto en Godot

1. Abre **Godot**. Sale el *Gestor de proyectos*.
2. Pulsa **Importar**, busca la carpeta del proyecto y selecciona el fichero
   **project.godot**. Pulsa **Abrir** / **Importar y editar**.
3. La primera vez tarda un poco mientras prepara los ficheros.

Las siguientes veces el proyecto ya aparece en la lista del Gestor de proyectos:
doble clic para abrirlo.

## 5. Ejecutar el simulador (modo escritorio)

- Pulsa el botón **▶ (Ejecutar proyecto)** arriba a la derecha, o **⌘ + B**.
- Arranca la **portada**: la cabina con una pieza recién pintada, el título y el menú
  principal (un clic salta la entrada). Elige **Práctica** (también *Práctica rápida*,
  *Tutorial*, *Repetir sesiones*, *Profesor*, *Ajustes* y *Salir*; ver `portada/README.md`).
- En el Mac no hay gafas, así que arranca en **modo escritorio**. En la parte de abajo
  del editor (pestaña **Salida**) debe aparecer: `[portada] Sin gafas: portada en modo
  escritorio.` y, al entrar en la práctica, `[principal] Sin gafas: modo escritorio.`
- En la práctica se abren dos ventanas: la de la **cabina** (lo que vería el alumno) y la del
  **profesor** (desde la portada, con *Profesor*). **F2** oculta o muestra la del profesor;
  **F3**, el monitor de rendimiento (arriba a la derecha).
- Para ir directamente a la práctica sin portada: abrir `core/principal.tscn` y *Ejecutar
  escena actual* (F6).
- Para cerrar: botón **■ (Detener)** o **⌘ + .**

Capturas de cómo se ve: `docs/capturas/` (cabina, pieza a medio pintar, resultados y
ventana del profesor).

### Una práctica completa con el ratón

1. **Alumno:** en el panel de la izquierda escribe el nombre (con el teclado del ordenador o
   con el de la pantalla) y pulsa **Siguiente**.
2. **Pieza:** elige una; aparece en el caballete. Con **−** / **+** se sube o baja.
3. **¿Qué trabajo vas a hacer?:** elige el trabajo (fondos a la izquierda, acabados a la derecha; el que pide la
   pieza sale el primero) y, abajo, *aprendizaje* (con ayudas) o *examen* (sin ayudas) y la dificultad.
   Pulsa **Siguiente: equipo**, ajusta el equipo y pulsa **Empezar**. Tras la cuenta atrás, a pintar.
4. **Pintar:** la cámara mira la pieza de frente y la pistola está a unos 17 cm de ella.
   - Mueve el ratón: la pistola lo sigue, siempre perpendicular a la pieza y a la misma
     distancia (como el brazo de un pintor). La pintura sale un poco **por debajo** del
     cursor, donde apunta el cono amarillo.
   - **Clic izquierdo mantenido** = gatillo. Empieza la pasada fuera de la pieza, cruza a
     velocidad constante y suelta el clic ya fuera.
   - **Rueda** = acercar / alejar la pistola. El texto de arriba a la izquierda dice la
     distancia a la pieza, el ángulo y la velocidad.
   - Con el ratón **encima del panel de menú** el clic es para el menú y la pistola no pinta.
5. **Terminar:** botón **Terminar** del panel (que mientras se pinta se aparta a un lado).
6. **Resultados:** sale la nota, las métricas y tres consejos. Sobre la pieza se alternan el
   acabado y el **mapa de espesor** (azul = falta, gris = bien, rojo = sobra); los botones
   **Acabado** / **Espesor** lo fijan. Desde ahí: **Siguiente alumno** (misma práctica, solo pide el nombre), **Repetir**, **Cambiar pieza** o **Repetición** (ver `docs/repeticion.md`).
7. **Informe:** se guarda solo al terminar la evaluación (JSON + CSV + PNG del mapa) en la
   carpeta de datos del usuario, `informes/<alumno>/`. En la ventana del profesor, el
   detalle de cada intento dice la ruta, y el botón **Carpeta de datos** abre la carpeta.
   Más detalles en `docs/evaluacion.md`.

### Controles de la pistola sin gafas

| Control | Acción |
|---|---|
| Clic izquierdo (mantenido) | Gatillo (Mayús + clic: medio gatillo; Ctrl + clic: solo aire) |
| Esc | Menú de pausa |
| Tab | Menú de mano (presión, caudal, abanico, lectura en vivo, color, ayudas) |
| Rueda pulsada | Coger el panel que hay debajo y moverlo |
| Flechas | Recorrer listas; con el menú de mano abierto, elegir fila y cambiar su valor |
| Z / X | Girar la pieza en el soporte giratorio (sección de fuselaje) |
| Rueda del ratón | Alejar / acercar la pistola |
| Botón derecho + mover ratón | Mirar alrededor |
| W A S D | Moverse (Q / E: bajar / subir; Mayús: más rápido) |
| 1 / 2 | Cerrar / abrir caudal |
| 3 / 4 | Cerrar / abrir abanico |
| 5 / 6 | Bajar / subir la presión de aire |
| R | Girar la pistola 90° (abanico vertical / horizontal) |
| C | Ayudas visuales: cono e indicador de distancia (en examen no hace nada) |
| H | Ocultar la ayuda |

Estas teclas (y los botones de los mandos) se cambian en `data/controles/por_defecto.tres`;
explicación en `docs/controles.md`.

En el Mac con trackpad, el "botón derecho" es el clic con dos dedos (mantenido).
Con la pistola derecha el abanico sale **vertical**, lo correcto para pasadas horizontales.
Si se pulsa R, el abanico queda tumbado y las pasadas horizontales salen estrechas.

El historial de intentos se guarda en la carpeta de datos del usuario, en
`historial/intentos.json`.

### Tutorial para principiantes

En la primera pantalla, con el nombre escrito, el botón **Tutorial** (junto a **Siguiente**)
abre el tutorial por pasos: distancia, pasada recta, solape y pieza entera, con guías sobre
la pieza (anillo de distancia en colores, bola de ritmo y línea de la siguiente pasada).
Cómo se prueba cada paso con el ratón: `docs/tutorial.md`, apartado *Probarlo sin gafas*.

## 5 bis. Bancos de prueba de un solo módulo (opcional)

Además del simulador completo hay dos escenas para probar una parte suelta. Se abren con
doble clic en el panel **Sistema de archivos** y se ejecutan con **F6**
(*Ejecutar escena actual*; en el Mac puede ser **⌘ + R**):

- `xr/demo/demo_rig_pistola.tscn`: solo el rig y la pistola delante de un panel gris (no se
  pinta). La tecla **G** guarda la telemetría de la pistola en un CSV (la pestaña **Salida**
  dice dónde). Sirve para comprobar el seguimiento de los mandos y el gatillo.
- `paint/demo/demo_pintura.tscn`: solo el sistema de pintura sobre un panel, con pasadas
  automáticas (Espacio) para ver el acabado, el brillo húmedo y los descuelgues.

## 6. Pasar los tests en cualquier momento

En el Terminal, dentro de la carpeta del proyecto:

```bash
tools/check.sh
```

Comprueba que el proyecto se importa sin errores, que las fichas de `data/` son
coherentes y que todos los tests pasan (también uno que recorre una práctica completa
con la escena principal, como en el apartado 5). Úsalo después de cambiar algún valor
de `data/`. Tarda unos 6–8 minutos (hay más de 500 tests, algunos recorren prácticas enteras con todas las piezas).

Los tests del sistema de pintura en la tarjeta gráfica solo se pueden hacer con ventana:
en `tools/check.sh` salen como *pendientes* (es normal). Ver `paint/README.md`.

## Si algo falla

- Copia el texto completo del Terminal o de la pestaña **Salida** de Godot y pásaselo a Claude.
- Si `tools/check.sh` dice que no encuentra Godot o que la versión no es la 4.7, vuelve al
  apartado 1 (o deja que el propio `tools/check.sh` descargue el 4.7.2 en `tools/bin/`).


## Probar la mesa de preparación en escritorio (fase 3d)

1. ▶ `core/principal.tscn`, elegir alumno, pieza, pintura, productos y equipo; en el paso **«Preparación»**, **Mezclar en la mesa**. En
   **«Antes de pintar»** aparece la mesa y la cámara se acerca a ella (la pistola cuelga de su gancho). Con **Ya preparada** no hay mesa: se
   pinta con la mezcla de la ficha y la pistola llena (para probar eso, basta con pintar). El modo feria y el tutorial no la piden.
2. **Coger** una lata: clic izquierdo sobre ella. **Subirla** con Mayús + rueda y **llevarla** sobre el vaso con el ratón. **Inclinarla** con
   la rueda (5° por muesca) hasta que caiga el chorro; otro clic la suelta y vuelve a su sitio.
3. Con unos 200 ml en el vaso: pulsa **T** (la otra mano tapa el orificio de la copa), coge el vaso y viértelo en la copa hasta que **rebose**,
   suéltalo y pulsa **T** otra vez (destapa): el cronómetro grande sobre la copa **arranca solo** y **se para solo** cuando se vacía. Si destapas sin
   llenarla, avisa «Llena la copa hasta que rebose»; si vuelves a tapar mientras mide, «Medición anulada, vuelve a llenar». El resultado sale en el
   paso «Viscosidad».
4. **Llenar el depósito de la pistola** (ya no pasa solo): clic en el vaso, **Mayús + rueda** hasta la altura de la boca de la taza de la pistola
   (la que cuelga del gancho, ~1,24 m; la cámara muestra la mesa y el gancho), llevar el ratón hasta que el pico del vaso quede sobre ella e **inclinar con la rueda**.
   **Ctrl + rueda** gira lo que llevas (para leer la escala de ml del vaso). El nivel del depósito lo enseña la **barra de nivel** pegada a la taza
   (verde, amarilla o roja según lo que queda); el chorro cae vertical dentro de la boca.
4b. **Prueba de abanico**: tecla **G** (coges la pistola), apunta al **cartón** de la mesa y clic: se pinta como la pieza y se ve el abanico. Clic en
   la seta **«Cartón nuevo»** (G para colgar antes la pistola) lo deja en blanco.
4c. **Trapo antiestático**: clic en el trapo amarillo, gira la cámara hacia la pieza (clic derecho y ratón) y arrastra el ratón por ella hasta que el
   cuadro diga «Pieza limpia de polvo». Otro clic lo suelta (vuelve solo a la mesa).
5. **Empezar**: la mesa se oculta, la pistola vuelve a la mano y el depósito tiene lo que **vertiste** en él (si no, la pistola echa solo aire; si es poco, se acaba antes):
   **«Rellenar»** (pintando) abre la mesa con el reloj en marcha y se llena con el mismo gesto.
