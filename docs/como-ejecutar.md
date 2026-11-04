# Cómo abrir y ejecutar el simulador en el Mac

Guía paso a paso. No hace falta saber programar.

## 1. Instalar Godot (solo la primera vez)

1. Entra en **godotengine.org/download/macos** y descarga la versión **Godot Engine**
   estable más reciente (la normal, *no* la ".NET").
2. Abre el `.zip` descargado: aparece **Godot.app**.
3. Arrastra **Godot.app** a la carpeta **Aplicaciones**.
4. Ábrelo una vez con doble clic. Si el Mac avisa de que es una app descargada de
   internet, pulsa **Abrir**.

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
- En el Mac no hay gafas, así que arranca en **modo escritorio**. En la parte de abajo
  del editor (pestaña **Salida**) debe aparecer: `[principal] Sin gafas: modo escritorio.`
- De momento la ventana sale **gris y vacía**: es normal, el esqueleto todavía no tiene
  cabina, pieza ni pistola.
- Para cerrar: botón **■ (Detener)** o **⌘ + .**

## 5 bis. Probar los menús, las piezas y el panel del profesor (sin gafas)

Mientras la escena principal no tenga todavía cabina, rig y pistola, hay una escena de prueba
con todo lo de los menús:

1. En el panel **Sistema de archivos** de Godot (abajo a la izquierda) abre
   `ui/demo/prueba_flujo.tscn` con doble clic.
2. Pulsa **F6** (o el botón **▶ Ejecutar escena actual**, arriba a la derecha).
3. Se abren dos ventanas: la de la cabina (pieza en el caballete y panel de menú) y la del
   **profesor**. **F2** oculta o muestra la del profesor.
4. Maneja el panel con el ratón: escribe un nombre (con el teclado del ordenador o el de la
   pantalla), elige pieza, producto y modo y pulsa **Empezar**.
5. En esta escena la pistola y la nota son **simuladas** (una pistola que barre la pieza sola y
   un resultado inventado): sirven para ver que los menús, las ayudas y el panel del profesor
   funcionan, no para evaluar nada.

El historial de intentos se guarda en la carpeta de datos del usuario (botón **Carpeta de
datos** de la ventana del profesor), en `historial/intentos.json`.

## 5 ter. Probar la pistola sin gafas (escena de prueba)

Mientras la escena principal no tenga todo montado, la pistola se prueba en una escena aparte:

1. En el panel **Sistema de archivos** (abajo a la izquierda) abre `xr/demo/` y haz doble clic en
   **demo_rig_pistola.tscn**.
2. Pulsa **F6** (*Ejecutar escena actual*; en el Mac puede ser **⌘ + R**).
3. Sale un panel gris y la pistola delante. Los controles aparecen escritos arriba a la izquierda:

   | Control | Acción |
   |---|---|
   | Botón derecho + mover ratón | Mirar alrededor |
   | W A S D | Moverse (Q / E: bajar / subir; Mayús: más rápido) |
   | Rueda del ratón | Alejar / acercar la pistola |
   | Clic izquierdo | Gatillo (Mayús + clic: medio gatillo) |
   | 1 / 2 | Cerrar / abrir caudal |
   | 3 / 4 | Cerrar / abrir abanico |
   | R | Girar el abanico (horizontal / vertical) |
   | C | Mostrar / ocultar el cono de pulverización |
   | H | Ocultar la ayuda |
   | G | Guardar la telemetría en un CSV (la pestaña **Salida** dice dónde) |

   En el Mac con trackpad, el "botón derecho" es el clic con dos dedos (mantenido).
4. Arriba a la izquierda se ven la distancia a la pieza, el ángulo, la velocidad, el gatillo y el caudal.
   Todavía **no se pinta**: eso llega con el sistema de pintura (paint/).

## 6. Pasar los tests en cualquier momento

En el Terminal, dentro de la carpeta del proyecto:

```bash
tools/check.sh
```

Comprueba que el proyecto se importa sin errores, que las fichas de `data/` son
coherentes y que todos los tests pasan. Úsalo después de cambiar algún valor de `data/`.

## Si algo falla

- Copia el texto completo del Terminal o de la pestaña **Salida** de Godot y pásaselo a Claude.
- Si `tools/check.sh` dice que no encuentra Godot, comprueba que **Godot.app** está en
  **Aplicaciones** con ese nombre exacto.
