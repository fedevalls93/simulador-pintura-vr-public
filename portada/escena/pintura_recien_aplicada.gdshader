shader_type spatial;
// Acabado de poliuretano recién aplicado sobre la pieza de la portada.
//
// Solo es decorado (la pintura de las prácticas la calcula paint/ con el mapa de
// espesor). Capa de barniz muy brillante (clearcoat) sobre el color, con:
//   - piel de naranja muy suave: ondula los reflejos de los paneles de luz, como en
//     una pintura real;
//   - remaches bajo la pintura en las líneas de los largueros y juntas de panel;
//   - franja de la punta en amarillo de seguridad con un filete oscuro.
// Los detalles más pequeños que un píxel se desvanecen (y la rugosidad sube un poco
// para compensar): así no "chisporrotean" en las gafas.
//
// Coordenadas que da la malla (PiezaHeroe):
//   UV.x  = metros a lo largo de la envergadura, desde la raíz.
//   UV.y  = fracción de cuerda con signo: −1 borde de salida (extradós) … 0 borde de
//           ataque … +1 borde de salida (intradós).
//   UV2.x = cuerda en ese punto (m).
//   COLOR.a = 1 en el revestimiento, 0 en las costillas de los extremos.

render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 color_pintura : source_color = vec4(0.09, 0.2, 0.36, 1.0);
uniform vec4 color_franja : source_color = vec4(0.949, 0.718, 0.02, 1.0);
uniform float envergadura_m = 1.3;
// Fracción de la envergadura donde empieza la franja de la punta.
uniform float inicio_franja = 0.84;
uniform float rugosidad_base : hint_range(0.0, 1.0) = 0.22;
uniform float rugosidad_barniz : hint_range(0.0, 1.0) = 0.035;
uniform float piel_naranja : hint_range(0.0, 2.0) = 0.5;
uniform float escala_piel_naranja_m = 0.0045;
uniform float separacion_remaches_m = 0.026;
uniform float radio_remache_m = 0.0024;
// Fracciones de cuerda de las hileras de remaches (largueros y bisagra del alerón).
uniform vec4 hileras_remaches = vec4(0.12, 0.30, 0.62, 0.80);
// Juntas de panel a lo largo de la envergadura (fracción) y la de la bisagra (cuerda).
uniform vec2 juntas_envergadura = vec2(0.36, 0.68);
uniform float junta_cuerda = 0.76;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float relieve_piel(vec2 p) {
	return ruido(p) * 0.6 + ruido(p * 2.07 + 13.1) * 0.3 + ruido(p * 4.13 + 7.7) * 0.1;
}

void fragment() {
	float cuerda = max(UV2.x, 0.01);
	// Posición en metros sobre la superficie (aprox. desarrollada).
	vec2 pos_m = vec2(UV.x, UV.y * cuerda);
	float piel = COLOR.a;
	// Metros por píxel: para desvanecer lo que no se puede ver.
	float metros_pixel = max(length(fwidth(pos_m)), 1e-6);

	vec3 albedo = color_pintura.rgb;
	float u = UV.x / envergadura_m;
	float franja = smoothstep(inicio_franja - 0.0015, inicio_franja + 0.0015, u);
	albedo = mix(albedo, color_franja.rgb, franja);
	float filete = 1.0 - smoothstep(0.0012, 0.0012 + metros_pixel, abs(u - inicio_franja + 0.01) * envergadura_m);
	albedo = mix(albedo, vec3(0.015), filete * 0.92);

	// Piel de naranja (relieve muy suave del barniz).
	vec2 p = pos_m / escala_piel_naranja_m;
	float e = 0.35;
	float h0 = relieve_piel(p);
	vec2 gradiente = vec2(relieve_piel(p + vec2(e, 0.0)) - h0, relieve_piel(p + vec2(0.0, e)) - h0) / e;
	float visible_piel = smoothstep(4.0, 1.0, metros_pixel / escala_piel_naranja_m);
	vec2 inclinacion = gradiente * piel_naranja * 0.18 * visible_piel;

	// Remaches: cúpulas pequeñas bajo la pintura.
	float visible_remache = smoothstep(0.6, 2.0, radio_remache_m / metros_pixel) * piel;
	float sombra = 1.0;
	float s_abs = abs(UV.y);
	float hileras[4] = float[4](hileras_remaches.x, hileras_remaches.y, hileras_remaches.z, hileras_remaches.w);
	for (int k = 0; k < 4; k++) {
		vec2 d = vec2(mod(UV.x + float(k) * 0.007, separacion_remaches_m) - 0.5 * separacion_remaches_m,
			(s_abs - hileras[k]) * cuerda);
		float r = length(d) / radio_remache_m;
		if (r < 1.0) {
			// Cúpula: la normal se abre hacia fuera del centro del remache.
			vec2 n = d / radio_remache_m;
			inclinacion -= vec2(1.0, sign(UV.y)) * n * 0.9 * visible_remache;
			sombra = min(sombra, mix(1.0, 0.82, smoothstep(0.75, 1.0, r) * visible_remache));
		}
	}

	// Juntas de panel: ranuras finas.
	float dist_juntas = min(abs(u - juntas_envergadura.x), abs(u - juntas_envergadura.y)) * envergadura_m;
	float junta = 1.0 - smoothstep(0.0006, 0.0006 + metros_pixel, dist_juntas);
	float dist_bisagra = abs(s_abs - junta_cuerda) * cuerda;
	junta = max(junta, 1.0 - smoothstep(0.0008, 0.0008 + metros_pixel, dist_bisagra));
	junta *= piel;
	albedo *= mix(1.0, 0.35, junta);

	ALBEDO = albedo * sombra;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	ROUGHNESS = rugosidad_base + (1.0 - visible_piel) * 0.04 + junta * 0.4;
	CLEARCOAT = 1.0 - junta;
	CLEARCOAT_ROUGHNESS = rugosidad_barniz + (1.0 - visible_piel) * 0.025;
	NORMAL_MAP = normalize(vec3(-inclinacion, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
