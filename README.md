# Migración interna de las personas mayores en Chile

Visualización interactiva sobre el lugar de nacimiento y los cambios de región
de las personas de 60 años o más, a nivel regional.

**Estado:** en construcción.

**Versiones:**

- `index.html`: Censo de Población y Vivienda 2024.
- `comparacion-2017-2024.html`: comparación entre los censos 2017 y 2024 (pendiente).

**Fuente de datos:** Instituto Nacional de Estadísticas (INE), microdatos del
Censo de Población y Vivienda 2024.

**Cómo reproducir los datos:**

1. Descargar la base de microdatos del Censo 2024 desde
   https://censo2024.ine.gob.cl/resultados/ y descomprimir `personas_censo2024.parquet`.
2. Correr `crear_base_mayores60.R` (una sola vez, ajustando la ruta de la base).
   Guarda la base de personas de 60 años o más en
   `datos_originales/mayores60_censo2024.parquet`.
3. Correr `limpieza_censo2024.R`, que genera los archivos de la carpeta `datos/`.

Los microdatos no se incluyen en este repositorio por su tamaño.

**Autora:** Fernanda Bello.
