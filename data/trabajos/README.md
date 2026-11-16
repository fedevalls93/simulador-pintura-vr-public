# data/trabajos/ — los trabajos de taller del menú

Cada ficha es **un trabajo** de los que el alumno elige en el paso 3 del menú, **«¿Qué trabajo vas a
hacer?»**. Tipo de ficha: `FichaTrabajo` (`core/tipos/ficha_trabajo.gd`).

Un trabajo **no lleva valores técnicos de pintura** (espesores, manos, tiempos de secado): solo dice cómo se
llama, en qué columna sale, en qué orden y **a qué apunta**. Los números salen del producto o del sistema al
que apunta, así que cada valor se cambia en un único sitio (`data/productos/` o `data/sistemas/`, o con el
editor de fichas del simulador).

| Campo | Qué es |
|---|---|
| `id` | Igual que el nombre del fichero. |
| `nombre` | Lo que lee el alumno en el botón. |
| `grupo` | `fondo` (columna «Fondos») o `acabado` (columna «Acabados»). **Lo da esta ficha, no el producto:** el aparejo es un fondo aunque `aparejo_2k.tres` diga `tipo = "acabado"`. |
| `orden` | Puesto dentro de su columna (de menos a más). |
| `resumen` | Solo en los sistemas: las capas en pocas palabras, que se lee bajo el nombre («base de color + barniz»). |
| `producto_id` | Producto suelto, una sola capa (`data/productos/`). |
| `sistema_id` | Sistema de varias capas (`data/sistemas/`). **Se rellena uno solo de los dos.** |

## Los trabajos por defecto (aprobados el 16 nov 2026)

| Grupo | Trabajo | Apunta a | Espesor seco (objetivo y tolerancia) |
|---|---|---|---|
| Fondos | Anclaje | producto `anclaje_wash_primer` | 8 µm (6–10) |
| Fondos | Imprimación epoxi | producto `imprimacion_epoxi` | 20 µm (15–23) |
| Fondos | Aparejo | producto `aparejo_2k` | 57 µm (38–76) |
| Acabados | Acabado monocapa (esmalte) | producto `acabado_poliuretano` (solo el esmalte, una capa) | 60 µm (51–76) |
| Acabados | Bicapa | sistema `bicapa` | base 17,5 + barniz 55 µm |
| Acabados | Tricapa | sistema `tricapa` | base 17,5 + intermedia 15 + barniz 55 µm |
| Acabados | Sistema aeronáutico completo | sistema `aeronautico` (4 capas) | anclaje 8 + imprimación 20 + aparejo 57 + esmalte 60 µm |

**No se ofrecen** el sistema de 2 capas (`data/sistemas/monocapa.tres`: imprimación + esmalte) ni la
cuatricapa. El de 2 capas sigue en `data/sistemas/` por si se decide ofrecerlo más adelante (bastaría una
ficha nueva aquí).

## Qué trabajos le salen al alumno con cada pieza

Solo salen los trabajos que **admite la pieza**: un producto suelto, si está en `productos_permitidos` de la
pieza (`data/piezas/`); un sistema, si lo están **todas** sus capas. Y **el que pide la pieza** (su
`producto_id`) va el primero y sale marcado «Lo que pide la pieza».

La tabla pieza → trabajos está fijada en `tests/piezas/test_piezas_trabajos.gd`: si cambias una pieza, un
sistema o un trabajo y la tabla ya no es la que se revisó, el test falla y dice cuál. Para que una pieza
ofrezca un trabajo nuevo, añade a su `productos_permitidos` los productos que ese trabajo necesita.

## Cómo añadir un trabajo

1. Copia una ficha de esta carpeta, cámbiale el nombre del fichero y el `id`.
2. Pon su `nombre`, `grupo`, `orden` y a qué apunta (`producto_id` **o** `sistema_id`).
3. Añade los productos que necesite a `productos_permitidos` de las piezas donde quieras que salga.
4. Ejecuta `tools/check.sh` y `tools/comprobar_menus.sh`: si con el trabajo nuevo el paso no cabe sin
   desplazar, lo dirán.

**Cuántos caben:** el paso del menú se ve entero, sin desplazar, con **hasta 3 trabajos por columna**, que es
lo que ofrece hoy cualquier pieza (la que más: 5 trabajos, 3 fondos + 2 acabados, o 1 fondo + 3 acabados).
Una pieza que admitiera los 7 trabajos (por ejemplo, una con `productos_permitidos` vacío, que admite
cualquier producto) tendría 4 acabados y **le faltarían unos 120 px**: el paso se desplazaría (aviso
«▼ MÁS ABAJO»). Si algún día hace falta, `tools/comprobar_menus.sh` y `tests/ui/test_pantalla_trabajo.gd`
lo dirán; no se resuelve reduciendo la letra (mínimos de `data/legibilidad/`).
