# audio/ — sonido del simulador

**Responsabilidad:** todo lo que se oye:

- **Pistola**, en 3D en la boquilla: siseo del **aire** y pulverización de la **pintura**.
  El primer tramo del gatillo es **solo aire**; al seguir apretando sale pintura y el sonido
  cambia (más lleno y algo más grave). Con más caudal, la pintura suena más fuerte y más
  grave. Al abrirse la aguja, un pequeño golpe ("escupe" la pintura de la punta).
- **Ambiente**, de fondo: **compresor** de calderín (arranca y para según el aire que se gasta)
  y **extracción** de la cabina (arranca al abrir el simulador).
- **Menús**: clic al pulsar cualquier botón.

Todos los sonidos se **generan por código** (no hay ficheros de audio ni licencias de
terceros). Los volúmenes y el comportamiento están en `data/audio/por_defecto.tres`.

## Cómo se conecta

Solo por `EventBus` (no toca nodos de otros módulos):

| Señal | Para qué |
|---|---|
| `telemetria_pistola_actualizada` | Posición de la boquilla (el sonido sale de ahí), recorrido del gatillo y caudal. |
| `gatillo_cambiado` | Golpe de la aguja cuando empieza a salir pintura. |
| `sesion_iniciada` | Caudal máximo de la pistola de la práctica (con él, la pintura "a tope" suena a su volumen normal). |

| `boton_pulsado` | Clic de los menús. La emite ui/ (`ComponentesUI`) en cada botón pulsado, también en los de tutorial/ y replay/. |

Los botones de la **ventana del profesor** (monitor del PC) llegan con `ventana_profesor = true`
y **no suenan**: el alumno, con las gafas, no tiene por qué oírlos. Para silenciar un botón
concreto, ui/ le pone el metadato `ComponentesUI.META_SIN_CLIC` y ese botón no avisa.

En la escena principal (`core/principal.tscn`) hay un nodo `Audio` con el script
`audio_cabina.gd`. No hay que hacer nada más.

## Ficheros

| Fichero | Qué es |
|---|---|
| `audio_cabina.gd` | `AudioCabina`: el nodo. Crea los buses y los reproductores, escucha el EventBus y aplica el modelo. |
| `ajustes_audio.gd` | `AjustesAudio`: volúmenes y comportamiento. Valores en `data/audio/por_defecto.tres`. |
| `modelo_sonido_pistola.gd` | `ModeloSonidoPistola`: cálculo puro del volumen y el tono del aire y de la pintura según gatillo y caudal. |
| `ciclo_compresor.gd` | `CicloCompresor`: cálculo puro del calderín y del motor del compresor. |
| `generador_sonidos.gd` | `GeneradorSonidos`: síntesis de los cinco sonidos (aire, pintura, compresor, extracción, clic). |
| `demo/demo_audio.tscn` | Demostración para escuchar los sonidos en el Mac (ver abajo). No forma parte del simulador. |

## Interfaz pública (`AudioCabina`)

- `aplicar_ajustes(nuevos: AjustesAudio = null)` — vuelve a aplicar los ajustes (o unos nuevos).
- `reproducir_clic()` — el clic de los menús, a mano.
- `sonidos_listos() -> bool` y señal `sonidos_preparados` — los sonidos se generan en otro hilo
  al arrancar (unas décimas de segundo; en las gafas, hasta un segundo); hasta entonces no
  suena nada.
- `sonando(nombre) -> bool` — `GeneradorSonidos.AIRE`, `PINTURA`, `COMPRESOR` o `EXTRACCION`.
- `obtener_reproductor(nombre)`, `obtener_modelo_pistola()`, `obtener_compresor()` — para
  tests y la demo.
- Señal `clic_reproducido`.
- `avanzar(delta)` — lo que se hace en cada frame (público para los tests).

Buses de audio que crea (todos van a `Master`): `Pistola` (con un poco de eco de cabina),
`Ambiente` y `Menus`. El volumen general se aplica al bus `Master`.

## Sonido 3D

El aire y la pintura son `AudioStreamPlayer3D` que se mueven a la posición de la boquilla que
llega en la telemetría. El oído es la cámara activa: con gafas, la cabeza del alumno; sin
gafas, la cámara del modo escritorio. A `distancia_referencia_m` (50 cm) suenan a su volumen;
más cerca, más fuerte (hasta `refuerzo_maximo_cerca_db`); más lejos, más flojo. No se apagan
los agudos con la distancia (a un brazo de distancia no se nota) ni hay efecto Doppler.

El compresor y la extracción no son 3D: en una cabina cerrada el ruido de fondo llega de
todas partes.

## Cómo son los sonidos (`generador_sonidos.gd`)

Bucles mono de 16 bits, sin costura, todos igualados al mismo nivel (el volumen relativo se
decide solo en `data/`):

| Sonido | Receta |
|---|---|
| aire | Ruido de banda ancha centrado en 4,5 kHz (siseo del chorro) + soplido medio-grave, con la "respiración" lenta de la turbulencia. 2 s a 44,1 kHz. |
| pintura | Siseo más grave y estrecho (2 kHz) + crepitar de gotas (≈ 900 "tics" por segundo). 2 s a 44,1 kHz. |
| compresor | Compresor de pistón de dos cilindros a 1500 rpm en otra sala: golpes a 25 Hz, zumbido eléctrico de 100 Hz, traqueteo de válvulas, sin agudos (a través de la pared). 2 s a 22 kHz. |
| extracción | Retumbo grave del ventilador, soplido por los filtros y tono de paso de las palas (145 Hz). 4 s a 22 kHz. |
| clic | Chasquido de < 1 ms y dos resonancias que se apagan en milisegundos. 50 ms. |

Los tests (`tests/audio/test_generador_sonidos.gd`) comprueban con números que el carácter se
mantiene (el aire es más agudo que la pintura, el compresor golpea a 25 Hz, etc.).

**Usar grabaciones en lugar de los sonidos generados:** en `data/audio/por_defecto.tres` hay
campos `sonido_aire`, `sonido_pintura`, `sonido_compresor`, `sonido_extraccion` y
`sonido_clic`. Si se rellena uno con un `.ogg` o `.wav` (CC0, guardado en `assets/` y anotado
en `docs/dependencias.md` con su origen y licencia), se usa ese. Los de pistola y ambiente
deben ser bucles; los de la pistola, mono.

## Probarlo sin gafas

- **Demo de audio** (`audio/demo/demo_audio.tscn`, abrirla y pulsar F6 en el editor): deslizadores
  para el gatillo (para oír bien el tramo de solo aire), el caudal, la distancia y el lado de la
  boquilla; botón para hacer arrancar el compresor. Muestra en pantalla el volumen y el tono de
  cada capa. Es la forma cómoda de ajustar `data/audio/por_defecto.tres` en el Mac.
- **Simulador en modo escritorio**: el clic izquierdo aprieta el gatillo con rampa (0,25 s), así
  que el tramo de solo aire dura unos 25 ms; Mayús + clic deja el gatillo a medias (sale
  pintura con medio caudal). La rueda acerca y aleja la pistola: el siseo cambia de volumen.
