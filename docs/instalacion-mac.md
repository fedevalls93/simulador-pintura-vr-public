# Instalación en el Mac: exportar el APK e instalarlo en las Pico

Guía paso a paso para dejar el MacBook listo para generar el simulador para las gafas
(APK de Android) y meterlo en las Pico 4 Enterprise por cable USB. No hace falta saber
programar: hay que copiar y pegar comandos en el **Terminal**.

> Si es la primera vez, empieza por [primer-arranque.md](primer-arranque.md): dice en qué
> orden hacer esta guía y las demás.

**Cuánto tarda:** la primera vez, alrededor de una hora (casi todo son descargas: unos
5 GB en total). Después, generar e instalar el APK son dos comandos y un par de minutos.

**Cómo usar el Terminal:** está en *Aplicaciones → Utilidades → Terminal* (o pulsa
**⌘ + espacio**, escribe `Terminal` e Intro). Cada bloque gris de esta guía es **un**
comando: cópialo entero (en GitHub, con el botón de copiar que sale al pasar el ratón por
encima), pégalo en el Terminal con **⌘ + V** y pulsa Intro. Espera a que termine (vuelve a
salir el símbolo `%` al final de la última línea) antes de pegar el siguiente. Si un comando
pide la **contraseña**, es la del Mac; al escribirla no se ve nada: es normal.

**Entrar en la carpeta del proyecto** (muchos pasos lo piden): escribe `cd ` (con un
espacio al final), arrastra la carpeta del proyecto desde el Finder a la ventana del
Terminal y pulsa Intro. Si la descargaste con GitHub Desktop, suele estar en
*Documentos → GitHub → simulador-pintura-vr*.

**Si algo sale mal:** copia todo el texto del Terminal y pásaselo a Claude.

---

## Paso 1. Homebrew (instalador de programas)

Homebrew instala con un comando los programas que necesita Android (Java, herramientas
de Google). Si ya lo tienes (el comando `brew --version` responde con un número), salta
al paso 2.

1. Pega este comando y pulsa Intro:

   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

2. Te pedirá la **contraseña del Mac** (al escribirla no se ve nada: es normal) y que
   pulses Intro para confirmar. Tarda unos minutos.
3. Al terminar, Homebrew muestra un apartado **"Next steps"** con dos comandos que
   empiezan por `echo` y `eval`. Cópialos y ejecútalos tal cual (sirven para que el
   Terminal encuentre `brew`).
4. Cierra el Terminal y ábrelo de nuevo. Comprueba que funciona:

   ```bash
   brew --version
   ```

## Paso 2. Godot

El proyecto usa **Godot 4.7.2** exactamente. **No** descargues "la última versión" de la
web de Godot: puede ser otra (4.8…) y el proyecto, las plantillas de exportación y el
plugin de las Pico están probados con la 4.7.2.

1. Descarga este fichero (pega la dirección en Safari):
   **github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_macos.universal.zip**
   (es la versión normal, *no* la ".NET" / "mono").
2. Abre el `.zip` (doble clic en *Descargas*), arrastra **Godot.app** a **Aplicaciones**
   (sustituye la anterior si la había) y ábrelo una vez con doble clic. Si el Mac avisa de
   que viene de internet, pulsa **Abrir**. Si dice que *no se puede abrir*: *Ajustes del
   Sistema → Privacidad y seguridad*, abajo, **Abrir igualmente**.
3. Abre el proyecto como explica [como-ejecutar.md](como-ejecutar.md) (apartados 2 y 4) y
   **cierra Godot** (menú *Godot → Salir de Godot*). Godot prepara así sus carpetas de
   configuración.

## Paso 3. Java, SDK de Android, plantillas y plugin de las Pico (un solo comando)

En el Terminal, entra en la carpeta del proyecto: escribe `cd ` (con un espacio al
final), arrastra la carpeta del proyecto a la ventana del Terminal y pulsa Intro.
Después:

```bash
export/preparar_mac.sh
```

Este comando instala, por orden:

1. **Java 17** (Temurin) y las **herramientas de Android** de Google (incluye `adb`, el
   programa que habla con las gafas por el cable). Puede pedir la contraseña del Mac.
2. Las **plantillas de exportación** de Godot (~1,2 GB): lo que convierte el proyecto en
   un APK o en un `.exe`.
3. Los paquetes del **SDK de Android** en las versiones exactas que pide tu Godot, y
   acepta las licencias de Google.
4. El plugin **Godot OpenXR Vendors**, que hace que el APK funcione en las Pico.

Tarda bastante (descarga varios GB). Al final escribe **MAC PREPARADO** y dos rutas:
**Java SDK Path** y **Android SDK Path**. El propio comando ya las deja puestas en Godot
(por eso Godot tiene que estar cerrado mientras se ejecuta); el paso 4 es solo para
comprobarlo.

Se puede repetir cuando quieras (por ejemplo, después de actualizar Godot): lo que ya
está instalado no se vuelve a descargar.

## Paso 4. Comprobar que Godot sabe dónde están Java y Android (solo una vez)

Normalmente el paso 3 ya lo ha hecho. Compruébalo así (y si las casillas están vacías o
tienen otra ruta, rellénalas):

1. Abre Godot y el proyecto.
2. Menú **Editor → Configuración del editor…** (en inglés: *Editor → Editor Settings…*).
3. En la lista de la izquierda, baja hasta **Exportar → Android** (*Export → Android*).
4. Rellena:
   - **Java SDK Path:** la ruta que escribió el paso 3 (algo como
     `/Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home`).
   - **Android SDK Path:** la otra ruta (algo como
     `/opt/homebrew/share/android-commandlinetools`).
5. Cierra la ventana y **cierra Godot** (así se guarda la configuración y Godot crea la
   clave con la que firma los APK de prueba).

## Paso 5. Activar el modo desarrollador en cada Pico (solo una vez por gafa)

Sin esto las gafas no dejan instalar el APK desde el Mac. Hazlo en **las dos** gafas.

1. Ponte las gafas y abre **Ajustes** (*Settings*).
2. Ve a **General → Acerca de** (*General → About*).
3. Pulsa **7 veces seguidas** sobre **Versión de software** (*Software Version*) hasta
   que aparezca un aviso de que ya eres desarrollador.
4. Vuelve atrás: aparece un apartado nuevo, **Desarrollador** (*Developer*).
5. Entra y activa **Depuración USB** (*USB Debugging*).
6. Si existe la opción **Instalar desde orígenes desconocidos** (*Unknown sources*),
   actívala también.

Las Pico **Enterprise** pueden estar gestionadas por el centro (Pico Business Suite /
modo quiosco). Si no aparece el apartado *Desarrollador* o no se puede activar, hay que
pedir al responsable de las gafas que permita la depuración USB en su política.

## Paso 6. Generar el APK

En el Terminal, dentro de la carpeta del proyecto:

```bash
export/exportar_android.sh
```

La primera vez tarda varios minutos (descarga Gradle, el compilador de Android, y sus
piezas). Al final dice **APK listo** y dónde está: `export/build/simulador-pintura-pico.apk`.
Si falla con mensajes de **"Could not download"** o **"Too Many Requests"**, es la conexión
a internet: espera un par de minutos y repite el comando (lo ya descargado no se repite).

Repite este paso cada vez que haya cambios en el proyecto (después de traerlos con
GitHub Desktop).

## Paso 7. Instalar el APK en las gafas

1. Enciende las gafas y conéctalas al Mac con un **cable USB-C de datos** (el que venía
   con las gafas sirve; muchos cables de carga baratos **no** llevan datos).
2. La primera vez, el Mac puede preguntar **"¿Permitir que el accesorio se conecte?"**:
   pulsa **Permitir**.
3. La primera vez, dentro de las gafas sale **"¿Permitir depuración USB?"**: marca
   **Permitir siempre desde este ordenador** y pulsa **Aceptar**.
4. En el Terminal:

   ```bash
   export/instalar_apk.sh
   ```

   Si hay **dos gafas conectadas**, lo instala en las dos. Al terminar abre el simulador.

5. Para abrirlo más tarde sin el Mac: en las gafas, **Biblioteca → Orígenes
   desconocidos** (*Library → Unknown sources*) → **Simulador de pintura VR**.

### Ver los mensajes del simulador (rendimiento y errores)

Con las gafas conectadas y el simulador abierto:

```bash
"$(brew --prefix)/share/android-commandlinetools/platform-tools/adb" logcat -s godot
```

Cada 5 segundos sale una línea `[rendimiento]` con los FPS (deben estar cerca de 72) y el
tiempo de frame. Para parar: **Control + C**. Si hay errores, copia el texto y pásaselo
a Claude.

---

## El Mac no detecta las gafas

Primero mira qué ve el Mac:

```bash
"$(brew --prefix)/share/android-commandlinetools/platform-tools/adb" devices
```

**No sale ninguna línea debajo de "List of devices attached":**

1. Comprueba que las gafas están **encendidas y despiertas** (pantalla activa, no en reposo).
2. **Cambia de cable.** Es la causa más habitual: el cable solo carga y no pasa datos.
   Prueba con el cable original de las gafas o con otro USB-C de datos.
3. Conecta el cable **directamente al Mac**, sin hubs ni adaptadores, y prueba el otro puerto.
4. Revisa que la **Depuración USB** sigue activada (paso 5). Tras algunas
   actualizaciones del sistema de las gafas se desactiva sola.
5. Si el Mac preguntó *"¿Permitir que el accesorio se conecte?"* y se pulsó *No
   permitir*: desconecta, vuelve a conectar y pulsa **Permitir**. Si ya no pregunta,
   revisa *Ajustes del Sistema → Privacidad y seguridad → Permitir que los accesorios
   se conecten*.
6. Reinicia la conexión de `adb` y vuelve a mirar:

   ```bash
   "$(brew --prefix)/share/android-commandlinetools/platform-tools/adb" kill-server
   ```

   ```bash
   "$(brew --prefix)/share/android-commandlinetools/platform-tools/adb" devices
   ```

7. Reinicia las gafas (mantén pulsado el botón de encendido → *Reiniciar*).

**Sale la gafa con la palabra `unauthorized`:** ponte las gafas: está esperando el aviso
*"¿Permitir depuración USB?"*. Acéptalo con *Permitir siempre*. Si no ves el aviso,
desactiva y vuelve a activar la *Depuración USB* en *Ajustes → Desarrollador* y
reconecta el cable.

**Sale `offline`:** desconecta y vuelve a conectar el cable; si sigue, haz el punto 6.

**Sale `device`:** el Mac ve las gafas. Si `export/instalar_apk.sh` falla igualmente,
copia el texto del Terminal y pásaselo a Claude.

**Si nada funciona:** las gafas pueden estar bloqueadas por la gestión del centro (ver
el final del paso 5).

## Si un comando del Terminal falla

| Qué dice | Qué hacer |
|---|---|
| `permission denied` | Escribe `bash ` (con espacio) delante del comando, por ejemplo `bash export/preparar_mac.sh`. |
| `no such file or directory` | No estás dentro de la carpeta del proyecto: repite "Entrar en la carpeta del proyecto" (arriba). |
| `command not found: brew` | Falta el punto 3 del paso 1 (los dos comandos de *Next steps*). Cierra y abre el Terminal. |
| `no se encuentra Godot` | Godot.app no está en *Aplicaciones* o no se llama así (paso 2). |
| Cualquier otra cosa | Copia todo el texto del Terminal y pásaselo a Claude. |

## Sacar los informes de las gafas

Las prácticas hechas con el APK se guardan dentro de la gafa. Para copiarlas al Mac:
[informes-gafas.md](informes-gafas.md) (un comando: `tools/sacar_informes_gafas.sh`).

## Otras cosas

- **Probar el preset de las Pico en el Mac** (sin gafas, aproximado: el Mac no tiene el
  mismo chip):

  ```bash
  /Applications/Godot.app/Contents/MacOS/Godot --path . --rendering-method mobile -- --calidad=pico_standalone
  ```

- **Exportar la versión de Windows** para el PC del centro: ver `docs/instalacion-pc.md`.
- **Actualizar Godot:** no lo hagas por tu cuenta. Si algún día hay que cambiar de versión,
  Claude cambiará el número en `tools/comun.sh` y en estas guías; entonces se descarga la
  nueva (paso 2) y se vuelve a ejecutar `export/preparar_mac.sh`.
