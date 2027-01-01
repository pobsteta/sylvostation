# Contrôle par la carte des sols d'INRAE (mission 425), au 1/250 000, à chaque calcul. Rien n'est
# calé dessus : des écarts à aller voir. Droits : docs/referentiels.md.

.COUCHE_SOLS <- "INRAE_CARTE-SOLS:sols_dominants_france_metropolitaine"
.PAGE_SOLS <- 5000L
.RAISON_SOLS_ETEINT <- paste(
  "contr\u00f4le \u00e9teint par la configuration (`controle_sols: false`) : rien n'est",
  "t\u00e9l\u00e9charg\u00e9.")

soil_map_url <- function(bbox, start = 0L) {
  paste0("https://data.geopf.fr/wfs/ows?SERVICE=WFS&VERSION=2.0.0&REQUEST=GetFeature",
         "&TYPENAMES=", .COUCHE_SOLS, "&SRSNAME=EPSG:2154&BBOX=",
         paste(sprintf("%.0f", bbox[c("xmin", "ymin", "xmax", "ymax")]), collapse = ","),
         ",urn:ogc:def:crs:EPSG::2154&OUTPUTFORMAT=application/json",
         "&COUNT=", .PAGE_SOLS, "&STARTINDEX=", start)
}

# Une page du flux : polygones (Lambert-93) et total annoncé (`numberMatched`, NA s'il manque).
.page_sols <- function(bbox, start, downloader) {
  f <- tempfile(fileext = ".geojson")
  on.exit(unlink(f), add = TRUE)
  downloader(soil_map_url(bbox, start), f, mode = "wb", quiet = TRUE)
  texte <- if (file.exists(f)) paste(readLines(f, warn = FALSE), collapse = "\n") else ""
  if (!startsWith(trimws(texte), "{")) {
    stop("le flux n'a pas rendu de donn\u00e9es (page web ou r\u00e9ponse vide).", call. = FALSE)
  }
  m <- regmatches(texte, regexec('"numberMatched"[[:space:]]*:[[:space:]]*([0-9]+)', texte))[[1]]
  x <- sf::st_read(f, quiet = TRUE)
  if (nrow(x)) {
    b <- sf::st_bbox(x)
    if (abs(b[["xmin"]]) <= 180 && abs(b[["ymin"]]) <= 90) {
      x <- sf::st_transform(sf::st_set_crs(x, 4326), 2154)
    } else {
      x <- sf::st_set_crs(sf::st_set_crs(x, NA), 2154)
    }
  }
  list(x = x, total = if (length(m)) as.numeric(m[2]) else NA_real_)
}

.incomplet <- function(raison) {
  stop(structure(class = c("sylvostation_incomplet", "error", "condition"),
                 list(message = paste("r\u00e9ponse du flux incompl\u00e8te :", raison), call = NULL)))
}

# Polygones des sols sur l'emprise, lus par pages (le serveur plafonne à 5 000 objets). Erreur claire
# si le flux est en panne, vide ou rend une page web ; « incomplet » si la suite ne se lit pas.
# `attente` (s) borne l'ensemble des pages : chaque page n'a que le temps restant.
fetch_soil_map <- function(bbox, downloader = utils::download.file, attente = 60) {
  old <- options(timeout = getOption("timeout"))
  on.exit(options(old), add = TRUE)
  fin <- Sys.time() + attente
  page <- function(start) {
    reste <- as.numeric(difftime(fin, Sys.time(), units = "secs"))
    if (reste <= 0) stop("le serveur des sols n'a pas r\u00e9pondu \u00e0 temps.", call. = FALSE)
    options(timeout = max(1, ceiling(reste)))
    .page_sols(bbox, start, downloader)
  }
  p <- page(0L)
  if (!nrow(p$x)) stop("aucun sol dans l'emprise.", call. = FALSE)
  total <- p$total
  x <- p$x
  dernier <- nrow(x)
  while (if (is.na(total)) dernier >= .PAGE_SOLS else nrow(x) < total) {
    p <- tryCatch(page(nrow(x)),
                  error = function(e) .incomplet(conditionMessage(e)))
    dernier <- nrow(p$x)
    if (!dernier) {
      if (is.na(total)) break
      .incomplet("page vide avant la fin.")
    }
    if (any(sf::st_as_text(sf::st_geometry(p$x)) %in% sf::st_as_text(sf::st_geometry(x)))) {
      .incomplet("page r\u00e9p\u00e9t\u00e9e par le serveur.")
    }
    x <- rbind(x, p$x)
  }
  manque <- setdiff(c("nom_ucs", "nom_sol_dominant", "pourcent_sol_dominant"), names(x))
  if (length(manque)) stop("colonnes absentes : ", paste(manque, collapse = ", "), call. = FALSE)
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
#' Écrit controle_sols.csv (et controle_sols_unites.csv). **Allumé par défaut** : la carte (INRAE,
#' GIS Sol) est utilisée par décision du responsable du projet (2027-01-01) ; la fiche du producteur
#' n'indique pas de licence (`docs/referentiels.md`). Attente du serveur : une minute au total. Ne lève jamais d'erreur sur le flux : la
#' station est rendue, et le statut dit « desactive », « indisponible » ou « incomplet » avec la
#' raison. Colonnes par sol : `surface_ha`, `part_foret`, `ph` (indice de pH donné par les plantes,
#' pas un pH mesuré, sans unité), `azote` (indice des plantes, sans unité), `eau` (`hydric`),
#' `ru_mm`, `part_unite_sous_moitie`, `signale`.
#'
#' @param couches `SpatRaster` (`ph` : indice de pH donné par les plantes, pas un pH mesuré ;
#'   `azote`, `eau`, `ru_mm`).
#' @param bbox Emprise Lambert-93.
#' @param dossier Dossier de sortie.
#' @param offline Calcul hors ligne.
#' @param downloader Fonction de téléchargement (tests).
#' @param actif Réglage `controle_sols` de la configuration ; `FALSE` : rien n'est téléchargé.
#' @return Chemins écrits.
#' @keywords internal
#' @export
write_soil_control <- function(couches, bbox, dossier, offline = FALSE,
                               downloader = utils::download.file, actif = TRUE) {
  dir.create(dossier, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dossier, c("controle_sols.csv", "controle_sols_unites.csv"))
  unlink(f)
  ecrire <- function(x, chemin) utils::write.table(x, chemin, sep = ";", row.names = FALSE,
                                                   qmethod = "double", fileEncoding = "UTF-8")
  if (!isTRUE(actif)) {
    ecrire(data.frame(statut = "desactive", message = .RAISON_SOLS_ETEINT), f[1])
    return(f[1])
  }
  k <- tryCatch({
    if (offline) stop("calcul hors ligne.", call. = FALSE)
    soil_control(couches, fetch_soil_map(bbox, downloader))
  }, error = function(e) e)
  if (inherits(k, "condition")) {
    statut <- if (inherits(k, "sylvostation_incomplet")) "incomplet" else "indisponible"
    ecrire(data.frame(statut = statut, message = conditionMessage(k)), f[1])
    return(f[1])
  }
  ecrire(cbind(statut = "ok", k$sols), f[1])
  ecrire(cbind(k$unites, part_plus_grande_unite = k$part_plus_grande_unite), f[2])
  f
}
