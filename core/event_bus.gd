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
##   presion_aire_cambiada                -> gun/
##   boquilla_cambiada                    -> gun/
##   reguladores_cambiados                -> gun/
##   lectura_mapa_pedida                  -> ui/ (menú de mano: lectura en vivo)
##   lectura_mapa_lista                   -> paint/
##   pintura_aplicada                     -> paint/
##   mapa_espesor_listo                   -> paint/
##   evaluacion_lista                     -> evaluation/
##   secado_adelantado / sistema_terminado -> core/ (GestorSesion, sistemas de pintado)
##   evaluacion_sistema_lista             -> evaluation/
##   mapa_calor_elegido                   -> core/ (GestorSesion: qué mapa de calor se ve en la pieza)
##   rutina_aplicada / deposito_rellenado -> core/ (GestorSesion; rutina de preparación, fase 3d)
##   boton_pulsado                        -> ui/ (y las pantallas de tutorial/ y replay/,
##                                           que usan los botones de ui/)
##   portada_* / menu_* / ajustes_jugador_cambiados -> portada/ (portada y menú principal)
##   menu_principal_pedido                -> ui/ (o cualquier pantalla que quiera volver a la portada)
##   feria_pedida                         -> ui/ (panel del profesor) y feria/ (activar o salir del modo feria)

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

## La presión de aire de la pistola cambia (bar): pomo del menú de mano o teclas.
## paint/ la aplica (eficiencia, abanico, pulverizado seco, humedad, piel de naranja).
signal presion_aire_cambiada(presion_bar: float)

## Cambian los pomos de caudal y de abanico de la pistola (fracción 0–1 de lo que da la
## ficha). Con la boquilla y la presión, decide la velocidad de pasada correcta
## (core/ la recalcula: GestorSesion.velocidad_correcta_m_s).
signal reguladores_cambiados(regulacion_caudal: float, regulacion_abanico: float)

## paint/ ha depositado pintura en este frame.
## volumen_emitido_ml: lo que salió por la boquilla.
## volumen_depositado_ml: lo que llegó a la pieza (el resto es overspray).
signal pintura_aplicada(telemetria: TelemetriaPistola, volumen_emitido_ml: float, volumen_depositado_ml: float)

## Se ha montado otra boquilla en la pistola (diámetro en mm): preparación del equipo
## o menú de mano. paint/ la aplica (una boquilla que no es la del producto descuelga
## antes) y evaluation/ la apunta en el informe. El caudal ya viene en la telemetría.
signal boquilla_cambiada(diametro_mm: float)

## ui/ pide una lectura en vivo del mapa de espesor (menú de mano: espesor medio y
## cobertura). paint/ contesta unos frames después con lectura_mapa_lista, con un mapa
## pequeño (lado_maximo texels) leído de la tarjeta sin parar la imagen.
signal lectura_mapa_pedida(lado_maximo: int)

## Respuesta a lectura_mapa_pedida (mapa null si no hay práctica en marcha).
signal lectura_mapa_lista(mapa: MapaEspesor)

## paint/ ha leído el mapa de espesor de la práctica que acaba de completarse
## (no se emite si se cancela). evaluation/ lo usa para calcular la nota.
signal mapa_espesor_listo(id_sesion: String, mapa: MapaEspesor)

## evaluation/ ha terminado de calcular la nota y las métricas.
signal evaluacion_lista(resultado: ResultadoEvaluacion)

# --- Sistemas de pintado (varias capas) ------------------------------------------------

## El reloj de secado se ha acelerado (modo aprendizaje): la pintura de la pieza ha secado
## "segundos" de más. paint/ adelanta su reloj para que la película oree igual de rápido.
signal secado_adelantado(segundos: float)

## Se ha terminado un sistema de pintado (todas las capas o las que el alumno quiso).
## practica: PracticaSistema (capas, orden, tiempos, errores y el resultado de cada capa).
## contexto: alumno, modo, pieza, criterios… (ver GestorSesion._contexto_sistema()).
## evaluation/ lo evalúa y contesta con evaluacion_sistema_lista.
signal sistema_terminado(id_sistema: String, practica: PracticaSistema, contexto: Dictionary)

## evaluation/ ha evaluado el sistema completo (null si no se pudo).
signal evaluacion_sistema_lista(resultado: ResultadoSistema)

## Qué mapa de calor se ve sobre la pieza en resultados (el de una capa o el del conjunto).
## pieces/ lo pinta en la vista «espesor». null = ninguno.
signal mapa_calor_elegido(imagen: Image)

# --- Rutina de preparación (fase 3d) --------------------------------------------------------

## La rutina de este intento, justo antes de empezar a pintar (antes de sesion_iniciada): la mezcla del alumno, la
## viscosidad que sale de ella y los ml que pasan al depósito de la pistola. gun/ pone el depósito (estado.pedida = false:
## sin límite), RegistroSesion la lleva al informe. La pintura recibe la viscosidad en el producto de sesion_iniciada.
signal rutina_aplicada(estado: EstadoRutina)

## Se ha rellenado el depósito de la pistola con la mesa abierta y el reloj en marcha: ml de la mezcla nueva y su viscosidad (s).
signal deposito_rellenado(volumen_ml: float, viscosidad_s: float)

## Se ha pulsado un botón de la interfaz (lo emite ComponentesUI de ui/).
## texto: el del botón (para diagnóstico). ventana_profesor: true si el botón está
## en la ventana del profesor (monitor del PC), que el alumno no debe oír.
## audio/ la usa para el clic de los menús.
signal boton_pulsado(texto: String, ventana_profesor: bool)

# --- Portada y menú principal (portada/) -----------------------------------------
# Las emite la portada para que el módulo de audio (u otros) se enganchen sin tocar
# sus nodos. La portada trae su propio sonido; ver portada/README.md.

## La portada cambia de fase: &"intro" (la cabina y la pieza, aún sin título),
## &"titulo" (empieza a aparecer el título), &"menu" (menú principal a la vista) o
## &"saliendo" (se ha elegido un destino y se funde a negro).
signal portada_fase_cambiada(fase: StringName)

## El título de la portada ha terminado de aparecer.
signal portada_titulo_mostrado

## El rayo del mando o el ratón pasa por encima de un elemento del menú principal.
## id: nombre del elemento (&"practica", &"ajustes", &"volumen_mas"…).
signal menu_elemento_resaltado(id: StringName)

## Se pulsa un elemento del menú principal. disponible = false si está deshabilitado
## (opciones "Próximamente"): no hace nada, pero se puede avisar con un sonido.
signal menu_elemento_pulsado(id: StringName, disponible: bool)

## Cambia la pantalla dentro del menú principal (&"inicio", &"ajustes", &"salir").
signal menu_pantalla_cambiada(pantalla: StringName)

## Algo pide volver a la portada (p. ej. el botón "Menú principal" del menú de la
## práctica). Lo atiende la escena de arranque (portada/arranque.tscn).
signal menu_principal_pedido

## Se pide activar (true) o desactivar (false) el modo feria (feria/): el botón del panel del
## profesor o la combinación de botones mantenida. Lo atiende la escena de arranque, que guarda
## el modo (EstadoFeria) y cambia de escena: la práctica en modo feria o la portada.
signal feria_pedida(activar: bool)

## Han cambiado los ajustes del jugador: volumen general (0–1), mano dominante
## (&"derecha" o &"izquierda": la que lleva la pistola) y estatura del alumno (m).
signal ajustes_jugador_cambiados(volumen: float, mano_dominante: StringName, estatura_m: float)
