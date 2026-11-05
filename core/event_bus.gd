extends Node
## Bus de eventos global (autoload "EventBus").
##
## Es la única vía de comunicación entre módulos: cada módulo emite y escucha
## estas señales y nunca toca los nodos internos de otro módulo.
## Los datos viajan como Resources definidos en res://core/tipos/.
##
## Quién emite cada señal:
##   sesion_iniciada / sesion_terminada  -> core/ (GestorSesion)
##   pieza_seleccionada                   -> ui/
##   gatillo_cambiado                     -> gun/
##   telemetria_pistola_actualizada       -> gun/
##   preparacion_pintura                  -> paint/
##   pintura_aplicada                     -> paint/
##   mapa_espesor_listo                   -> paint/
##   evaluacion_lista                     -> evaluation/
##   boton_pulsado                        -> ui/ (y las pantallas de tutorial/ y replay/,
##                                           que usan los botones de ui/)

## Empieza una práctica. Con estas tres fichas cada módulo se configura solo.
signal sesion_iniciada(id_sesion: String, ficha_pieza: FichaPieza, ficha_producto: FichaProducto, ficha_pistola: FichaPistola)

## Termina la práctica. motivo: &"completada" o &"cancelada".
signal sesion_terminada(id_sesion: String, motivo: StringName)

## El alumno pulsa (pulsado = true) o suelta (false) el gatillo.
## La telemetría del instante permite saber si fue dentro o fuera de la pieza.
signal gatillo_cambiado(pulsado: bool, telemetria: TelemetriaPistola)

## Se ha elegido la pieza que se va a pintar (desde el menú).
signal pieza_seleccionada(ficha_pieza: FichaPieza)

## paint/ está preparando la pieza para pintar (hornea su geometría en otro hilo, en
## cuanto se monta la pieza): preparando = true al empezar y false al acabar. id
## distingue a cada pieza (puede haber dos a la vez: la que se va y la que llega).
## Mientras quede alguna, GestorSesion no empieza a pintar: la cuenta atrás espera en 0.
signal preparacion_pintura(id: int, preparando: bool)

## Muestra de la pistola en cada frame de física (posición, eje, gatillo…).
## paint/ la usa para depositar pintura y evaluation/ para medir la técnica.
signal telemetria_pistola_actualizada(telemetria: TelemetriaPistola)

## paint/ ha depositado pintura en este frame.
## volumen_emitido_ml: lo que salió por la boquilla.
## volumen_depositado_ml: lo que llegó a la pieza (el resto es overspray).
signal pintura_aplicada(telemetria: TelemetriaPistola, volumen_emitido_ml: float, volumen_depositado_ml: float)

## paint/ ha leído el mapa de espesor de la práctica que acaba de completarse
## (no se emite si se cancela). evaluation/ lo usa para calcular la nota.
signal mapa_espesor_listo(id_sesion: String, mapa: MapaEspesor)

## evaluation/ ha terminado de calcular la nota y las métricas.
signal evaluacion_lista(resultado: ResultadoEvaluacion)

## Se ha pulsado un botón de la interfaz (lo emite ComponentesUI de ui/).
## texto: el del botón (para diagnóstico). ventana_profesor: true si el botón está
## en la ventana del profesor (monitor del PC), que el alumno no debe oír.
## audio/ la usa para el clic de los menús.
signal boton_pulsado(texto: String, ventana_profesor: bool)
