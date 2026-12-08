# =============================================================================
# Cadenas de respuesta: quién responde a quién, y cuánto tarda cada eslabón
#  1. Cadena de la alerta sísmica: ruptura → estación del IGP → detección →
#     aprobación en el COEN → SISMATE → celulares, frente a la llegada de la onda S
#  2. Cadena de decisiones de los agentes: institución → norma citada → vacío,
#     y los mensajes entre instituciones (bitácora JSONL del motor)
#  3. Cadena de restablecimiento de la red: corte de luz → batería → caída →
#     reparación, hora por hora y por operador (0-72 h)
# =============================================================================

# ---------------------------------------------------------------- 1. alerta sísmica
cadena_alerta <- function(s, distritos, lat_auto = 2) {
  p <- s$p
  t_p_est <- s$t_det - T_PROC                      # la onda P llega a la estación costera
  lat_manual <- (p$min_manual %||% 8) * 60          # cadena manual en el COEN
  t_man <- s$t_det + lat_manual
  t_aut <- s$t_det + lat_auto
  pob <- distritos$poblacion
  d <- data.frame(distrito = distritos$distrito, poblacion = pob, t_s = s$t_s,
                  aviso_manual = s$t_s - t_man, aviso_auto = s$t_s - t_aut)
  pct_tarde <- function(a) sum(pob[a <= 0]) / sum(pob)
  list(t_p_est = t_p_est, t_det = s$t_det, t_man = t_man, t_aut = t_aut,
       lat_manual = lat_manual, lat_auto = lat_auto,
       s_min = min(s$t_s), s_med = stats::median(s$t_s), s_max = max(s$t_s),
       tarde_manual = pct_tarde(d$aviso_manual), tarde_auto = pct_tarde(d$aviso_auto),
       distritos = d[order(d$t_s), ])
}

# ---------------------------------------------------------------- 2. decisiones de los agentes
cadena_agentes <- function(regs, kb, etapa = NULL) {
  if (!is.null(etapa) && etapa != "todas") regs <- Filter(function(r) r$etapa == as.integer(etapa), regs)
  norma_de <- function(id) {
    if (!is.null(kb) && id %in% kb$id) trimws(sub(" [(].*$", "", kb$norma[match(id, kb$id)])) else "No está en la base"
  }
  alias <- function(x) {
    x <- tolower(gsub("[ -]", "_", x))
    if (grepl("indeci|coen|defensa", x)) return("defensa_civil")
    if (grepl("mtc|osiptel|regulador", x)) return("regulador")
    if (grepl("anpd|datos|minjus", x)) return("autoridad_datos")
    if (grepl("operador_?b", x)) return("operador_b")
    if (grepl("operador", x)) return("operador_a")
    x
  }
  flujo <- do.call(rbind, lapply(regs, function(r) {
    ids <- vapply(r$fundamento %||% list(), function(f) f$id, "")
    vac <- unlist(r$vacios_confirmados)
    normas <- if (length(ids)) unique(vapply(ids, norma_de, "")) else "Sin norma habilitante"
    destino <- if (length(vac)) vac else "Sin vacío"
    do.call(rbind, lapply(normas, function(n)
      data.frame(etapa = r$etapa, agente = r$agente, norma = n, vacio = destino, stringsAsFactors = FALSE)))
  }))
  mensajes <- do.call(rbind, lapply(regs, function(r) {
    ms <- r$mensajes_enviados %||% list()
    # Respuestas del Operador B (actor guionado): llegan como mensajes recibidos
    rb <- Filter(function(m) identical(m$de, "operador_b"), r$mensajes_recibidos %||% list())
    filas <- list()
    if (length(rb)) filas[[1]] <- data.frame(etapa = r$etapa, etapa_nombre = r$etapa_nombre, ronda = r$ronda,
      de = "operador_b", para = r$agente, contenido = vapply(rb, function(m) m$contenido, ""), stringsAsFactors = FALSE)
    if (length(ms)) filas[[length(filas) + 1]] <- data.frame(etapa = r$etapa, etapa_nombre = r$etapa_nombre, ronda = r$ronda,
      de = r$agente, para = vapply(ms, function(m) alias(m$para), ""),
      contenido = vapply(ms, function(m) m$contenido, ""), stringsAsFactors = FALSE)
    if (length(filas)) do.call(rbind, filas) else NULL
  }))
  list(flujo = flujo, mensajes = mensajes)
}

# Nodos y enlaces de un diagrama de Sankey: institución → norma → vacío
sankey_agentes <- function(flujo, nombres_agente, colores_agente) {
  if (is.null(flujo) || !nrow(flujo)) return(NULL)
  a <- aggregate(list(n = rep(1, nrow(flujo))), flujo[, c("agente", "norma")], sum)
  b <- aggregate(list(n = rep(1, nrow(flujo))), flujo[, c("norma", "vacio")], sum)
  ag <- unique(flujo$agente); no <- unique(flujo$norma); va <- sort(unique(flujo$vacio))
  va <- c(setdiff(va, "Sin vacío"), intersect(va, "Sin vacío"))
  etiquetas <- c(vapply(ag, function(x) nombres_agente[[x]] %||% x, ""), no, va)
  color_n <- c(vapply(ag, function(x) colores_agente[[x]] %||% "#94a3b8", ""),
               rep("#64748b", length(no)),
               ifelse(va == "Sin vacío", "#334155", "#f59e0b"))
  idx <- function(x, grupo, off) match(x, grupo) - 1 + off
  src <- c(idx(a$agente, ag, 0), idx(b$norma, no, length(ag)))
  dst <- c(idx(a$norma, no, length(ag)), idx(b$vacio, va, length(ag) + length(no)))
  col_l <- c(paste0(substr(color_n[src[seq_len(nrow(a))] + 1], 1, 7), "66"),
             ifelse(b$vacio == "Sin vacío", "#33415566", "#f59e0b66"))
  list(etiquetas = unname(etiquetas), color = unname(color_n), src = src, dst = dst,
       valor = c(a$n, b$n), color_enlace = col_l)
}

# ---------------------------------------------------------------- 3. restablecimiento de la red
ESTADOS <- c("Operativa", "Con batería", "Caída", "Restablecida")
cadena_red <- function(s, sitios, ops = c("A", "B", "C", "D"), horas = 0:72) {
  sel <- sitios$operador %in% ops
  n <- sum(sel)
  filas <- lapply(horas, function(h) {
    e <- estado_sitios(h, s, sitios)[sel]
    data.frame(hora = h, estado = ESTADOS, pct = 100 * tabulate(e + 1L, 4) / max(1, n))
  })
  d <- do.call(rbind, filas)
  d$estado <- factor(d$estado, levels = ESTADOS)
  caida <- d[d$estado == "Caída", ]
  bat <- d[d$estado == "Con batería", ]
  list(datos = d, n = n,
       pico = caida$pct[which.max(caida$pct)], h_pico = caida$hora[which.max(caida$pct)],
       bat_max = max(bat$pct), h_bat = bat$hora[which.max(bat$pct)],
       h_50 = { r <- caida$hora[caida$hora > caida$hora[which.max(caida$pct)] & caida$pct <= max(caida$pct) / 2]; if (length(r)) r[1] else NA },
       final = caida$pct[nrow(caida)])
}
