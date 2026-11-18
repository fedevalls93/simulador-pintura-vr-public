// Líquido del vaso de mezcla (tronco de cono), sin sombreado. La malla es un cilindro de radio el del fondo y 1 m de alto (centrado):
// se escala en altura con el nivel y este shader ensancha cada vértice según su altura, para que la superficie toque la pared del
// vaso a cualquier nivel. «ensanche» = radio a la altura del líquido ÷ radio del fondo − 1; se cambia por instancia
// (set_instance_shader_parameter), sin tocar el material ni crear nada en cada fotograma.
shader_type spatial;
render_mode unshaded, cull_disabled;

instance uniform float ensanche = 0.0;
uniform vec4 color : source_color = vec4(0.8, 0.8, 0.3, 1.0);

void vertex() {
	float t = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	VERTEX.xz *= 1.0 + ensanche * t;
}

void fragment() {
	ALBEDO = color.rgb;
}
