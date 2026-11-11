#[compute]
#version 450

// Texturas que lee el material de la pieza (RGBA16F, filtrables):
//   acabado:     R = espesor húmedo visual (µm), G = humedad (0–1),
//                B, A = gradiente del espesor visual (µm por texel en U y en V).
//   aplicacion:  R = fracción de la película que llegó en seco (pulverizado seco).
// Misma lógica que MotorPinturaCPU._calcular_acabado().

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(rgba32f, set = 0, binding = 0) uniform restrict readonly image2D geo_normal;
layout(r32f, set = 0, binding = 1) uniform restrict readonly image2D espesor_visual;
layout(r32f, set = 0, binding = 2) uniform restrict readonly image2D ultimo_deposito;
layout(r32f, set = 0, binding = 3) uniform restrict readonly image2D espesor;
// (pulverizado seco µm, película fluida previa µm, manos, —)
layout(rgba32f, set = 0, binding = 4) uniform restrict readonly image2D aplicacion;
layout(rgba16f, set = 0, binding = 5) uniform restrict writeonly image2D acabado;
layout(rgba16f, set = 0, binding = 6) uniform restrict writeonly image2D aplicacion_visual;

layout(push_constant, std430) uniform Parametros {
	vec4 a0; // tiempo_s, constante de tiempo del oreo (s), -, -
} pc;

bool valido(ivec2 t, ivec2 tam) {
	return t.x >= 0 && t.y >= 0 && t.x < tam.x && t.y < tam.y && imageLoad(geo_normal, t).w > 0.5;
}

float gradiente(ivec2 t, ivec2 d, ivec2 tam) {
	bool mas = valido(t + d, tam);
	bool menos = valido(t - d, tam);
	if (mas && menos) {
		return (imageLoad(espesor_visual, t + d).r - imageLoad(espesor_visual, t - d).r) * 0.5;
	}
	if (mas) {
		return imageLoad(espesor_visual, t + d).r - imageLoad(espesor_visual, t).r;
	}
	if (menos) {
		return imageLoad(espesor_visual, t).r - imageLoad(espesor_visual, t - d).r;
	}
	return 0.0;
}

void main() {
	ivec2 texel = ivec2(gl_GlobalInvocationID.xy);
	ivec2 tam = imageSize(acabado);
	if (texel.x >= tam.x || texel.y >= tam.y) {
		return;
	}
	if (imageLoad(geo_normal, texel).w < 0.5) {
		imageStore(acabado, texel, vec4(0.0));
		imageStore(aplicacion_visual, texel, vec4(0.0));
		return;
	}
	float visual = imageLoad(espesor_visual, texel).r;
	float humedad = exp(-max(pc.a0.x - imageLoad(ultimo_deposito, texel).r, 0.0) / pc.a0.y);
	imageStore(acabado, texel, vec4(
			visual,
			humedad,
			gradiente(texel, ivec2(1, 0), tam),
			gradiente(texel, ivec2(0, 1), tam)));
	float h = imageLoad(espesor, texel).r;
	float seca = h > 0.0 ? clamp(imageLoad(aplicacion, texel).r / h, 0.0, 1.0) : 0.0;
	imageStore(aplicacion_visual, texel, vec4(seca, 0.0, 0.0, 0.0));
}
