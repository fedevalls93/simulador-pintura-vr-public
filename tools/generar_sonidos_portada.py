#!/usr/bin/env python3
"""Genera la música y los efectos de sonido de la portada (portada/sonido/).

Todo el sonido de la portada es sintetizado aquí, sin muestras de terceros: es obra
propia del proyecto y se publica como CC0 (dominio público). Ver docs/dependencias.md.

Uso (desde la raíz del proyecto):
    python3 tools/generar_sonidos_portada.py
Necesita Python 3 con numpy y ffmpeg con libvorbis (para la música en OGG).
Es determinista: siempre genera los mismos ficheros.

Ficheros:
    musica_portada.ogg   música ambiental de 64 s que se repite sin corte (bucle perfecto)
    titulo.wav           aparición del título: pasada de aerógrafo de izquierda a derecha,
                         golpe grave y acorde brillante
    menu.wav             aparición del menú (el panel se enciende)
    foco.wav             el rayo o el ratón pasa por un botón
    seleccion.wav        se elige una opción
    atras.wav            volver a la pantalla anterior
    no_disponible.wav    se pulsa una opción "Próximamente"
    transicion.wav       se sale de la portada (fundido a negro)
"""

import math
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
CARPETA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "portada", "sonido")
RNG = np.random.default_rng(20261105)


# --- Utilidades -----------------------------------------------------------------------

def nota(midi):
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def guardar_wav(ruta, senal):
    """senal: (n,) mono o (n, 2) estéreo, valores en -1..1."""
    senal = np.clip(senal, -1.0, 1.0)
    canales = 1 if senal.ndim == 1 else senal.shape[1]
    datos = (senal * 32767.0).astype("<i2")
    with wave.open(ruta, "wb") as w:
        w.setnchannels(canales)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(datos.tobytes())


def normalizar(senal, pico_db):
    pico = np.max(np.abs(senal))
    return senal if pico == 0 else senal * (10 ** (pico_db / 20.0) / pico)


def tiempo(segundos):
    return np.arange(int(segundos * SR)) / SR


def envolvente(n, ataque, caida, curva=4.0):
    """Ataque lineal y caída exponencial (segundos)."""
    t = np.arange(n) / SR
    env = np.minimum(1.0, t / max(ataque, 1e-4))
    return env * np.exp(-np.maximum(0.0, t - ataque) * curva / max(caida, 1e-4))


def filtro_fft(senal, bajo=None, alto=None, orden=2.0):
    """Paso banda suave aplicado en frecuencia (circular: no rompe un bucle)."""
    espectro = np.fft.rfft(senal, axis=0)
    f = np.fft.rfftfreq(senal.shape[0], 1.0 / SR)
    g = np.ones_like(f)
    if alto is not None:
        g /= np.sqrt(1.0 + (f / alto) ** (2 * orden))
    if bajo is not None:
        g /= np.sqrt(1.0 + (bajo / np.maximum(f, 1e-3)) ** (2 * orden))
    if senal.ndim == 2:
        g = g[:, None]
    return np.fft.irfft(espectro * g, n=senal.shape[0], axis=0)


def filtro_barrido(senal, f_inicio, f_fin, q=1.2):
    """Paso banda con la frecuencia central barriendo (filtro de estado variable)."""
    n = senal.shape[0]
    centros = f_inicio * (f_fin / f_inicio) ** (np.arange(n) / max(n - 1, 1))
    salida = np.zeros(n)
    bajo = banda = 0.0
    amort = 1.0 / q
    for i in range(n):
        f = 2.0 * math.sin(math.pi * min(centros[i], SR / 6.0) / SR)
        alto = senal[i] - bajo - amort * banda
        banda += f * alto
        bajo += f * banda
        salida[i] = banda
    return salida


def peine(x, retardo, g):
    """Filtro peine con realimentación, por bloques del tamaño del retardo."""
    y = np.zeros_like(x)
    for inicio in range(0, x.shape[0], retardo):
        fin = min(inicio + retardo, x.shape[0])
        y[inicio:fin] = x[inicio:fin]
        if inicio >= retardo:
            y[inicio:fin] += g * y[inicio - retardo:fin - retardo]
    return y


def pasatodo(x, retardo, g):
    y = np.zeros_like(x)
    for inicio in range(0, x.shape[0], retardo):
        fin = min(inicio + retardo, x.shape[0])
        y[inicio:fin] = -g * x[inicio:fin]
        if inicio >= retardo:
            y[inicio:fin] += x[inicio - retardo:fin - retardo] + g * y[inicio - retardo:fin - retardo]
    return y


def reverberacion(x, tamano=1.0, amortiguado=4500.0):
    """Reverberación de Schroeder estéreo (4 peines + 2 pasatodo por canal)."""
    if x.ndim == 1:
        x = np.stack([x, x], axis=1)
    salida = np.zeros_like(x)
    retardos = [(1557, 1617, 1491, 1422), (1601, 1559, 1453, 1379)]
    for c in range(2):
        entrada = filtro_fft(x[:, c], alto=amortiguado, orden=1.0)
        acumulado = np.zeros(x.shape[0])
        for r in retardos[c]:
            acumulado += peine(entrada, int(r * tamano), 0.84)
        acumulado = pasatodo(acumulado, int(556 * tamano) + c * 23, 0.5)
        acumulado = pasatodo(acumulado, int(441 * tamano) + c * 17, 0.5)
        salida[:, c] = acumulado * 0.25
    return salida


def campana(f, n, caida, brillo=1.0):
    """Nota de campana metálica: parciales inarmónicos que se apagan antes cuanto más agudos."""
    t = np.arange(n) / SR
    s = np.zeros(n)
    for razon, amplitud in ((1.0, 1.0), (2.01, 0.42 * brillo), (2.76, 0.3 * brillo), (5.40, 0.12 * brillo)):
        s += amplitud * np.sin(2 * np.pi * f * razon * t) * np.exp(-t * razon / caida)
    return s * np.minimum(1.0, t / 0.004)


def ruido(n):
    return RNG.standard_normal(n)


def panoramizar(mono, posicion):
    """posicion: -1 (izquierda) … 1 (derecha); escalar o por muestra. Ley de potencia constante."""
    angulo = (np.asarray(posicion) + 1.0) * np.pi / 4.0
    return np.stack([mono * np.cos(angulo), mono * np.sin(angulo)], axis=1)


# --- Música ambiental -------------------------------------------------------------------

DURACION_MUSICA = 64.0
# Cuatro acordes de 16 s en re dórico: Dm9, Sib maj7(#11), Fa maj7/La, Do 6/9.
ACORDES = [
    (38, [53, 57, 60, 64]),
    (34, [53, 57, 62, 64]),
    (41, [52, 57, 60, 67]),
    (36, [52, 55, 62, 69]),
]


def cuantizar(f):
    """Frecuencia con un número entero de ciclos en el bucle: así empalma sin chasquidos."""
    return round(f * DURACION_MUSICA) / DURACION_MUSICA


def ventana_circular(t, centro, mitad):
    """Ventana alrededor de 'centro' que da la vuelta al bucle. Es un fundido de potencia
    constante: con ventanas separadas 'mitad', el volumen no baja al cambiar de acorde."""
    d = np.abs(((t - centro + DURACION_MUSICA / 2) % DURACION_MUSICA) - DURACION_MUSICA / 2)
    return np.where(d < mitad, np.cos(0.5 * np.pi * d / mitad), 0.0)


def musica():
    n = int(DURACION_MUSICA * SR)
    t = np.arange(n) / SR
    seco = np.zeros((n, 2))
    tramo = DURACION_MUSICA / len(ACORDES)
    # Brillo del colchón: sube y baja despacio (periodo = el bucle entero).
    brillo = 0.55 + 0.45 * np.sin(2 * np.pi * t / DURACION_MUSICA) ** 2

    for k, (bajo, notas) in enumerate(ACORDES):
        centro = k * tramo + tramo / 2
        ventana = ventana_circular(t, centro, tramo)
        activo = ventana > 0
        ta = t[activo]
        # Colchón: tres voces desafinadas por nota, a izquierda, centro y derecha.
        for m in notas:
            for desafine, posicion in ((-0.07, -0.7), (0.0, 0.0), (0.07, 0.7)):
                f0 = nota(m + desafine)
                voz = np.zeros(ta.shape[0])
                for h in range(1, 8):
                    amplitud = (1.0 / h ** 1.4) * np.exp(-(h - 1) / (1.2 + 3.0 * brillo[activo]))
                    voz += amplitud * np.sin(2 * np.pi * cuantizar(f0 * h) * ta + RNG.uniform(0, 2 * np.pi))
                seco[activo] += panoramizar(voz * ventana[activo] * 0.05, posicion)
        # Grave: seno con su octava, entrando despacio.
        fb = cuantizar(nota(bajo))
        grave = (np.sin(2 * np.pi * fb * ta) + 0.25 * np.sin(2 * np.pi * 2 * fb * ta)) * ventana[activo] * 0.16
        seco[activo] += panoramizar(grave, 0.0)

    # Aire de la cabina: ruido grave filtrado que "respira" (la extracción en marcha).
    aire = np.stack([ruido(n), ruido(n)], axis=1)
    aire = filtro_fft(aire, bajo=60.0, alto=420.0, orden=1.5)
    aire /= np.max(np.abs(aire))
    respiracion = 0.75 + 0.25 * np.sin(2 * np.pi * t * 4 / DURACION_MUSICA)
    seco += aire * respiracion[:, None] * 0.09
    siseo = filtro_fft(np.stack([ruido(n), ruido(n)], axis=1), bajo=2500.0, alto=7000.0, orden=1.5)
    siseo /= np.max(np.abs(siseo))
    seco += siseo * (0.5 + 0.5 * np.sin(2 * np.pi * t * 2 / DURACION_MUSICA + 1.0) ** 2)[:, None] * 0.012

    # Gotas metálicas: notas sueltas de campana de la pentatónica de re, repartidas por el bucle.
    pentatonica = [74, 77, 79, 81, 84, 86, 88]
    momento = 1.3
    while momento < DURACION_MUSICA - 0.1:
        m = pentatonica[RNG.integers(len(pentatonica))]
        duracion = int(3.5 * SR)
        gota = campana(nota(m), duracion, caida=0.9, brillo=0.8) * 0.05 * RNG.uniform(0.6, 1.0)
        estereo = panoramizar(gota, RNG.uniform(-0.8, 0.8))
        indices = (int(momento * SR) + np.arange(duracion)) % n
        np.add.at(seco, indices, estereo)
        momento += RNG.uniform(2.4, 5.2)

    # Reverberación en régimen permanente: se procesa el bucle dos veces y se queda la
    # segunda vuelta, así la cola del final cae sobre el principio sin corte.
    doble = np.concatenate([seco, seco], axis=0)
    humedo = reverberacion(doble, tamano=1.6, amortiguado=5000.0)[n:]
    mezcla = seco * 0.75 + humedo * 0.9
    mezcla = filtro_fft(mezcla, bajo=28.0, orden=1.0)
    return normalizar(mezcla, -4.0)


# --- Efectos ------------------------------------------------------------------------------

def efecto_foco():
    n = int(0.06 * SR)
    t = np.arange(n) / SR
    s = np.sin(2 * np.pi * 2350 * t) * np.exp(-t * 90) + 0.4 * np.sin(2 * np.pi * 1175 * t) * np.exp(-t * 60)
    clic = filtro_fft(ruido(n), bajo=3000.0) * np.exp(-t * 900) * 0.3
    return normalizar((s + clic) * np.minimum(1.0, t / 0.0015), -16.0)


def efecto_seleccion():
    n = int(0.55 * SR)
    s = np.zeros(n)
    for retraso, m in ((0.0, 88), (0.07, 95)):
        inicio = int(retraso * SR)
        s[inicio:] += campana(nota(m), n - inicio, caida=0.18, brillo=0.6)
    t = np.arange(n) / SR
    # Soplo corto de aerógrafo ("tss").
    soplo = filtro_fft(ruido(n), bajo=4000.0, alto=11000.0) * np.exp(-t * 28) * np.minimum(1.0, t / 0.01)
    s = s / np.max(np.abs(s)) + 0.5 * soplo / np.max(np.abs(soplo))
    estereo = reverberacion(s, tamano=0.7) * 0.35 + panoramizar(s, 0.0)
    return normalizar(estereo, -7.0)


def efecto_atras():
    n = int(0.4 * SR)
    s = np.zeros(n)
    for retraso, m in ((0.0, 83), (0.06, 76)):
        inicio = int(retraso * SR)
        s[inicio:] += campana(nota(m), n - inicio, caida=0.15, brillo=0.4)
    estereo = reverberacion(s, tamano=0.6) * 0.3 + panoramizar(s, 0.0)
    return normalizar(estereo, -9.0)


def efecto_no_disponible():
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for retraso in (0.0, 0.09):
        tt = np.maximum(0.0, t - retraso)
        golpe = np.sin(2 * np.pi * (170 * tt - 120 * tt * tt)) * np.exp(-tt * 38) * (t >= retraso)
        s += golpe
    s += filtro_fft(ruido(n), alto=900.0) * np.exp(-t * 30) * 0.15
    return normalizar(s * np.minimum(1.0, t / 0.002), -9.0)


def efecto_menu():
    n = int(1.1 * SR)
    t = np.arange(n) / SR
    subida = filtro_barrido(ruido(n), 400.0, 5000.0, q=2.0)
    subida *= np.sin(np.pi * np.minimum(1.0, t / 0.55)) ** 2 * (t < 0.55)
    s = subida / np.max(np.abs(subida)) * 0.35
    inicio = int(0.42 * SR)
    for m in (74, 81, 86):
        s[inicio:] += campana(nota(m), n - inicio, caida=0.5, brillo=0.5) * 0.3
    estereo = reverberacion(s, tamano=1.0) * 0.5 + panoramizar(s, np.linspace(-0.4, 0.4, n))
    return normalizar(estereo, -6.0)


def efecto_titulo():
    """Pasada de aerógrafo de izquierda a derecha mientras se pinta el título."""
    n = int(4.2 * SR)
    t = np.arange(n) / SR
    duracion_pasada = 1.6
    pasada = filtro_barrido(ruido(n), 900.0, 7000.0, q=1.4)
    env = np.minimum(1.0, t / 0.18) * np.where(t < duracion_pasada, 1.0, np.exp(-(t - duracion_pasada) * 5.0))
    pasada = pasada / np.max(np.abs(pasada)) * env * 0.5
    estereo = panoramizar(pasada, np.clip(-0.9 + 1.8 * t / duracion_pasada, -0.9, 0.9))
    # Golpe grave al terminar la pasada.
    inicio = int(duracion_pasada * SR)
    tt = t[inicio:] - duracion_pasada
    golpe = np.sin(2 * np.pi * (62 * tt - 9 * tt * tt)) * np.exp(-tt * 2.2) * np.minimum(1.0, tt / 0.01) * 0.6
    estereo[inicio:] += panoramizar(golpe, 0.0)
    # Acorde brillante (re, fa, la, mi) que se abre y queda sonando.
    acorde = np.zeros(n)
    for retraso, m in ((0.0, 74), (0.05, 77), (0.1, 81), (0.15, 88)):
        i = inicio + int(retraso * SR)
        acorde[i:] += campana(nota(m), n - i, caida=1.4, brillo=0.7) * 0.22
    estereo += panoramizar(acorde, 0.0)
    estereo = estereo + reverberacion(estereo, tamano=1.5) * 0.55
    return normalizar(estereo, -4.0)


def efecto_transicion():
    n = int(1.4 * SR)
    t = np.arange(n) / SR
    soplo = filtro_barrido(ruido(n), 6000.0, 300.0, q=1.6)
    soplo *= np.sin(np.pi * np.clip(t / 1.2, 0.0, 1.0)) ** 1.5
    grave = np.sin(2 * np.pi * (50 * t)) * np.sin(np.pi * np.clip(t / 1.4, 0.0, 1.0)) * 0.4
    s = soplo / np.max(np.abs(soplo)) * 0.6 + grave
    estereo = panoramizar(s, np.linspace(0.5, -0.5, n))
    estereo = estereo + reverberacion(estereo, tamano=1.3) * 0.4
    return normalizar(estereo, -6.0)


def main():
    os.makedirs(CARPETA, exist_ok=True)
    efectos = {
        "foco.wav": efecto_foco,
        "seleccion.wav": efecto_seleccion,
        "atras.wav": efecto_atras,
        "no_disponible.wav": efecto_no_disponible,
        "menu.wav": efecto_menu,
        "titulo.wav": efecto_titulo,
        "transicion.wav": efecto_transicion,
    }
    for nombre, generador in efectos.items():
        guardar_wav(os.path.join(CARPETA, nombre), generador())
        print("Generado", nombre)

    with tempfile.TemporaryDirectory() as temporal:
        wav = os.path.join(temporal, "musica.wav")
        guardar_wav(wav, musica())
        ogg = os.path.join(CARPETA, "musica_portada.ogg")
        resultado = subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg])
        if resultado.returncode != 0:
            print("ERROR: ffmpeg no ha podido codificar la música en OGG.", file=sys.stderr)
            return 1
    print("Generado musica_portada.ogg")
    return 0


if __name__ == "__main__":
    sys.exit(main())
