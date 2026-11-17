#[compute]
#version 450

// Depósito de pintura en el mapa de espesor (un hilo por texel).
//
// Implementa EXACTAMENTE el modelo de paint/ en CPU: ModeloPulverizacion.tasa_um_s,
// CondicionesPulverizacion (pulverizado seco y humedad de llegada),
// OclusionBoquilla.visibilidad, PeliculaHumeda y MotorPinturaCPU.depositar.
// Si se cambia uno, hay que cambiar el otro; tests/paint/test_motor_gpu.gd compara ambos.
//
// Cada texel lee su punto y normal de la pieza (mapa de geometría horneado),
// suma la contribución de todos los subpasos de la muestra, la multiplica por el
// factor de bordes y cantos y por lo que ve de la boquilla (oclusión), y acumula:
// espesor húmedo (µm), pintura llegada en seco, película fluida, manos y el
// estado del descuelgue. Además suma, por grupo de trabajo, el volumen
// depositado (ml) en un contador de 64 bits (dos uint) para la contabilidad.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

// xyz = posición global (m), w = área del texel (m²; 0 = relleno).
layout(rgba32f, set = 0, binding = 0) uniform restrict readonly image2D geo_posicion;
// xyz = normal global, w = 1 si el texel tiene geometría.
layout(rgba32f, set = 0, binding = 1) uniform restrict readonly image2D geo_normal;
// Factor de bordes y cantos (FactorGeometria).
layout(r32f, set = 0, binding = 2) uniform restrict readonly image2D factor_geometria;
// Espesor húmedo acumulado (µm): la fuente de verdad.
layout(r32f, set = 0, binding = 3) uniform restrict image2D espesor;
// Instante (s) del último depósito apreciable (aspecto húmedo y manos).
layout(r32f, set = 0, binding = 4) uniform restrict image2D ultimo_deposito;
// Película fluida: (F en µm, instante tF en s).
layout(rg32f, set = 0, binding = 5) uniform restrict image2D fluido;
// Descuelgue: (lo que ha caído L en m, mayor exceso Emax en µm).
layout(rg32f, set = 0, binding = 6) uniform restrict image2D descuelgue;
// Aplicación: (pulverizado seco µm, película fluida previa µm, manos, motas: 1 si ha salido una mota en el texel).
layout(rgba32f, set = 0, binding = 7) uniform restrict image2D aplicacion;

// Sitios de motas (rutina de preparación, SitiosDefectos): u de cada texel (2,0 = sin sitio). Solo se lee con carga de suciedad.
layout(r32f, set = 0, binding = 11) uniform restrict readonly image2D sitios;

// Subpasos: 3 vec4 cada uno (ver ModeloPulverizacion.FLOATS_POR_SUBPASO):
//   (boquilla.xyz, dt_s), (eje.xyz, caudal_ml_min), (eje_mayor.xyz × semieje_ref_m, aspecto)
layout(std430, set = 0, binding = 8) restrict readonly buffer Subpasos {
	vec4 datos[];
} subpasos;

// Parámetros de la muestra (MotorPinturaGPU._parametros_deposito):
//   m[0] = (distancia_ref, radio_boquilla, distancia_maxima, incremento_minimo_humedo)
//   m[1] = (sigma_relativa, corte_mahalanobis², normalizacion_recorte, eficiencia_base × presión)
//   m[2] = (perdida_por_m, inicio_borde, fin_borde, separacion_manos_s)
//   m[3] = (inicio_seco, fin_seco, distancia_humeda, distancia_muy_humeda)
//   m[4] = (humedad_maxima_cerca, factor_humedad, unidades_por_ml, asimetria_abanico)
//   m[5] = (umbral_descuelgue U, constante_fluidez τ, coeficiente_descuelgue k, metros_por_micra_exceso)
//   m[6] = (longitud_maxima_descuelgue, pendiente_minima, lado_medio, oclusion_activa)
//   m[7] = (gravedad.xyz, exponente_pendiente_descuelgue)
//   m[8..10] = marco de la oclusión: (p, T), (d, N), (u, celda)  (OclusionBoquilla.marco_de)
//   m[11] = (sesgo_m, sesgo_pendiente, huella, —)
layout(std430, set = 0, binding = 9) restrict readonly buffer Parametros {
	vec4 m[12];
} par;

// Mapa de profundidad desde la boquilla (shaders/oclusion.glsl): 0 = vacía; si no,
// 0xFFFFFFFF − bits de la menor z de la celda.
layout(std430, set = 0, binding = 10) restrict readonly buffer Profundidad {
	uint celdas[];
} profundidad;

// Volumen depositado en unidades de 1e-10 ml: bajo + alto · 2³².
layout(std430, set = 1, binding = 0) restrict buffer Contador {
	uint bajo;
	uint alto;
} contador;

layout(push_constant, std430) uniform Constantes {
	vec4 c0; // numero_subpasos, tiempo_s, carga_suciedad (0 = sin motas), espesor_mota_um
} pc;

shared float suma_grupo[64];

const float TAU = 6.28318530717958647692;
const float DISTANCIA_MINIMA_M = 1e-4;   // OclusionBoquilla.DISTANCIA_MINIMA_M
const float TANGENTE_MAXIMA = 8.0;       // OclusionBoquilla.TANGENTE_MAXIMA

// Caída suave a cero en el borde del abanico. Ver ModeloPulverizacion.ventana_borde.
float ventana_borde(float rho) {
	if (par.m[2].z <= par.m[2].y) {
		return rho <= par.m[2].z ? 1.0 : 0.0;
	}
	return 1.0 - smoothstep(par.m[2].y, par.m[2].z, rho);
}

// Tasa de crecimiento del espesor húmedo (µm/s). Ver ModeloPulverizacion.tasa_um_s.
float tasa_um_s(vec3 punto, vec3 normal, vec3 boquilla, vec3 eje, vec3 eje_mayor, float caudal_ml_min,
		float semieje_ref, float aspecto) {
	vec3 r = punto - boquilla;
	float z = dot(r, eje);
	if (z <= 1e-4 || z > par.m[0].z) {
		return 0.0;
	}
	float coseno = -dot(normal, eje);
	if (coseno <= 0.0) {
		return 0.0;
	}
	float x = dot(r, eje_mayor);
	float y = dot(r, cross(eje, eje_mayor));
	float cono = semieje_ref * z / par.m[0].x;
	float semieje = sqrt(cono * cono + par.m[0].y * par.m[0].y);
	float sigma_mayor = par.m[1].x * semieje;
	float sigma_menor = sigma_mayor * aspecto;
	float m2 = (x * x) / (sigma_mayor * sigma_mayor) + (y * y) / (sigma_menor * sigma_menor);
	if (m2 > par.m[1].y) {
		return 0.0;
	}
	float g = exp(-0.5 * m2) * ventana_borde(sqrt(m2)) * par.m[1].z / (TAU * sigma_mayor * sigma_menor);
	if (par.m[4].w != 0.0) {
		// Abanico torcido (boquilla sucia): ver ModeloPulverizacion.asimetria_abanico.
		g *= max(1.0 + par.m[4].w * x / semieje, 0.0);
	}
	float eficiencia = clamp(par.m[1].w * exp(-par.m[2].x * (z - par.m[0].x)), 0.0, 1.0);
	return caudal_ml_min / 60.0 * eficiencia * g * coseno;
}

// Ver CondicionesPulverizacion.fraccion_seca y humedad_llegada.
float fraccion_seca(float z) {
	return smoothstep(par.m[3].x, par.m[3].y, z);
}

float humedad_llegada(float z) {
	float cerca = 1.0 - smoothstep(par.m[3].w, par.m[3].z, z);
	return (1.0 - fraccion_seca(z)) * (1.0 + (par.m[4].x - 1.0) * cerca) * par.m[4].y;
}

// Ver PeliculaHumeda.
float uno_menos_exp(float x) {
	if (x < 1e-3) {
		return x * (1.0 - x * 0.5 * (1.0 - x / 3.0));
	}
	return 1.0 - exp(-x);
}

float integral_exceso2(float f, float u, float tau, float dt) {
	if (u <= 0.0 || f <= u || dt <= 0.0) {
		return 0.0;
	}
	float b = min(dt, tau * log(f / u));
	float integral = f * f * tau * 0.5 * uno_menos_exp(2.0 * b / tau)
			- 2.0 * u * f * tau * uno_menos_exp(b / tau) + u * u * b;
	return max(integral, 0.0);
}

float pendiente(vec3 n) {
	vec3 g = par.m[7].xyz;
	float p = length(g - n * dot(n, g));
	return p > par.m[6].y ? p : 0.0;
}

float longitud_tras(float f, float l, float emax, float dt, float p) {
	if (par.m[5].x <= 0.0 || p <= 0.0) {
		return l;
	}
	float tope = min(par.m[6].x, emax * par.m[5].w);
	// Umbral de la vertical ÷ pendiente^exponente: tumbada hace falta más película (PeliculaHumeda).
	float caido = par.m[5].z * p * integral_exceso2(f, par.m[5].x / pow(p, par.m[7].w), par.m[5].y, dt);
	return max(l, min(l + caido, tope));
}

// Ver OclusionBoquilla.visibilidad y sesgo.
float visibilidad(vec3 punto, vec3 normal, float lado) {
	vec3 r = punto - par.m[8].xyz;
	vec3 d = par.m[9].xyz;
	float z = dot(r, d);
	if (z <= DISTANCIA_MINIMA_M) {
		return 1.0;
	}
	float t = par.m[8].w;
	float n = par.m[9].w;
	vec3 u = par.m[10].xyz;
	float celda = par.m[10].w;
	float cx = (dot(r, u) / z + t) / celda;
	float cy = (dot(r, cross(d, u)) / z + t) / celda;
	if (cx < 0.0 || cy < 0.0 || cx >= n || cy >= n) {
		return 1.0;
	}
	uint clave = profundidad.celdas[int(floor(cy)) * int(n + 0.5) + int(floor(cx))];
	if (clave == 0u) {
		return 1.0;
	}
	float z_delante = uintBitsToFloat(0xFFFFFFFFu - clave);
	float coseno = abs(dot(normal, normalize(r)));
	float tangente = min(sqrt(max(1.0 - coseno * coseno, 0.0)) / max(coseno, 1e-6), TANGENTE_MAXIMA);
	float sesgo = par.m[11].x + par.m[11].y * (z * celda + lado) * tangente;
	return 1.0 - smoothstep(1.0, 2.0, (z - z_delante) / sesgo);
}

void main() {
	ivec2 texel = ivec2(gl_GlobalInvocationID.xy);
	ivec2 tam = imageSize(espesor);
	uint local = gl_LocalInvocationIndex;
	float volumen_ml = 0.0;

	// Sin "return" anticipado: todos los hilos deben llegar a las barreras.
	if (texel.x < tam.x && texel.y < tam.y) {
		vec4 n4 = imageLoad(geo_normal, texel);
		if (n4.w > 0.5) {
			vec4 p4 = imageLoad(geo_posicion, texel);
			int n = int(pc.c0.x + 0.5);
			float incremento = 0.0;
			float seco = 0.0;
			float fluido_nuevo = 0.0;
			for (int i = 0; i < n; i++) {
				vec4 a = subpasos.datos[3 * i];
				vec4 b = subpasos.datos[3 * i + 1];
				vec4 c = subpasos.datos[3 * i + 2];
				float semieje_ref = length(c.xyz);
				vec3 eje_mayor = c.xyz / max(semieje_ref, 1e-9);
				float tramo = tasa_um_s(p4.xyz, n4.xyz, a.xyz, b.xyz, eje_mayor, b.w, semieje_ref, c.w) * a.w;
				if (tramo > 0.0) {
					float z = dot(p4.xyz - a.xyz, b.xyz);
					incremento += tramo;
					seco += tramo * fraccion_seca(z);
					fluido_nuevo += tramo * humedad_llegada(z);
				}
			}
			float f = imageLoad(factor_geometria, texel).r;
			if (incremento > 0.0 && par.m[6].w > 0.5) {
				f *= visibilidad(p4.xyz, n4.xyz, p4.w > 0.0 ? sqrt(p4.w) : par.m[6].z);
			}
			if (incremento > 0.0 && f > 0.0) {
				incremento *= f;
				float t = pc.c0.y;
				vec2 fl = imageLoad(fluido, texel).rg;
				vec2 de = imageLoad(descuelgue, texel).rg;
				vec4 ap = imageLoad(aplicacion, texel);
				// Llevar la película a este instante (oreo y caída del descuelgue).
				float dt = t - fl.y;
				if (dt > 0.0) {
					de.x = longitud_tras(fl.x, de.x, de.y, dt, pendiente(n4.xyz));
					fl.x = fl.x * exp(-dt / par.m[5].y);
					fl.y = t;
				}
				if (incremento > par.m[0].w) {
					if (t - imageLoad(ultimo_deposito, texel).r > par.m[2].w) {
						// Empieza otra mano en este texel: se apunta lo que seguía fluido.
						ap.z += 1.0;
						ap.y = max(ap.y, fl.x);
					}
					imageStore(ultimo_deposito, texel, vec4(t, 0.0, 0.0, 0.0));
				}
				fl.x += fluido_nuevo * f;
				if (par.m[5].x > 0.0) {
					de.y = max(de.y, fl.x - par.m[5].x);
				}
				ap.x += seco * f;
				// Motas: a un sitio con u < s al que llega pintura le sale una mota, una sola vez (MotorPinturaCPU.depositar).
				// Con la carga a 0 (nada que sacar) la condición uniforme se salta la lectura de sitios: coste 0.
				float mota_um = 0.0;
				if (pc.c0.z > 0.0 && incremento > par.m[0].w && ap.w < 0.5 && imageLoad(sitios, texel).r < pc.c0.z) {
					ap.w = 1.0;
					mota_um = pc.c0.w;
				}
				imageStore(espesor, texel, vec4(imageLoad(espesor, texel).r + incremento + mota_um, 0.0, 0.0, 0.0));
				imageStore(fluido, texel, vec4(fl, 0.0, 0.0));
				imageStore(descuelgue, texel, vec4(de, 0.0, 0.0));
				imageStore(aplicacion, texel, ap);
				// µm × m² = ml
				volumen_ml = incremento * p4.w;
			}
		}
	}

	// Suma del grupo de trabajo en memoria compartida.
	suma_grupo[local] = volumen_ml;
	barrier();
	for (uint paso = 32u; paso > 0u; paso >>= 1u) {
		if (local < paso) {
			suma_grupo[local] += suma_grupo[local + paso];
		}
		barrier();
	}
	if (local == 0u) {
		uint valor = uint(min(suma_grupo[0] * par.m[4].z + 0.5, 4294967040.0));
		if (valor > 0u) {
			uint antes = atomicAdd(contador.bajo, valor);
			// Acarreo a la palabra alta si la baja se ha desbordado.
			if (antes > 0xFFFFFFFFu - valor) {
				atomicAdd(contador.alto, 1u);
			}
		}
	}
}
