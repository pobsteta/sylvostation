# Contrôle par la carte des sols d'INRAE (mission 425), au 1/250 000, à chaque calcul. Rien n'est
# calé dessus : des écarts à aller voir. Licence : docs/referentiels.md.

.COUCHE_SOLS <- "INRAE_CARTE-SOLS:sols_dominants_france_metropolitaine"

soil_map_url <- function(bbox) {
  paste0("https://data.geopf.fr/wfs/ows?SERVICE=WFS&VERSION=2.0.0&REQUEST=GetFeature",
         "&TYPENAMES=", .COUCHE_SOLS, "&SRSNAME=EPSG:2154&BBOX=",
         paste(sprintf("%.0f", bbox[c("xmin", "ymin", "xmax", "ymax")]), collapse = ","),
         ",urn:ogc:def:crs:EPSG::2154&OUTPUTFORMAT=application/json")
}

# Polygones des sols sur l'emprise ; erreur claire si le flux est en panne, vide ou rend une page.
fetch_soil_map <- function(bbox, downloader = utils::download.file) {
  f <- tempfile(fileext = ".geojson")
  on.exit(unlink(f), add = TRUE)
  downloader(soil_map_url(bbox), f, mode = "wb", quiet = TRUE)
  debut <- if (file.exists(f)) trimws(paste(readLines(f, n = 1L, warn = FALSE), collapse = ""))
  if (!length(debut) || !startsWith(debut, "{")) {
    stop("le flux n'a pas rendu de donn\u00e9es (page web ou r\u00e9ponse vide).", call. = FALSE)
  }
  x <- sf::st_read(f, quiet = TRUE)
  manque <- setdiff(c("nom_ucs", "nom_sol_dominant", "pourcent_sol_dominant"), names(x))
  if (!nrow(x)) stop("aucun sol dans l'emprise.", call. = FALSE)
  if (length(manque)) stop("colonnes absentes : ", paste(manque, collapse = ", "), call. = FALSE)
  b <- sf::st_bbox(x)
  if (abs(b[["xmin"]]) <= 180 && abs(b[["ymin"]]) <= 90) {
    x <- sf::st_transform(sf::st_set_crs(x, 4326), 2154)
  } else {
    x <- sf::st_set_crs(x, NA)
    x <- sf::st_set_crs(x, 2154)
  }
  x
}

# Surface et médianes par sol dominant. `couches` : SpatRaster EPSG:2154 (ph, azote, eau, ru_mm) ;
# une cellule compte si une couche au moins y a une valeur (la forêt de la station).
soil_control <- function(couches, sols) {
  assert_crs_2154(couches)
  assert_crs_2154(sols)
  d <- terra::as.data.frame(couches, na.rm = FALSE)
  foret <- rowSums(!is.na(d)) > 0
  for (v in setdiff(c("ph", "azote", "eau", "ru_mm"), names(d))) d[[v]] <- NA_real_
  id <- terra::rasterize(terra::vect(sf::st_sf(i = seq_len(nrow(sols)),
                                               geometry = sf::st_geometry(sols))),
                         terra::rast(couches, nlyrs = 1), field = "i")
  i <- terra::values(id, mat = FALSE)[foret]
  d <- d[foret, , drop = FALSE]
  if (!nrow(d)) stop("aucune cellule de for\u00eat.", call. = FALSE)
  d$ucs <- as.character(sols$nom_ucs)[i]
  d$sol <- as.character(sols$nom_sol_dominant)[i]
  d$pourcent <- as.numeric(sols$pourcent_sol_dominant)[i]
  d$ucs[is.na(i)] <- "hors carte"
  d$sol[is.na(i)] <- "hors carte"
  ha <- prod(terra::res(couches)) / 1e4
  med <- function(x) if (all(is.na(x))) NA_real_ else stats::median(x, na.rm = TRUE)
  par_sol <- lapply(split(d, d$sol), function(g) {
    moins <- mean(!is.na(g$pourcent) & g$pourcent < 50)
    data.frame(sol_dominant = g$sol[1], surface_ha = nrow(g) * ha, part_foret = nrow(g) / nrow(d),
               ph = med(g$ph), azote = med(g$azote), eau = med(g$eau), ru_mm = med(g$ru_mm),
               part_unite_sous_moitie = moins, signale = moins > 0)
  })
  par_ucs <- lapply(split(d, paste(d$ucs, d$sol, d$pourcent)), function(g) {
    data.frame(nom_ucs = g$ucs[1], sol_dominant = g$sol[1], pourcent_sol_dominant = g$pourcent[1],
               surface_ha = nrow(g) * ha, part_foret = nrow(g) / nrow(d),
               minoritaire = isTRUE(g$pourcent[1] < 50))
  })
  tri <- function(l) {
    x <- do.call(rbind, unname(l))
    x <- x[order(-x$surface_ha), ]
    rownames(x) <- NULL
    x
  }
  unites <- tri(par_ucs)
  sur_carte <- unites$part_foret[unites$nom_ucs != "hors carte"]
  list(sols = tri(par_sol), unites = unites,
       part_plus_grande_unite = if (length(sur_carte)) max(sur_carte) else NA_real_)
}

#' Contrôle par la carte des sols d'INRAE
#'
#' Écrit controle_sols.csv (et controle_sols_unites.csv). Ne lève jamais d'erreur sur le flux : la
#' station est rendue, et le statut dit « indisponible » avec la raison.
#'
#' @param couches `SpatRaster` (`ph`, `azote`, `eau`, `ru_mm`).
#' @param bbox Emprise Lambert-93.
#' @param dossier Dossier de sortie.
#' @param offline Calcul hors ligne.
#' @param downloader Fonction de téléchargement (tests).
#' @return Chemins écrits.
#' @keywords internal
#' @export
write_soil_control <- function(couches, bbox, dossier, offline = FALSE,
                               downloader = utils::download.file) {
  dir.create(dossier, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dossier, c("controle_sols.csv", "controle_sols_unites.csv"))
  unlink(f)
  ecrire <- function(x, chemin) utils::write.table(x, chemin, sep = ";", row.names = FALSE,
                                                   qmethod = "double", fileEncoding = "UTF-8")
  k <- tryCatch({
    if (offline) stop("calcul hors ligne.", call. = FALSE)
    soil_control(couches, fetch_soil_map(bbox, downloader))
  }, error = function(e) e)
  if (inherits(k, "condition")) {
    ecrire(data.frame(statut = "indisponible", message = conditionMessage(k)), f[1])
    return(f[1])
  }
  ecrire(cbind(statut = "ok", k$sols), f[1])
  ecrire(cbind(k$unites, part_plus_grande_unite = k$part_plus_grande_unite), f[2])
  f
}
