# Base de personas de 60 años o más, Censo 2024
# Autora: Fernanda Bello
#
# Que hace este script (se corre UNA sola vez):
#   1. Abre la base completa de personas del Censo 2024 (18,5 millones de filas).
#   2. Se queda con las personas de 60 años o más y con las variables que usa
#      el proyecto.
#   3. Guarda esa base reducida en datos_originales/mayores60_censo2024.parquet
#      (unos 19 MB, frente a los mas de 300 MB de la base completa).
#
# Despues, limpieza_censo2024.R trabaja solo con la base reducida, que carga
# mucho mas rapido.
#
# La base completa se descarga en https://censo2024.ine.gob.cl/resultados/
# ("Base de microdatos - Viviendas, hogares, personas Censo 2024 (parquet)").
# Ninguna de las dos bases se sube a GitHub: la carpeta datos_originales/
# esta excluida en el archivo .gitignore.

library(arrow)    # lee y escribe archivos .parquet
library(dplyr)


# 1. ABRIR LA BASE COMPLETA ------------------------------------------------
# Cambiar la ruta si la base esta en otra carpeta.
# open_dataset() solo "conecta" con el archivo: no lo carga entero en memoria.
personas <- open_dataset("C:/Users/ferna/OneDrive - udd.cl/Documentos/CENSO 2024/personas_censo2024.parquet")


# 2. VALIDACION CON EL MANUAL DEL INE (pags. 60-61) -----------------------
# Debe dar: 1 = 9.457.200 / 2 = 7.301.521 / 3 = 1.608.650 / -99 = 113.061
personas %>% count(p25_lug_nacimiento) %>% collect()


# 3. PERSONAS DE 60 AÑOS O MAS, SOLO CON LAS VARIABLES QUE SE USAN ---------
# Se usa edad_quinquenal porque "edad" esta suprimida (-66) en comunas
# con menos de 6.000 habitantes.
# select() deja solo las columnas indicadas.
# collect() trae el resultado a R (aqui recien se leen los datos).
mayores60 <- personas %>%
  filter(edad_quinquenal >= 60) %>%
  select(region, comuna, comuna_bajo_umbral, sexo, edad_quinquenal,
         p24_lug_resid5, p24_lug_resid5_esp,
         p25_lug_nacimiento, p25_lug_nacimiento_esp) %>%
  collect()

nrow(mayores60)   # debe dar 3.665.028


# 4. GUARDAR LA BASE REDUCIDA ----------------------------------------------
# write_parquet() funciona igual que write.csv(), pero guarda en formato
# parquet, que pesa menos y se lee mas rapido.
dir.create("datos_originales", showWarnings = FALSE)
write_parquet(mayores60, "datos_originales/mayores60_censo2024.parquet")
