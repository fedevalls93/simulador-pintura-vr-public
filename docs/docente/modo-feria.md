# Modo feria — guía de una página

Para llevar las gafas a una feria o exposición: público que **nunca ha usado VR ni ha pintado**,
unos **3 minutos por persona** y relevo rápido. Pantallas enormes, pocas palabras, nada que pueda
estropearse. Sin nombres ni datos personales.

## Qué ve el visitante

1. **Espera:** «Ponte las gafas y aprieta el gatillo». En una esquina, discreto, para ti: **visitantes de
   hoy** y **mejor nota de hoy** (sin nombres).
2. **Mano:** dos botones enormes, *Izquierda* o *Derecha* (la pistola va a esa mano).
3. **Mini tutorial (unos 45 s, se puede saltar):** coger la pistola → distancia buena (semáforo en verde) →
   apretar el gatillo → velocidad buena.
4. **Reto (90 s):** pintar una pieza sencilla con esmalte monocapa, nivel Fácil, con las ayudas en directo y
   el mapa de calor a la vista. Acaba al agotarse el tiempo o con «Ya he terminado».
5. **Resultado:** nota de **0 a 100**, mapa de calor y **2-3 consejos** de lo que más falló. Si supera la
   mejor nota del día, se celebra (banner y confeti).
6. **Siguiente persona:** todo como al principio en unos segundos (pieza limpia, ajustes por defecto, mano a
   preguntar).

Si alguien **se quita las gafas más de 5 s** en cualquier momento, el simulador vuelve **solo** a la espera.

## Cómo activarlo

La vía normal es la **opción «Modo feria» del menú principal** (la portada), que está también en el APK de
las Pico. Las demás vías siguen funcionando como alternativas.

| Dónde | Qué hacer |
|---|---|
| **Menú principal (gafas, APK y PC)** | En la portada, elegir **Modo feria** (entre *Repetir sesiones* y *Profesor*) y contestar **Sí** a «¿Activar el modo feria?». **No** (o **B** / **Esc**) cancela, y si nadie contesta en 20 s la pregunta se cierra sola. |
| Alternativa: **PC con pantalla** | En la ventana del profesor, botón **MODO FERIA**. |
| Alternativa: **con las gafas puestas** | En la **portada**, mantener **los dos grips + el botón de menú del mando izquierdo**, los tres a la vez, **5 s**. Sale el aviso «Entrando en el modo feria…». No hay que tocar ningún menú. |
| Alternativa: **PC sin gafas (pruebas)** | En la portada, mantener la tecla **F9** 5 s. |

Queda **guardado**: si la app se cuelga o se reinicia, **arranca directamente en feria**.

## Cómo salir

No hay botón en pantalla para el visitante. Se sale con:

- **Combinación de botones** (sin PIN): **los dos grips + el botón de menú del mando izquierdo**, a la vez,
  **5 s** (barra «Saliendo del modo feria…» arriba). En el PC, mantener **F9** 5 s.
- En el PC, botón **SALIR DEL MODO FERIA** de la ventana del profesor.

Al salir vuelve la portada y ya no arranca en feria. Se cambian la combinación y el tiempo en
`data/feria/por_defecto.tres` (`combinacion_salida_vr`, `tecla_salida_escritorio`, `segundos_salida`).

## Qué NO hace en feria

No hay pausa, menú de mano, ajustes, informes, historial ni grabaciones, y los pomos de la pistola no se
tocan. Lo único que se guarda es el **contador del día y la mejor nota** (`feria.cfg`), que **se reinician
cada día** (la fecha la da el reloj de las gafas: que esté bien puesta). Tus ajustes de siempre
(mano, estatura, volumen) no se tocan.

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| Se aprieta el gatillo y no pasa nada | Mira si el mando tiene pilas y señal; apuntar con el rayo al panel y pulsar también vale. |
| La app se ha cerrado o colgado | Ábrela otra vez: arranca sola en feria. |
| Sale la portada o el menú de siempre | El modo no estaba activo: actívalo de nuevo (arriba, **Modo feria** en el menú principal). |
| Una persona queda a medias | Se resuelve sola: quitarse las gafas 5 s o «Siguiente persona». En el PC, **F10** vuelve a la espera. |
| Nota baja y «casi no has pintado» | Normal si no apretó el gatillo apuntando a la pieza. |
| No consigo salir | Mantén la combinación **sin soltar ninguno de los tres botones** los 5 s. Último recurso: conectar por `adb` y borrar `feria.cfg` de los datos de la app (o `adb shell pm clear es.iesvalldalba.simuladorpintura`, que borra todos los datos). |

## Ver en una pantalla lo que hace el visitante

- **Versión del PC (Windows con GPU):** al activar el modo se abre la **vista de espectador** (`VistaEspectador`):
  lo que pinta el visitante y, al terminar, la nota y el mapa de calor en grande. Se puede sacar a un proyector
  o a un segundo monitor.
- **APK en las Pico: la vista de espectador NO existe.** Comprobado en el código: solo se crea en el PC con
  ventana (no en Android ni en headless) y el preset de las Pico la deja a 0 Hz. Para ver algo hay que mostrar
  lo que ve la gafa desde fuera. Dos opciones, **ninguna probada todavía con las Pico 4 de Fede**:

**a) Por cable USB con scrcpy** (gratuito; Windows, Mac y Linux). Duplica en el ordenador la pantalla de la gafa.

1. En la gafa: activar el **modo desarrollador** y la **depuración USB** (Ajustes → General → Acerca de /
   Desarrollador; los nombres exactos cambian según la versión del sistema Pico). Conectar el cable USB-C al
   ordenador del profesor y aceptar en la gafa «¿Permitir depuración USB?» (hay que ponérsela para verlo).
2. Instalar `adb` y `scrcpy` **en el ordenador del profesor** (no en el proyecto):
   - **Windows** (PowerShell): `winget install --id Genymobile.scrcpy` (trae `adb`). Si no hay `winget`: bajar
     el `.zip` de scrcpy de github.com/Genymobile/scrcpy/releases y descomprimirlo.
   - **Mac** (Terminal): `brew install scrcpy` y `brew install --cask android-platform-tools` (`adb`).
3. Comprobar que se ve la gafa y abrir la pantalla:
   - **Windows:** `adb devices` y, después, `scrcpy --no-audio --max-fps 30`
   - **Mac:** `adb devices` y, después, `scrcpy --no-audio --max-fps 30`
   (Con varias gafas conectadas: `scrcpy -s NUMERO_DE_SERIE`, el que sale en `adb devices`.)

**b) Plan B por Wi-Fi: «Cast to Browser» de Pico.** La gafa trae la función de **transmitir** («Cast») con la
opción **Cast to Browser**: sale un código o una dirección y se abre en un navegador **Chromium** (Chrome,
Edge) de un ordenador o móvil **en la misma red Wi-Fi**. Si la red de la feria es mala o bloquea la conexión
entre dispositivos, usa el **móvil como punto de acceso** para la gafa y el ordenador.

**Qué se verá, sin garantías:** un ojo o los dos, la resolución y el retraso dependen de lo que muestre la
gafa y de la conexión; **hay que probarlo antes de la feria** y apuntar el resultado en
`docs/pruebas-pendientes-gafas.md`. Ninguna de las dos opciones lleva código del proyecto.

## Consejos para el stand

- **Higiene:** limpia la almohadilla y la zona de la frente entre personas (toallita con alcohol; las lentes,
  solo con paño seco) o usa **cubrecaras desechables**. Mandos y correas, también.
- **Batería:** llévalas **cargadas** y, si puedes, **enchufadas**; lleva **pilas de repuesto para los
  mandos** y **un segundo par de gafas** (relevo en las horas punta).
- **Cable de carga:** USB-C largo, fijado a la mesa y fuera de donde se mueve el visitante. Con cable no
  hay que dejar la gafa colgando.
- **Sitio:** 2 × 2 m libres, sin gente cerca del brazo; una silla fuera de la zona para quien se maree.
- **Sonido:** súbelo antes de activar el modo (en feria se mantiene el volumen que tenías).
- **Proyector (PC):** al activar el modo se abre la vista de espectador con lo que pinta el visitante; la
  nota y el mapa de calor salen en grande al terminar. En el APK no existe: ver «Ver en una pantalla lo que
  hace el visitante».

Duraciones, pieza, producto, consejos, umbral de celebración, combinación de salida y los textos y el tiempo
de la pregunta del menú: `data/feria/por_defecto.tres` (todo `PENDIENTE VALIDAR (Fede)`).
