# Limpieza de datos: migración interna de personas de 60 años o más, Censo 2024
# Autora: Fernanda Bello
#
# Que hace este script:
#   1. Abre la base de personas de 60 años o mas del Censo 2024, creada con
#      crear_base_mayores60.R (correr ese script primero, una sola vez).
#   2. Calcula su region de nacimiento y su region de residencia en abril de 2019.
#   3. Exporta cuatro tablas en formato CSV para la pagina web.

library(arrow)    # lee archivos .parquet
library(dplyr)


# 1. ABRIR LA BASE DE PERSONAS DE 60 AÑOS O MAS ----------------------------
personas <- open_dataset("datos_originales/mayores60_censo2024.parquet")


# 2. CONTROL ----------------------------------------------------------------
# Debe dar 3.665.028 personas
personas %>% count() %>% collect()


# 3. PERSONAS DE 60 AÑOS O MAS ---------------------------------------------
# La base ya tiene solo personas de 60 años o mas (filtradas con
# edad_quinquenal en crear_base_mayores60.R); el filtro se deja como control.
mayores <- personas %>%
  filter(edad_quinquenal >= 60)


# 4. REGION DE NACIMIENTO (pregunta 25) -------------------------------------
# p25_lug_nacimiento: 1 = esta comuna, 2 = otra comuna, 3 = otro pais, -99 = no responde
# p25_lug_nacimiento_esp: comuna (ej. 13101) o region sola (ej. 13000)
#   -66 = suprimido (comunas < 6.000 hab.), -99 = no responde
# Codigos de region_nac: 1 a 16 = region; 99 = otro pais;
#   -66 = otra comuna sin region conocida; -99 = sin informacion
mayores <- mayores %>%
  mutate(region_nac = case_when(
    p25_lug_nacimiento == 1 ~ as.integer(region),
    p25_lug_nacimiento == 2 & p25_lug_nacimiento_esp >= 1000 ~ as.integer(trunc(p25_lug_nacimiento_esp / 1000)),
    p25_lug_nacimiento == 2 & p25_lug_nacimiento_esp == -66 ~ -66L,
    p25_lug_nacimiento == 2 & p25_lug_nacimiento_esp == -99 ~ -99L,
    p25_lug_nacimiento == 3 ~ 99L,
    p25_lug_nacimiento == -99 ~ -99L
  ))

# Origen respecto del lugar donde vive hoy:
# 1 = misma comuna; 2 = otra comuna, misma region; 3 = otra region;
# 4 = otro pais; 5 = otra comuna, region no identificable; -99 = sin informacion
mayores <- mayores %>%
  mutate(origen = case_when(
    p25_lug_nacimiento == 1 ~ 1,
    region_nac == region ~ 2,
    region_nac %in% 1:16 ~ 3,
    region_nac == 99 ~ 4,
    region_nac == -66 ~ 5,
    region_nac == -99 ~ -99
  ))


# 5. REGION DE RESIDENCIA EN ABRIL DE 2019 (pregunta 24) ---------------------
# p24_lug_resid5: 1 = aun no nacia, 2 = esta comuna, 3 = otra comuna,
#   4 = otro pais, -99 = no responde
# Codigos de region_2019: 1 a 16 = region; 99 = otro pais; -99 = sin informacion
mayores <- mayores %>%
  mutate(region_2019 = case_when(
    p24_lug_resid5 == 2 ~ as.integer(region),
    p24_lug_resid5 == 3 & p24_lug_resid5_esp >= 1000 ~ as.integer(trunc(p24_lug_resid5_esp / 1000)),
    p24_lug_resid5 == 3 ~ -99L,
    p24_lug_resid5 == 4 ~ 99L,
    p24_lug_resid5 == -99 ~ -99L
  ))


# 6. TABLAS PARA LA PAGINA --------------------------------------------------
# sexo: 1 = hombre, 2 = mujer. La pagina suma ambos para "Ambos sexos".

# a) Origen de las personas mayores en cada region (control: suma 3.665.028)
origen_region <- mayores %>%
  count(region, sexo, origen) %>%
  collect()

# b) Region de nacimiento -> region donde viven hoy (solo nacidos en Chile
#    con region conocida)
flujos_nacimiento <- mayores %>%
  filter(region_nac %in% 1:16) %>%
  count(region_nac, region, sexo) %>%
  collect()

# c) Region donde vivian en 2019 -> region donde viven hoy (solo quienes
#    vivian en Chile en 2019, mismo criterio que el INE).
#    Control con el INE (Tabla 6): con 65 años o mas son 2.551.702 personas
#    y 90.459 cambiaron de region.
flujos_2019 <- mayores %>%
  filter(region_2019 %in% 1:16) %>%
  count(region_2019, region, sexo) %>%
  collect()

# d) Personas que cambiaron de region entre 2019 y 2024, segun su region de
#    nacimiento, la region donde vivian en 2019 y la region donde viven hoy.
#    Sirve para ver si volvieron a su region de nacimiento (migracion de
#    retorno). Control: suma 129.629 personas.
retorno <- mayores %>%
  filter(region_2019 %in% 1:16, region_2019 != region) %>%
  count(region_nac, region_2019, region, sexo) %>%
  collect()

sum(origen_region$n)
sum(retorno$n)


# 7. CODIGOS DE REGION CON DOS DIGITOS --------------------------------------
# El mapa (datos/regiones.geojson) usa codigos de texto "01" a "16".
# sprintf("%02d", 1) agrega un cero a la izquierda: 1 -> "01".
origen_region <- origen_region %>%
  mutate(region = sprintf("%02d", region))

flujos_nacimiento <- flujos_nacimiento %>%
  mutate(region_nac = sprintf("%02d", region_nac),
         region = sprintf("%02d", region))

flujos_2019 <- flujos_2019 %>%
  mutate(region_2019 = sprintf("%02d", region_2019),
         region = sprintf("%02d", region))

# En region_nac quedan tambien los codigos 99, -66 y -99 (otro pais o sin
# region conocida); sprintf los deja como "99", "-66" y "-99".
retorno <- retorno %>%
  mutate(region_nac = sprintf("%02d", region_nac),
         region_2019 = sprintf("%02d", region_2019),
         region = sprintf("%02d", region))


# 8. EXPORTAR ---------------------------------------------------------------
write.csv(origen_region, "datos/origen_region_2024.csv",
          row.names = FALSE, fileEncoding = "UTF-8")
write.csv(flujos_nacimiento, "datos/flujos_nacimiento_2024.csv",
          row.names = FALSE, fileEncoding = "UTF-8")
write.csv(flujos_2019, "datos/flujos_2019_2024.csv",
          row.names = FALSE, fileEncoding = "UTF-8")
write.csv(retorno, "datos/retorno_2019_2024.csv",
          row.names = FALSE, fileEncoding = "UTF-8")
