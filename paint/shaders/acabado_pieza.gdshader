// Material de acabado de la pieza: todo sale del mapa de espesor.
//
// Entradas (ver MotorPintura.textura_acabado y textura_aplicacion):
//   textura_acabado:    R = espesor húmedo visual (µm, con descuelgues), G = humedad (0–1),
//                       B, A = gradiente del espesor (µm por texel en U y en V).
//   textura_aplicacion: R = fracción de la película que llegó en seco (pulverizado seco).
// Los parámetros los pone SuperficiePintable a partir de las fichas y de
// data/ajustes_pintura/por_defecto.tres; los valores de aquí son solo de reserva.
//
//   - Poder cubriente: el color del producto se mezcla con el del fondo (el sustrato o la
//     capa anterior del sistema) según el espesor SECO, con la curva del producto
//     (FichaProducto.opacidad): una capa fina deja ver el fondo y donde no hay pintura se
//     ve el fondo tal cual. Solo mezcla de color: no hay transparencia real (nada extra en Pico).
//   - Húmedo a seco: el relieve de la película es el húmedo recién aplicado y baja al seco
//     (húmedo × sólidos) a medida que orea; el color y la opacidad dependen del seco.
//   - Brillo según espesor: poco = mate y poroso; correcto = brillo pleno.
//   - Piel de naranja: relieve fino que crece con el gradiente de espesor.
//   - Relieve del propio espesor (pasadas, descuelgues) perturbando la normal.
//   - Húmedo frente a seco: la pintura húmeda brilla más y es algo más oscura.
//   - Pulverizado seco: arenoso, sin brillo y algo más claro (aspecto harinoso).
//   - Presión de aire: con poco aire la atomización es mala y hay más piel de naranja.
//   - Clearcoat solo en PC (Forward+); en las Pico (Mobile), más reflejo especular en su lugar.
//
// El relieve usa el "gradiente de superficie" (Mikkelsen 2010) con derivadas de
// pantalla: no necesita tangentes en la malla.

shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D textura_acabado : filter_linear, repeat_disable;
uniform sampler2D textura_aplicacion : filter_linear, repeat_disable;
uniform bool usar_uv2 = false;

uniform vec3 color_pintura : source_color = vec3(0.8);
// Fondo: lo que se ve donde la película no tapa (aluminio o la capa anterior).
uniform vec3 color_fondo : source_color = vec3(0.91, 0.92, 0.92);
uniform float rugosidad_fondo = 0.35;
uniform float metalico_fondo = 1.0;
// Sólidos en volumen / 100: espesor seco = húmedo × fraccion_solidos.
uniform float fraccion_solidos = 0.35;
uniform float espesor_seco_objetivo_um = 20.0;
// Curva de opacidad del producto: opacidad_maxima × (1 − (1 − seco / total)^forma).
uniform float espesor_cubricion_total_um = 20.0;
uniform float opacidad_maxima = 1.0;
uniform float forma_curva_cubricion = 2.0;
uniform float rugosidad_seca = 0.5;
uniform float rugosidad_humeda = 0.04;
uniform float rugosidad_poco_espesor = 0.9;
uniform float ratio_mate = 0.3;
uniform float ratio_brillo = 0.85;
uniform float porosidad_maxima = 0.7;
uniform float oscurecimiento_humedo = 0.12;
uniform float exageracion_relieve = 30.0;
uniform float piel_naranja_amplitud_um = 1.0;
uniform float piel_naranja_longitud_onda_m = 0.003;
uniform float piel_naranja_ganancia_gradiente = 0.5;
uniform float piel_naranja_factor_humedo = 0.3;
uniform float clearcoat_seco = 0.0;
uniform float clearcoat_rugosidad = 0.03;
// Piel de naranja × este factor (CondicionesPulverizacion.factor_piel_naranja).
uniform float factor_piel_naranja_presion = 1.0;
uniform float rugosidad_pulverizado_seco = 0.95;
uniform float aclarado_pulverizado_seco = 0.15;
uniform float arena_amplitud_um = 4.0;
uniform float arena_longitud_onda_m = 0.0008;

varying vec2 uv_pintura;
varying vec3 posicion_local;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

// Ruido de valor 3D suave (0–1).
float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), u.x),
			mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), u.x),
			mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), u.x), u.y),
		u.z);
}

// Gradiente en el espacio de vista de un campo de alturas sobre la superficie,
// a partir de sus derivadas de pantalla (Mikkelsen 2010).
vec3 gradiente_superficie(vec3 n, vec3 dp1, vec3 dp2, float dh1, float dh2) {
	vec3 r1 = cross(dp2, n);
	vec3 r2 = cross(n, dp1);
	float det = dot(dp1, r1);
	if (abs(det) < 1e-20) {
		return vec3(0.0);
	}
	return (dh1 * r1 + dh2 * r2) / det;
}

void vertex() {
	uv_pintura = usar_uv2 ? UV2 : UV;
	posicion_local = VERTEX;
}

void fragment() {
	vec4 acabado = texture(textura_acabado, uv_pintura);
	float h_humedo = max(acabado.r, 0.0);
	float humedad = clamp(acabado.g, 0.0, 1.0);
	vec2 gradiente_uv = acabado.ba * vec2(textureSize(textura_acabado, 0)); // µm por unidad de UV
	float seca = clamp(texture(textura_aplicacion, uv_pintura).r, 0.0, 1.0);

	float h_seco = h_humedo * fraccion_solidos;
	// Película continua (0–1) según el espesor seco: decide el brillo y el relieve. El color
	// tapa el fondo con esto por la opacidad máxima (un barniz es continuo pero transparente).
	float cobertura = 1.0 - pow(1.0 - clamp(h_seco / max(espesor_cubricion_total_um, 1e-3), 0.0, 1.0),
			max(forma_curva_cubricion, 0.01));
	float ratio = h_seco / max(espesor_seco_objetivo_um, 1e-3);
	float brillo = smoothstep(ratio_mate, ratio_brillo, ratio);

	vec3 n = normalize(NORMAL);
	vec3 dp1 = dFdx(VERTEX);
	vec3 dp2 = dFdy(VERTEX);
	vec2 duv1 = dFdx(uv_pintura);
	vec2 duv2 = dFdy(uv_pintura);

	// Relieve del espesor (m, exagerado): pasadas, solapes, descuelgues. La película mide lo
	// húmedo recién aplicada y lo seco cuando ha oreado (la humedad baja con el oreo).
	float escala_m = 1e-6 * exageracion_relieve * mix(fraccion_solidos, 1.0, humedad);
	vec3 grad_espesor = gradiente_superficie(n, dp1, dp2,
			dot(gradiente_uv, duv1), dot(gradiente_uv, duv2)); // µm por m
	// µm/mm = (µm/m) / 1000
	float pendiente_um_mm = length(grad_espesor) * 1e-3;

	// Piel de naranja: crece con el gradiente de espesor; la pintura húmeda nivela.
	float amplitud_um = piel_naranja_amplitud_um * cobertura * factor_piel_naranja_presion
			* (1.0 + piel_naranja_ganancia_gradiente * pendiente_um_mm)
			* mix(1.0, piel_naranja_factor_humedo, humedad);
	vec3 p_ruido = posicion_local / max(piel_naranja_longitud_onda_m, 1e-5);
	float piel = (ruido3(p_ruido) * 0.65 + ruido3(p_ruido * 2.17 + 13.1) * 0.35 - 0.5) * amplitud_um;
	vec3 grad_piel = gradiente_superficie(n, dp1, dp2, dFdx(piel), dFdy(piel));

	// Pulverizado seco: grano arenoso fino (no nivela). Se apaga cuando el grano es
	// más pequeño que un píxel, para que no parpadee.
	vec3 p_arena = posicion_local / max(arena_longitud_onda_m, 1e-5);
	float detalle_arena = 1.0 - smoothstep(0.25, 0.75, length(fwidth(p_arena)));
	float arena = (ruido3(p_arena) - 0.5) * arena_amplitud_um * seca * cobertura * detalle_arena;
	vec3 grad_arena = gradiente_superficie(n, dp1, dp2, dFdx(arena), dFdy(arena));

	NORMAL = normalize(n - escala_m * (grad_espesor + grad_piel + grad_arena));

	// Película fina: porosa, deja ver el fondo en puntos.
	float porosidad = porosidad_maxima * (1.0 - brillo) * (1.0 - humedad);
	float poro = smoothstep(0.45, 0.65, ruido3(p_ruido * 3.7 + 71.0));
	float opacidad = cobertura * (1.0 - porosidad * poro);

	vec3 color = color_pintura * (1.0 - oscurecimiento_humedo * humedad);
	color = mix(color, mix(color, vec3(1.0), aclarado_pulverizado_seco), seca);
	ALBEDO = mix(color_fondo, color, opacidad * opacidad_maxima);
	METALLIC = metalico_fondo * (1.0 - opacidad);
	float rugosidad_pintura = mix(rugosidad_poco_espesor, rugosidad_seca, brillo);
	rugosidad_pintura = mix(rugosidad_pintura, rugosidad_humeda, humedad);
	// La pintura que llegó seca no brilla ni recién aplicada.
	rugosidad_pintura = mix(rugosidad_pintura, rugosidad_pulverizado_seco, seca);
	ROUGHNESS = mix(rugosidad_fondo, rugosidad_pintura, opacidad);
	// Capa transparente brillante (barniz o película húmeda): 0 = sin ella.
	float capa_brillante = opacidad * max(clearcoat_seco * brillo, humedad) * (1.0 - seca);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	CLEARCOAT = capa_brillante;
	CLEARCOAT_ROUGHNESS = clearcoat_rugosidad;
#else
	// Mobile (Pico) no tiene clearcoat: la película refleja lo que reflejarían las dos
	// capas juntas (SPECULAR 0,5 = 4 % de reflejo de frente; 1,0 = 8 %). No cuesta nada
	// y deja ver los paneles de luz de la cabina en el barniz.
	SPECULAR = mix(0.5, 1.0, capa_brillante);
#endif
}
