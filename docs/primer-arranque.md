# Primer arranque: del Mac a las gafas, paso a paso

Esta es **la lista que hay que seguir el primer día**, en orden. Cada paso dice qué hacer,
cómo saber que ha ido bien y qué hacer si falla. Los detalles están en las guías a las que
se enlaza; aquí está el orden.

**Regla general si algo falla:** copia **todo** el texto del Terminal (o de la pestaña
**Salida** de Godot) y pásaselo a Claude tal cual, diciendo en qué paso estabas. No hace
falta entenderlo.

**Qué hace falta:**

- El MacBook con conexión a internet y unos **15 GB libres** (Godot, Android y las
  plantillas ocupan bastante).
- Unas **2 horas** la primera vez (casi todo son descargas que van solas).
- Para la parte de las gafas: una Pico 4 Enterprise **cargada** y su **cable USB-C de datos**
  (el que venía con la gafa).

---

## Parte 1 · Probarlo en el Mac sin gafas (≈ 45 min)

### Paso 1. Descargar el proyecto con GitHub Desktop

1. Si no lo tienes, instala **GitHub Desktop** (desktop.github.com) e inicia sesión con tu
   cuenta de GitHub.
2. *File → Clone repository…* → pestaña *GitHub.com* → `fedevalls93/simulador-pintura-vr` →
   **Clone**. Apunta dónde lo guarda (normalmente *Documentos → GitHub →
   simulador-pintura-vr*).
3. Arriba, en **Current branch**, debe poner **main**. (Si este Pull Request aún no está
   fusionado, elige la rama `claude/loving-meitner-hlfxjb`.)

**Ha ido bien si** en el Finder ves la carpeta con `project.godot`, `docs`, `tools`…

**Si falla:** si no aparece el repositorio en la lista, comprueba que has entrado con la
cuenta `fedevalls93`. Para traer cambios nuevos otro día: **Fetch origin** y luego **Pull origin**.

### Paso 2. Instalar Godot 4.7.2

Sigue [como-ejecutar.md](como-ejecutar.md), apartado 1. Importante: **la 4.7.2**, no "la
última". Enlace directo:
`github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_macos.universal.zip`

**Ha ido bien si** Godot se abre con su *Gestor de proyectos*.

**Si falla:** *"no se puede abrir porque procede de un desarrollador no identificado"* →
*Ajustes del Sistema → Privacidad y seguridad*, abajo del todo, **Abrir igualmente**.

### Paso 3. Comprobar el proyecto con los tests

1. Abre el **Terminal** (⌘ + espacio, escribe `Terminal`, Intro).
2. Escribe `cd ` (con un espacio), arrastra la carpeta del proyecto a la ventana y pulsa Intro.
3. Pega esto y pulsa Intro:

   ```bash
   tools/check.sh
   ```

   La primera vez descarga el programa de tests (GUT). Tarda **6–8 minutos**.

**Ha ido bien si** al final pone **TODO CORRECTO** (salen unos 510 tests: todos pasan salvo 4
*pendientes*, que son los de la tarjeta gráfica y es normal).

**Si falla:**
- `permission denied` → escribe `bash tools/check.sh`.
- `no such file or directory` → no estás en la carpeta del proyecto (repite el punto 2).
- Sale **FALLO** → copia todo el texto y pásaselo a Claude.

### Paso 4. Abrir el proyecto en Godot

1. Abre Godot → **Importar** → busca la carpeta del proyecto → elige **project.godot** →
   **Importar y editar**.
2. La primera vez tarda uno o dos minutos preparando ficheros (barra de progreso abajo).

**Ha ido bien si** se abre el editor sin ventanas de error.

**Si falla:** si sale un aviso de *"proyecto creado con otra versión de Godot"*, es que no
estás usando la 4.7.2 (vuelve al paso 2). Si sale algo en rojo en la pestaña **Salida**
(abajo), cópialo para Claude, pero sigue: muchas veces son avisos sin importancia.

### Paso 5. Probar el simulador con ratón y teclado

Pulsa **▶** (arriba a la derecha) o **⌘ + B**. Se abren dos ventanas: la **cabina** (lo que
vería el alumno) y la del **profesor**. Los controles están en [como-ejecutar.md](como-ejecutar.md),
apartado 5. Haz esta lista y marca lo que funcione:

- [ ] **Práctica:** escribe un nombre → **Siguiente** → elige una pieza → **Siguiente** →
  el trabajo y el modo **aprendizaje** → **Siguiente: equipo** → **Empezar**. Pinta con el **clic izquierdo mantenido**
  (rueda = distancia), con pasadas de lado a lado, y pulsa **Terminar**.
- [ ] **Resultados:** sale la nota, los consejos y el mapa de espesor sobre la pieza
  (botones **Acabado** / **Espesor**).
- [ ] **Repetición:** botón **Repetición** o toca un defecto de la lista: una pistola azul
  repite lo que hiciste. **Volver a resultados**.
- [ ] **Todas las piezas:** **Cambiar pieza** y prueba las 9 (las 6 aeronáuticas también:
  fuselaje, capó, borde de ataque, alerón, puerta de inspección y compuerta de tren).
- [ ] **Examen:** una práctica en modo **examen**: no hay cono (la tecla **C** no lo
  enciende), ni zonas en color, ni distancia/velocidad en pantalla.
- [ ] **Siguiente alumno:** desde resultados; solo pide el nombre. Desde ahí, **Tutorial**.
- [ ] **Tutorial:** los cuatro pasos (cómo hacerlos con el ratón: [tutorial.md](tutorial.md),
  *Probarlo sin gafas*).
- [ ] **Ventana del profesor:** historial, **Ver repetición** de un intento, **Carpeta de
  datos** (abre los informes: JSON, CSV para Excel y PNG del mapa de calor).
- [ ] **Sonido:** se oye la extracción y el compresor; la pistola sisea al pintar; los botones
  hacen clic (los de la ventana del profesor no).

**Si algo falla:** apunta qué estabas haciendo, copia la pestaña **Salida** de Godot y
pásaselo a Claude. Para cerrar: **■** o **⌘ + .**

---

## Parte 2 · Llevarlo a las Pico (≈ 1 h, casi todo descargas)

Antes de empezar: **cierra Godot** (menú *Godot → Salir de Godot*).

### Paso 6. Preparar el Mac para Android

Sigue [instalacion-mac.md](instalacion-mac.md), **pasos 1, 3 y 4**: Homebrew, y después un
solo comando, `export/preparar_mac.sh`, que instala Java, el SDK de Android, las plantillas de
exportación y el plugin de las Pico, y deja puestas sus rutas en Godot.

**Ha ido bien si** termina con **MAC PREPARADO**.

**Si falla:** `command not found: brew` → falta el final del paso 1 de esa guía (*Next
steps*). Si se corta una descarga, vuelve a ejecutar el mismo comando: lo ya descargado no
se repite.

### Paso 7. Activar el modo desarrollador en la gafa

[instalacion-mac.md](instalacion-mac.md), **paso 5** (pulsar 7 veces en *Versión de
software* y activar **Depuración USB**). Una vez por gafa.

**Si falla:** si no aparece *Desarrollador*, la gafa está bloqueada por la gestión del
centro: hay que pedir que permitan la depuración USB.

### Paso 8. Generar el APK

```bash
export/exportar_android.sh
```

La primera vez tarda bastante (descarga Gradle). **Ha ido bien si** dice **APK listo**.

**Si falla:** *"Could not download"* o *"Too Many Requests"* → espera dos minutos y repítelo.
*"Godot no encuentra Java o el SDK"* → [instalacion-mac.md](instalacion-mac.md), paso 4.

### Paso 9. Instalarlo en la gafa

Conecta la gafa por cable, acepta en las gafas *"¿Permitir depuración USB?"* (**Permitir
siempre**) y:

```bash
export/instalar_apk.sh
```

**Ha ido bien si** el simulador se abre solo en la gafa. Más tarde se abre desde
*Biblioteca → Orígenes desconocidos → Simulador de pintura VR*.

**Si falla:** [instalacion-mac.md](instalacion-mac.md), apartado *El Mac no detecta las gafas*
(casi siempre es el cable o el aviso de permiso sin aceptar).

### Paso 10. Primera prueba con las gafas puestas

Sigue el **orden recomendado** de [pruebas-pendientes-gafas.md](pruebas-pendientes-gafas.md)
(los puntos que hablan del PC se hacen más tarde, en el paso 12). Para ver los mensajes del
simulador mientras lo usas (FPS cada 5 s y errores), con la gafa conectada:

```bash
"$(brew --prefix)/share/android-commandlinetools/platform-tools/adb" logcat -s godot
```

(**Control + C** para parar.) Apunta lo que no vaya bien y pásaselo a Claude junto con esas
líneas. Lo más importante de esta primera vez: que no maree (la cabina quieta y a escala
real), que el rayo maneje los menús, que se pueda pintar y que vaya fluido.

**Ha ido bien si** en las líneas del registro salen `[calidad] Preset 'Pico standalone'
aplicado.`, `[calidad] Resolución de render: … por ojo (escala 1.00).` y, cada 5 s (también
mientras se pinta), `[rendimiento] … FPS …` cerca de 72. Esa línea termina diciendo en qué
fase se ha medido y cuántos errores lleva (`fase: pintando | errores: ninguno`).

**Tres ajustes de `project.godot` que tienen que estar** (sección `[xr]`; ya vienen puestos y
un test avisa si se pierden). Sin ellos, la Pico 4 Enterprise no funciona; el motivo de cada
uno está en [dependencias.md](dependencias.md), *Ajustes de OpenXR necesarios para las Pico*:

```ini
openxr/target_api_version="1.0.0"
openxr/foveation_eye_tracked=false
openxr/foveation_with_subsampled_images=false
```

**Si falla:**
- **La app se cierra nada más abrirla** (el runtime de Pico se cae): comprueba que en
  `project.godot`, sección `[xr]`, está la línea `openxr/foveation_eye_tracked=false`. La
  Pico 4 Enterprise no tiene seguimiento de ojos y, sin esa línea, Godot pide un foveado que
  sigue los ojos y el runtime se cae. Ya viene puesta; si se ha perdido (por ejemplo, al
  guardar ajustes del proyecto desde el editor de Godot), vuelve a ponerla y genera otra vez
  el APK (paso 8). Detalle en [dependencias.md](dependencias.md).
- **La imagen sale deformada, estirada o no se puede leer:** falta
  `openxr/foveation_with_subsampled_images=false` en la misma sección. Ponla y genera otra
  vez el APK.
- **Los mandos no tienen señal y la pistola se queda en el suelo** (en el registro sale
  `[xr] Mando derecha SIN SEÑAL`): falta `openxr/target_api_version="1.0.0"` en la misma
  sección (con OpenXR 1.1 la Pico no da los mandos). Ponla y genera otra vez el APK.
- **Sale `[registro] Error repetido en cada frame …`:** es un error que Godot escribiría en
  cada frame; se escribe una vez y después se calla para que no tape lo demás. Si sale
  también `[diagnostico] Multivista: …`, el simulador está buscando solo qué ajuste lo
  provoca (2–3 segundos; puede notarse un instante el panel de menú quieto o los bordes con
  más dientes de sierra). **Copia para Claude todas las líneas `[registro]` y
  `[diagnostico]`**, sobre todo la que dice `el error desaparece sin …`.
- **Sale `Property not found: 'xr/openxr/extensions/hand_tracking'`:** no impide nada, pero
  no debería salir; es la línea `openxr/extensions/hand_tracking=false` de la misma sección,
  que se ha perdido.
- **Al tocar el nombre del alumno se abre el teclado de las gafas** y se queda bloqueado: no
  debería pasar (el simulador usa su propio teclado en pantalla). Quítate las gafas, cierra
  la app desde el menú de la Pico y avisa a Claude.
- **Va a tirones o lento** (FPS muy por debajo de 72): copia 3 o 4 líneas `[rendimiento]`
  seguidas para Claude. Lo que se puede bajar está en [rendimiento.md](rendimiento.md),
  *Pico: lo que se ha recortado*.

### Paso 11. Sacar los informes de la gafa al Mac

```bash
tools/sacar_informes_gafas.sh
```

Deja una copia en el Escritorio, carpeta `informes-gafas`. Detalles: [informes-gafas.md](informes-gafas.md).

---

## Parte 3 · El PC del centro (otro día)

### Paso 12. Versión de Windows con las gafas por cable

En el Mac:

```bash
export/exportar_windows.sh
```

Crea `export/build/SimuladorPinturaVR-windows.zip`. Llévalo al PC en un pendrive y sigue
[instalacion-pc.md](instalacion-pc.md). Después, el orden recomendado de
[pruebas-pendientes-gafas.md](pruebas-pendientes-gafas.md) completo.

---

## Y después

- **Para dar clase:** [docente/manual-profesor.md](docente/manual-profesor.md) y las fichas de
  práctica de [docente/](docente/README.md).
- **Valores que tiene que validar Fede** (espesores, distancias…):
  [docente/valores-pendientes-validar.md](docente/valores-pendientes-validar.md).
- **Lo que está a medias o falta por comprobar:** [revision.md](revision.md).
