class_name RutinaPrevia
extends RefCounted
## La rutina previa a pintar (apartado 6.2 del resumen del libro, docs/docente/base-libro.md):
## leer la ficha → boquilla → viscosidad → presión → abanico → mano y color. Es lógica pura
## (sin nodos): dice, para cada paso, si lo que hay montado cumple lo que pide la ficha del
## producto (data/productos/), y la pantalla «Antes de pintar» (ui/menu/pantalla_equipo.gd) lo
## enseña. Ningún valor técnico está aquí: todo sale de la ficha.
##
## Estados:
##   INFO   no hay nada que comprobar contra la ficha (leerla, el abanico, la mano y el color).
##   BIEN   cumple la ficha (boquilla de la lista, presión en el rango, viscosidad de la ficha).
##   AVISO  no cumple: se puede pintar igual, pero sale el defecto (descuelgue, piel de naranja…).
##
## Mezcla y viscosidad (fase 3d, docs/propuesta-fase-3d.md): son pasos que se hacen con las manos en la mesa de preparación
## (rutina/). La guía solo marca lo que el simulador VE hecho (GestorSesion.paso_de_rutina_hecho), no si está bien: lo que salga
## mal sale después, en la pintura. Con la pintura «ya preparada» (paso «Preparación» del asistente) y sin la rutina (modo feria,
## tutorial) el producto sale ya mezclado con la viscosidad de su ficha.
##
## «Hecho» (limpiar la pistola, drenar el filtro de aire, trapo antiestático): la lista de abajo de «Antes de pintar». Sin la
## preparación (feria, tutorial) se marcan a mano (GestorSesion.marcar_hecho) y no cuentan para la nota. Con ella, limpiar la
## pistola y el trapo antiestático los VE el simulador (HECHOS_DE_LA_MESA); drenar el filtro llega con la fase 3d-3.

enum Estado { INFO, BIEN, AVISO }

const PASO_FICHA := &"ficha"
const PASO_BOQUILLA := &"boquilla"
const PASO_MEZCLA := &"mezcla"
const PASO_VISCOSIDAD := &"viscosidad"
const PASO_PRESION := &"presion"
const PASO_ABANICO := &"abanico"
const PASO_MANO_COLOR := &"mano_color"
## Los pasos, en el orden de la rutina.
const PASOS: Array[StringName] = [PASO_FICHA, PASO_BOQUILLA, PASO_MEZCLA, PASO_VISCOSIDAD, PASO_PRESION, PASO_ABANICO, PASO_MANO_COLOR]

const HECHO_LIMPIAR_PISTOLA := &"limpiar_pistola"
const HECHO_DRENAR_FILTRO := &"drenar_filtro"
## Pasar el trapo antiestático por la pieza: el último paso antes de pintar.
const HECHO_ANTIESTATICO := &"antiestatico"
## Los pasos de «hecho», en el orden de la rutina. Limpiar la pistola va con cada capa (al cambiar de
## producto); drenar el filtro, con la sesión entera (GestorSesion decide cuándo se vuelven a pedir); el
## trapo antiestático, el último, justo antes de pintar.
const HECHOS: Array[StringName] = [HECHO_LIMPIAR_PISTOLA, HECHO_DRENAR_FILTRO, HECHO_ANTIESTATICO]
## Los que, con la preparación (en la mesa o «ya preparada»), no se marcan a mano: los VE el simulador (la purga y la limpieza de la
## pistola, y el trapo antiestático pasado por la pieza).
const HECHOS_DE_LA_MESA: Array[StringName] = [HECHO_LIMPIAR_PISTOLA, HECHO_ANTIESTATICO]

const AVISO_BOQUILLA := "Boquilla no adecuada"
const AVISO_PRESION := "presión fuera de rango"


## La boquilla montada (mm) frente a las de la ficha. Sin ficha o sin boquilla, INFO.
static func estado_boquilla(producto: FichaProducto, boquilla_mm: float) -> Estado:
	if producto == null or boquilla_mm <= 0.0 or producto.boquillas_adecuadas_mm.is_empty():
		return Estado.INFO
	return Estado.BIEN if producto.boquilla_adecuada(boquilla_mm) else Estado.AVISO


## La presión de entrada (bar) frente al rango de la ficha. Sin rango en la ficha, INFO.
static func estado_presion(producto: FichaProducto, presion_bar: float) -> Estado:
	if producto == null or producto.presion_minima_bar <= 0.0 or producto.presion_maxima_bar <= 0.0:
		return Estado.INFO
	return Estado.BIEN if producto.presion_en_rango(presion_bar) else Estado.AVISO


## La viscosidad con la que se pinta: la de la ficha (el producto sale mezclado). Sin dato, INFO.
static func estado_viscosidad(producto: FichaProducto) -> Estado:
	if producto == null or producto.viscosidad_ford4_s <= 0.0:
		return Estado.INFO
	return Estado.BIEN


## El estado de un paso con el equipo montado.
static func estado(paso: StringName, producto: FichaProducto, boquilla_mm: float, presion_bar: float) -> Estado:
	match paso:
		PASO_BOQUILLA:
			return estado_boquilla(producto, boquilla_mm)
		PASO_VISCOSIDAD:
			return estado_viscosidad(producto)
		PASO_PRESION:
			return estado_presion(producto, presion_bar)
	return Estado.INFO


## Lo que no cumple la ficha, en pocas palabras («Boquilla no adecuada», «presión fuera de rango»).
static func avisos(producto: FichaProducto, boquilla_mm: float, presion_bar: float) -> PackedStringArray:
	var lista := PackedStringArray()
	if estado_boquilla(producto, boquilla_mm) == Estado.AVISO:
		lista.append(AVISO_BOQUILLA)
	if estado_presion(producto, presion_bar) == Estado.AVISO:
		lista.append(AVISO_PRESION)
	return lista
