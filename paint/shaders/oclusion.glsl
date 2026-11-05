#[compute]
#version 450

// Mapa de profundidad desde la boquilla (un hilo por texel del mapa de espesor).
//
// Misma lógica que OclusionBoquilla.calcular() (paint/oclusion_boquilla.gd): cada
// texel de la pieza con área se estampa en las celdas del mapa que tapa, guardando
// la menor distancia a lo largo del eje de la pistola. Para usar atomicMax con
// enteros se guarda 0xFFFFFFFF − bits(z) (con z > 0 el orden de los bits es el de
// los números): 0 = celda vacía. El buffer se pone a 0 antes de cada muestra.
// shaders/deposito.glsl lo lee para saber qué ve la boquilla.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(rgba32f, set = 0, binding = 0) uniform restrict readonly image2D geo_posicion;

layout(std430, set = 0, binding = 1) restrict buffer Profundidad {
	uint celdas[];
} profundidad;

// Los mismos parámetros que shaders/deposito.glsl (aquí solo se usan el marco y la huella).
layout(std430, set = 0, binding = 2) restrict readonly buffer Parametros {
	vec4 m[12];
} par;

const float DISTANCIA_MINIMA_M = 1e-4;   // OclusionBoquilla.DISTANCIA_MINIMA_M
const int RADIO_HUELLA_MAXIMO = 4;       // OclusionBoquilla.RADIO_HUELLA_MAXIMO

void main() {
	ivec2 texel = ivec2(gl_GlobalInvocationID.xy);
	ivec2 tam = imageSize(geo_posicion);
	if (texel.x >= tam.x || texel.y >= tam.y) {
		return;
	}
	vec4 p4 = imageLoad(geo_posicion, texel);
	if (p4.w <= 0.0) {
		return;
	}
	vec3 r = p4.xyz - par.m[8].xyz;
	vec3 d = par.m[9].xyz;
	float z = dot(r, d);
	if (z <= DISTANCIA_MINIMA_M) {
		return;
	}
	float t = par.m[8].w;
	int n = int(par.m[9].w + 0.5);
	vec3 u = par.m[10].xyz;
	float celda = par.m[10].w;
	float cx = (dot(r, u) / z + t) / celda;
	float cy = (dot(r, cross(d, u)) / z + t) / celda;
	float h = par.m[11].z * sqrt(p4.w) / (z * celda);
	if (cx + h < 0.0 || cy + h < 0.0 || cx - h >= float(n) || cy - h >= float(n)) {
		return;
	}
	int ix = int(floor(cx));
	int iy = int(floor(cy));
	int i0 = max(int(floor(cx - h)), max(ix - RADIO_HUELLA_MAXIMO, 0));
	int i1 = min(int(floor(cx + h)), min(ix + RADIO_HUELLA_MAXIMO, n - 1));
	int j0 = max(int(floor(cy - h)), max(iy - RADIO_HUELLA_MAXIMO, 0));
	int j1 = min(int(floor(cy + h)), min(iy + RADIO_HUELLA_MAXIMO, n - 1));
	uint clave = 0xFFFFFFFFu - floatBitsToUint(z);
	for (int j = j0; j <= j1; j++) {
		for (int i = i0; i <= i1; i++) {
			atomicMax(profundidad.celdas[j * n + i], clave);
		}
	}
}
