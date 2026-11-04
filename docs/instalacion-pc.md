# Instalación en el PC del centro (Windows + Pico por cable)

Cómo llevar el simulador al PC con la RTX 5070 y usarlo con una Pico 4 Enterprise
conectada por cable USB. Es la plataforma principal: calidad alta.

El `.exe` se genera en el Mac y se lleva al PC con un pendrive. En el PC no hay que
instalar Godot.

---

## 1. Generar la versión Windows (en el Mac)

Requisito: tener hechos los pasos 2 y 3 de `docs/instalacion-mac.md` (Godot y plantillas
de exportación). En el Terminal, dentro de la carpeta del proyecto:

```bash
export/exportar_windows.sh
```

Al final dice **Versión Windows lista** y deja el fichero
`export/build/SimuladorPinturaVR-windows.zip`. Cópialo a un pendrive.

## 2. Preparar el PC (solo la primera vez)

1. **Controlador de la tarjeta gráfica:** instala la última versión con la aplicación
   *NVIDIA App* (o desde nvidia.com → Controladores). Reinicia.
2. **Programa de streaming de las gafas.** Las Pico no se conectan "solas" al PC: hace
   falta un programa que pase la imagen por el cable. Para las Pico 4 **Enterprise**:
   - En el PC, descarga e instala **PICO Business Streaming** desde la web de Pico
     Business (business.picoxr.com → *Downloads*).
   - En las gafas, abre la aplicación **Business Streaming** (viene instalada; si no,
     el responsable de las gafas la añade desde Pico Business Suite).
   - Instala también **Steam** (store.steampowered.com) y, dentro de Steam, **SteamVR**.
3. **Elegir quién atiende a las aplicaciones de RV (runtime OpenXR).** El simulador
   habla con las gafas mediante *OpenXR*, y Windows solo puede tener un programa
   "activo" para eso:
   - Abre **SteamVR** → menú (☰) → **Ajustes** → **OpenXR** → pulsa **Establecer
     SteamVR como runtime OpenXR** (si ya lo es, pone "SteamVR es el runtime OpenXR
     actual").
   - Si la versión de Business Streaming instalada ofrece su propio runtime OpenXR,
     también vale: lo importante es que haya uno activo. Si hay dudas, deja SteamVR.

## 3. Copiar el simulador al PC

1. Copia `SimuladorPinturaVR-windows.zip` del pendrive al PC (por ejemplo, al Escritorio).
2. Clic derecho → **Extraer todo…** → elige `C:\SimuladorPinturaVR` → **Extraer**.
3. Dentro debe haber, juntos: `SimuladorPinturaVR.exe`, `SimuladorPinturaVR.console.exe`,
   `SimuladorPinturaVR.pck` y `libgodotopenxrvendors.dll`. **No los separes**: el `.exe`
   necesita el `.pck` a su lado.
4. Crea un acceso directo en el Escritorio: clic derecho sobre `SimuladorPinturaVR.exe`
   → **Mostrar más opciones → Enviar a → Escritorio (crear acceso directo)**.

Para actualizar a una versión nueva: borra la carpeta `C:\SimuladorPinturaVR` y repite
este apartado con el zip nuevo.

## 4. Usarlo (cada sesión)

Siempre en este orden:

1. Conecta las gafas al PC con el **cable USB-C de datos** (a un puerto USB 3 del PC,
   el azul o marcado "SS"; mejor los de la parte de atrás).
2. En el PC abre **PICO Business Streaming**; en las gafas abre **Business Streaming**,
   elige la conexión **USB** y conecta. Debe abrirse SteamVR y verse el entorno de
   SteamVR dentro de las gafas.
3. En el PC, abre **SimuladorPinturaVR.exe**.
   - La primera vez Windows puede avisar: *"Windows protegió su PC"*. Pulsa **Más
     información → Ejecutar de todas formas** (sale porque el programa no está firmado
     por una empresa; es normal en un programa propio).
4. Para cerrar: cierra la ventana del simulador en el PC (o **Alt + F4** con la
   ventana seleccionada).

**Monitor de rendimiento:** en la ventana del PC sale arriba a la izquierda (FPS y
tiempo de frame). En verde, va bien; en rojo, el PC no llega a la frecuencia de las
gafas. La tecla **F3** lo oculta o lo muestra.

## 5. Ver los mensajes (para comprobar que va bien o para pasar errores)

Abre **SimuladorPinturaVR.console.exe** en lugar del `.exe` normal: es el mismo
simulador, con una ventana negra de mensajes al lado. Al arrancar debe poner:

- `[calidad] Preset 'PC alta' aplicado.`
- `[principal] Gafas detectadas (OpenXR): modo VR.` → las gafas funcionan.
- Si pone `[principal] Sin gafas: modo escritorio.` → el simulador no ha encontrado las
  gafas: mira el apartado siguiente.

Si algo falla, haz una foto o copia el texto de esa ventana negra y pásaselo a Claude.

## Si el simulador arranca en "modo escritorio" con las gafas conectadas

1. ¿Se ve SteamVR dentro de las gafas? Si no, el problema es la conexión (punto 2 del
   apartado 4): revisa el cable, el puerto USB 3 y que Business Streaming esté conectado
   por USB.
2. ¿Está SteamVR (o Business Streaming) como **runtime OpenXR activo**? (apartado 2,
   punto 3).
3. Cierra el simulador, espera a que SteamVR esté en verde y vuelve a abrirlo.
4. Reinicia el PC y las gafas y repite el apartado 4 en orden.

## Estado actual

Esta versión ya lleva la **cabina** y los **ajustes de calidad**, pero la escena
principal todavía no monta cabina, rig de RV, pieza ni pistola (son tareas siguientes):
de momento, dentro de las gafas no se ve el simulador. Lo que sí se puede comprobar ya
está en `docs/pruebas-pendientes-gafas.md`.
