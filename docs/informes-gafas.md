# Sacar los informes de las gafas al Mac

Cuando se practica con el simulador **instalado dentro de las Pico** (el APK, sin PC), los
informes de los alumnos se guardan **dentro de la gafa**. Esta guía explica cómo copiarlos
al Mac. No borra nada de las gafas: se puede hacer todas las veces que se quiera.

Hace falta tener el Mac preparado como en [instalacion-mac.md](instalacion-mac.md) (pasos 1
a 5): con eso ya está instalado `adb`, el programa que habla con las gafas por el cable.

## Con el script (lo normal)

1. Enciende la gafa y conéctala al Mac con el **cable USB-C de datos** (el mismo con el que
   se instala el APK). Si son dos gafas, puedes conectar las dos.
2. Abre el **Terminal** y entra en la carpeta del proyecto: escribe `cd ` (con un espacio
   al final), arrastra la carpeta del proyecto a la ventana y pulsa Intro.
3. Pega este comando y pulsa Intro:

   ```bash
   tools/sacar_informes_gafas.sh
   ```

4. Al terminar dice cuántos ficheros ha copiado y dónde. Por defecto, en el **Escritorio**,
   carpeta `informes-gafas`, con una subcarpeta por fecha y hora, y dentro una por gafa
   (con su número de serie). Para abrirla en el Finder, copia el comando `open "…"` que
   escribe al final.

Dentro de la carpeta de cada gafa está lo mismo que en el PC (ver el apartado 4.2 del
[manual del profesor](docente/manual-profesor.md#42-qué-se-guarda-y-dónde)):

```
informes/<alumno>/historial.csv            ← una fila por intento (Excel)
informes/<alumno>/intento_…json/.csv/.png  ← el informe de cada intento
informes/<alumno>/intento_….repeticion     ← la grabación para verla otra vez
historial/intentos.json                    ← la lista de intentos de esa gafa
tutorial/progreso.json                     ← los pasos del tutorial superados
```

Para guardarlos en otra carpeta (por ejemplo, un pendrive), ponla detrás del comando:

```bash
tools/sacar_informes_gafas.sh "/Volumes/PENDRIVE/informes"
```

## Si algo falla

| Qué dice | Qué hacer |
|---|---|
| `no hay gafas listas` | El Mac no ve la gafa. Sigue [instalacion-mac.md](instalacion-mac.md), apartado *El Mac no detecta las gafas*. |
| `Hay gafas que aún no dan permiso a este Mac` | Ponte la gafa y acepta *¿Permitir depuración USB?* con **Permitir siempre**. Repite el comando. |
| `Esta gafa no tiene informes todavía` | En esa gafa aún no se ha terminado ninguna práctica con el APK. |
| `No se han podido leer los datos del simulador` | El simulador de esa gafa no es el que instala `export/instalar_apk.sh` (Android solo deja copiar los datos de un APK de *depuración*, que es el que generamos). Vuelve a instalarlo con los pasos 6 y 7 de [instalacion-mac.md](instalacion-mac.md). **Ojo:** reinstalar no borra los informes, pero *desinstalar* desde las gafas sí. |
| `no se encuentra adb` | Falta el paso 3 de [instalacion-mac.md](instalacion-mac.md). |

## A mano (si el script no funciona)

Es lo mismo que hace el script. Con la gafa conectada:

```bash
"$(brew --prefix)/share/android-commandlinetools/platform-tools/adb" exec-out run-as es.iesvalldalba.simuladorpintura tar -cf - -C files informes > ~/Desktop/informes-gafa.tar
```

Después, doble clic en `informes-gafa.tar` en el Escritorio: el Mac lo abre y crea la
carpeta `informes`.

**Importante:** los nombres y las notas son datos personales del alumnado. Guárdalos solo en
equipos y unidades del centro, y borra la copia del Escritorio cuando los hayas pasado a su
sitio.
