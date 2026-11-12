shader_type spatial;
// Difusor de las luminarias de la cabina (booth/cabina_modelada.gd). Sin sombreado: un color
// fijo muy por encima del blanco, como un fluorescente. Así lo captura la sonda de reflejos y el
// barniz de la pieza lo refleja (un barniz refleja ~4 % de lo que tiene delante). Brillo en
// data/cabina/por_defecto.tres (energia_luminarias).
render_mode unshaded, cull_back;

uniform vec3 color : source_color = vec3(1.0, 0.98, 0.96);
uniform float energia = 12.0;

void fragment() {
	ALBEDO = color * energia;
}
