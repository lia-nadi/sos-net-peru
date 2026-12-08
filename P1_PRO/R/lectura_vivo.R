# =============================================================================
# Monitoreo en vivo: qué está pasando (en lenguaje claro) y advertencias
# A partir de los sismos reales del periodo (USGS) calcula:
#  - el nivel de actividad de las últimas 24 h frente al promedio del periodo
#  - el sismo más fuerte y qué significa su profundidad
#  - cuánto se habría sentido cada sismo en Lima (mismo modelo de intensidad
#    validado del simulador, en roca y en suelo blando)
#  - si hay condiciones de tsunami (M ≥ 7, superficial y en el mar, últimas 24 h)
#  - qué efecto se espera en la red móvil de Lima
# y arma las advertencias que corresponden a la situación.
# =============================================================================

DESC_MMI <- c("no sentido", "débil", "leve", "ligero", "moderado", "fuerte", "muy fuerte", "severo", "violento", "extremo")
desc_mmi <- function(m) DESC_MMI[pmin(10, pmax(1, round(m)))]

lectura_vivo <- function(v, dias, nivel, contorno = NULL, lima = c(lat = -12.046, lon = -77.043)) {
  items <- list(); adv <- list()
  add <- function(icono, color, titulo, texto) items[[length(items) + 1]] <<- list(icono = icono, color = color, titulo = titulo, texto = texto)
  avisar <- function(icono, color, texto) adv[[length(adv) + 1]] <<- list(icono = icono, color = color, texto = texto)

  if (!NROW(v)) {
    add("circle-check", "success", "Sin sismos con estos filtros",
        "No hay sismos con la magnitud mínima elegida en el periodo. Baja la magnitud mínima o amplía el periodo para ver más actividad.")
  } else {
    d <- dist_km(lima[["lat"]], lima[["lon"]], v$lat, v$lon)
    h <- as.numeric(difftime(Sys.time(), v$t, units = "hours"))
    # Intensidad estimada en Lima para cada sismo (mismo modelo del simulador)
    r <- mapply(function(M, la, lo, pr) dist_ruptura(M, la, lo, pr, lima[["lat"]], lima[["lon"]]), v$mag, v$lat, v$lon, v$prof)
    mmi_roca <- mmi_de(v$mag, r, 0)
    mmi_blando <- mmi_de(v$mag, r, 0.5)

    # 1. Actividad
    n24 <- sum(h < 24); tasa <- NROW(v) / max(1, dias)
    elevada <- dias > 1 && n24 >= max(3, 2 * tasa)
    add("chart-line", if (elevada) "warning" else "info",
        if (elevada) "Actividad sísmica elevada" else "Actividad sísmica habitual",
        sprintf("En las últimas 24 h hubo %d %s; el promedio del periodo es de %.1f por día.", n24, if (n24 == 1) "sismo" else "sismos", tasa))

    # 2. Sismo más fuerte y su profundidad
    i <- which.max(v$mag)
    add("arrow-up-wide-short", if (v$mag[i] >= 6) "danger" else if (v$mag[i] >= 4.5) "warning" else "info",
        "El sismo más fuerte del periodo",
        sprintf("M%.1f el %s (%s), a %.0f km de Lima.", v$mag[i], v$fecha[i], v$lugar[i], d[i]))
    p <- v$prof[i]
    add("layer-group", "secondary", "Qué indica su profundidad",
        if (p <= 70) sprintf("Fue superficial (%d km): concentra el daño cerca del epicentro.", as.integer(p))
        else if (p <= 300) sprintf("Fue de profundidad intermedia (%d km): se siente en un área amplia, pero con menos daño que uno superficial de igual magnitud.", as.integer(p))
        else sprintf("Fue profundo (%d km): suele sentirse poco en la superficie.", as.integer(p)))

    # 3. ¿Se sintió en Lima?
    k <- which.max(mmi_roca)
    if (mmi_roca[k] < 2.5) {
      add("house", "success", "¿Se sintió en Lima?",
          sprintf("Ningún sismo del periodo habría sido sentido en Lima (intensidad estimada %s, %s).", romano(mmi_roca[k]), desc_mmi(mmi_roca[k])))
    } else {
      add("house", if (mmi_blando[k] >= 6) "danger" else if (mmi_blando[k] >= 4) "warning" else "info", "¿Se sintió en Lima?",
          sprintf("El que más se habría sentido es el M%.1f del %s, a %.0f km: intensidad estimada %s (%s) en roca y hasta %s en suelos blandos.",
                  v$mag[k], v$fecha[k], d[k], romano(mmi_roca[k]), desc_mmi(mmi_roca[k]), romano(mmi_blando[k])))
    }

    # 4. Tsunami
    en_mar <- if (!is.null(contorno)) {
      pts <- sf::st_as_sf(data.frame(lon = v$lon, lat = v$lat), coords = c("lon", "lat"), crs = 4326)
      !apply(sf::st_intersects(pts, contorno, sparse = FALSE), 1, any)
    } else rep(TRUE, NROW(v))
    tsu <- v$mag >= 7 & v$prof <= 60 & en_mar & h < 24
    if (any(tsu)) {
      j <- which(tsu)[which.max(v$mag[tsu])]
      add("water", "danger", "Posible tsunami",
          sprintf("Sismo M%.1f superficial en el mar: puede generar un tsunami. Sigue solo los avisos oficiales de la DHN (Marina de Guerra) y del INDECI.", v$mag[j]))
    } else {
      add("water", "success", "Sin condiciones de tsunami",
          "Ningún sismo de las últimas 24 h reúne las condiciones de un tsunami (M ≥ 7, superficial y en el mar).")
    }

    # 5. Red móvil en Lima (sismos de las últimas 24 h)
    m24 <- if (any(h < 24)) max(mmi_blando[h < 24]) else 0
    if (m24 >= 6.5) add("tower-cell", "danger", "Red móvil en Lima",
        "Posibles cortes de luz y caídas de antenas en Lima. Usa el Simulador 3D con este sismo para estimar el impacto en la red.")
    else if (m24 >= 5) add("tower-cell", "warning", "Red móvil en Lima",
        "Posible congestión breve de llamadas: muchas personas llaman a la vez tras sentir el sismo. No se esperan caídas de antenas.")
    else add("tower-cell", "success", "Red móvil en Lima",
        "Sin efectos esperados en la red móvil de Lima: la intensidad estimada es baja.")

    # Advertencias según la situación
    if (any(grepl("Catálogo local", v$fuente)))
      avisar("plug-circle-xmark", "warning", "Sin conexión: se muestran sismos del catálogo local, no en tiempo real.")
    if (any(tsu))
      avisar("person-running", "danger", "Si estás en la costa y sentiste un sismo fuerte y largo, aléjate del mar y sube a zonas altas sin esperar la alerta.")
    r72 <- v$mag >= 5.5 & h < 72
    if (any(r72))
      avisar("arrows-rotate", "warning", sprintf("Pueden ocurrir réplicas en las próximas horas y días tras el sismo M%.1f: revisa daños antes de volver a entrar a edificios.", max(v$mag[r72])))
    if (nivel %in% c("AMARILLO", "ROJO"))
      avisar("comment-sms", "warning", "Usa mensajes de texto en lugar de llamadas para no congestionar la red; el 119 permite dejar mensajes de voz.")
    if (nivel == "ROJO")
      avisar("battery-half", "danger", "Operadores: verificar baterías y grupos electrógenos de los sitios en la zona afectada y reportar caídas a OSIPTEL.")
  }
  # Advertencias que siempre aplican
  avisar("circle-info", "info", "Datos preliminares del USGS: la magnitud y la ubicación pueden corregirse en las horas siguientes. La fuente oficial en el Perú es el IGP.")
  avisar("calculator", "info", "La intensidad en Lima es una estimación del modelo calibrado con 167 observaciones reales (error típico de ±0,8 grados).")
  avisar("scale-balanced", "secondary", "Los niveles verde, amarillo y rojo son una propuesta de este prototipo: la norma vigente no fija umbrales.")
  avisar("bullhorn", "secondary", "Este panel no reemplaza las alertas oficiales del SISMATE, el IGP, la DHN ni el INDECI.")
  list(items = items, advertencias = adv)
}
