# Emprise par commune (mission 043).
# Source du contour : Admin Express (IGN), couche WFS ADMINEXPRESS-COG.LATEST:commune de
# la Geoplateforme (docs/referentiels.md, section 42). La SER n'est jamais saisie : elle est
# deduite du contour par recouvrement avec la couche des SER de l'IGN (section 1).

.COMMUNE_WFS_URL <- "https://data.geopf.fr/wfs/ows"
.COMMUNE_WFS_LAYER <- "ADMINEXPRESS-COG.LATEST:commune"
# Tampon par defaut autour du contour de la commune (m) : PROVISOIRE, sans source, a verifier
# (choix du dev, mission 043). Seule definition : config.R et real_extent() la lisent ici.
.COMMUNE_TAMPON_DEFAUT_M <- 1000

# Code INSEE : 5 caracteres, chiffres ou 2A / 2B pour la Corse.
.est_insee <- function(x) {
  is.character(x) && length(x) == 1L && !is.na(x) && grepl("^([0-9]{5}|2[AB][0-9]{3})$", x)
}

# Normalise un objet lu (GeoJSON, GeoPackage) en un sf de colonnes `insee`, `nom`,
# `population`, `surface_cadastrale_ha`, en EPSG:2154.
.normaliser_commune <- function(x, insee) {
  if (!all(c("code_insee", "nom_officiel") %in% names(x))) {
    stop("Champs `code_insee` et `nom_officiel` attendus dans la couche des communes.",
         call. = FALSE)
  }
  x <- x[as.character(x$code_insee) == insee, ]
  if (!nrow(x)) {
    stop("Commune ", insee, " absente de la couche des communes.", call. = FALSE)
  }
  if (nrow(x) > 1L) {
    stop("Commune ", insee, " pr\u00e9sente ", nrow(x), " fois dans la couche.", call. = FALSE)
  }
  if (is.na(sf::st_crs(x))) {
    # GeoJSON de la Geoplateforme : metres (EPSG:2154 demande) ou degres
    b <- sf::st_bbox(x)
    if (all(abs(b) <= 180)) sf::st_crs(x) <- 4326 else sf::st_crs(x) <- 2154
  }
  if (sf::st_crs(x) != sf::st_crs(2154)) x <- sf::st_transform(x, 2154)
  g <- sf::st_union(sf::st_make_valid(sf::st_geometry(x)))
  num <- function(k) if (k %in% names(x)) as.numeric(x[[k]][1]) else NA_real_
  out <- sf::st_sf(
    insee = insee, nom = as.character(x$nom_officiel[1]),
    population = num("population"),
    surface_cadastrale_ha = num("superficie_cadastrale"),
    geometry = sf::st_sfc(g[[1]], crs = 2154))
  assert_crs_2154(out)
  out
}

#' Contour d'une commune (Admin Express)
#'
#' Lit le contour de la commune de code INSEE `insee` dans la couche
#' `ADMINEXPRESS-COG.LATEST:commune` de la Géoplateforme (WFS, `CQL_FILTER` sur
#' `code_insee`, sortie en EPSG:2154 ; voir `docs/referentiels.md`, § 42). Le code INSEE
#' n'est jamais déduit du nom : il est vérifié dans la source (le champ `code_insee` de
#' l'entité renvoyée doit être le code demandé, sinon la fonction s'arrête). Le
#' téléchargement est gardé dans `data_dir` et réutilisé.
#'
#' @param insee Code INSEE à cinq caractères (par exemple `"21200"` ; `"2A004"` en Corse).
#' @param source `"wfs"` (réseau, avec cache dans `data_dir`) ou `"file"` (lit `path`, pour
#'   les tests et le mode hors ligne).
#' @param path Fichier (GeoPackage, GeoJSON) de la couche des communes si
#'   `source = "file"`.
#' @param data_dir Dossier de cache du téléchargement.
#' @return Un `sf` d'une ligne (`insee`, `nom`, `population`, `surface_cadastrale_ha`,
#'   contour **sans tampon**) en EPSG:2154.
#' @examples
#' f <- system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
#' if (nzchar(f)) get_commune("21200", source = "file", path = f)$nom
#' @export
get_commune <- function(insee, source = c("wfs", "file"), path = NULL, data_dir = "data") {
  source <- match.arg(source)
  if (!.est_insee(insee)) {
    stop("`insee` doit \u00eatre un code INSEE \u00e0 cinq caract\u00e8res (texte), par exemple \"21200\".",
         call. = FALSE)
  }
  if (source == "file") {
    if (is.null(path)) stop("`path` est obligatoire avec source = \"file\".", call. = FALSE)
    if (!file.exists(path)) stop("Fichier des communes introuvable : ", path, call. = FALSE)
    return(.normaliser_commune(sf::st_read(path, quiet = TRUE), insee))
  }
  dest <- file.path(data_dir, sprintf("commune_%s.json", insee))
  if (!file.exists(dest) || file.size(dest) == 0) {
    dir.create(data_dir, recursive = TRUE, showWarnings = FALSE)
    q <- c(SERVICE = "WFS", VERSION = "2.0.0", REQUEST = "GetFeature",
           TYPENAMES = .COMMUNE_WFS_LAYER, SRSNAME = "EPSG:2154",
           OUTPUTFORMAT = "application/json",
           CQL_FILTER = sprintf("code_insee='%s'", insee))
    url <- paste0(.COMMUNE_WFS_URL, "?",
                  paste0(names(q), "=", vapply(q, utils::URLencode, "", reserved = TRUE),
                         collapse = "&"))
    tmp <- paste0(dest, ".part")
    .download_retry(url, tmp)
    file.rename(tmp, dest)
  }
  .normaliser_commune(sf::st_read(dest, quiet = TRUE), insee)
}

#' Sylvoécorégion déduite du contour d'une commune
#'
#' Recoupe le contour de la commune avec la couche des SER de l'IGN
#' (`docs/referentiels.md`, § 1) et retient la SER qui couvre la plus grande part du
#' contour. Un contour à cheval sur plusieurs SER est **signalé** (avertissement et
#' `multiple = TRUE`) ; la SER retenue est alors la plus couverte, et la répartition est
#' rendue dans `parts`. La SER n'est jamais saisie à la main.
#'
#' @param commune `sf` de [get_commune()] (contour sans tampon, EPSG:2154).
#' @param min_part Part minimale (0 à 1) du contour pour compter une SER dans le
#'   signalement : en dessous, un recouvrement est un artefact de géométrie. **Valeur
#'   provisoire (1 %), sans source, à vérifier.**
#' @inheritParams get_ser
#' @return Une liste : `code` et `nom` de la SER retenue, `parts` (`data.frame` :
#'   `codeser`, `NomSER`, `surface_ha`, `part`, triée par part décroissante), `hors_ser`
#'   (part du contour hors de toute SER), `multiple` (`TRUE` si au moins deux SER
#'   dépassent `min_part`).
#' @examples
#' f <- system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
#' s <- system.file("extdata", "ser_couchey_extrait.gpkg", package = "sylvostation")
#' if (nzchar(f) && nzchar(s)) {
#'   suppressWarnings(deduce_ser(get_commune("21200", source = "file", path = f),
#'                               source = "file", path = s)$code)
#' }
#' @export
deduce_ser <- function(commune, source = c("download", "file"), path = NULL,
                       data_dir = "data", min_part = 0.01) {
  source <- match.arg(source)
  if (!inherits(commune, "sf") || !nrow(commune)) {
    stop("`commune` doit \u00eatre un `sf` de get_commune().", call. = FALSE)
  }
  assert_crs_2154(commune)
  if (!is.numeric(min_part) || length(min_part) != 1L || is.na(min_part) ||
      min_part < 0 || min_part >= 1) {
    stop("`min_part` doit \u00eatre un nombre dans [0 ; 1[.", call. = FALSE)
  }
  if (source == "file") {
    if (is.null(path)) stop("`path` est obligatoire avec source = \"file\".", call. = FALSE)
  } else {
    path <- .download_once(.SER_URL, data_dir)
  }
  x <- .read_ser_layer(path)
  x <- x[as.character(x$codeser) != "-1", ]
  contour <- sf::st_union(sf::st_make_valid(sf::st_geometry(commune)))
  surf <- as.numeric(sf::st_area(contour))
  if (!is.finite(surf) || surf <= 0) stop("Contour de commune vide.", call. = FALSE)
  sel <- x[lengths(sf::st_intersects(sf::st_geometry(x), contour)) > 0L, ]
  if (!nrow(sel)) {
    stop("Le contour de la commune ne recoupe aucune SER de la couche lue.", call. = FALSE)
  }
  ha <- vapply(seq_along(sel$codeser), function(i) {
    sum(as.numeric(sf::st_area(sf::st_intersection(sf::st_make_valid(sf::st_geometry(sel)[i]), contour)))) / 1e4
  }, numeric(1))
  # une SER peut avoir plusieurs polygones : on somme par code
  parts <- stats::aggregate(list(surface_ha = ha),
                            list(codeser = as.character(sel$codeser),
                                 NomSER = as.character(sel$NomSER)), sum)
  parts$part <- parts$surface_ha / (surf / 1e4)
  parts <- parts[order(-parts$part, parts$codeser), ]
  rownames(parts) <- NULL
  retenu <- parts[1, ]
  multiple <- sum(parts$part >= min_part) >= 2L
  if (multiple) {
    warning(sprintf(
      "Commune %s sur %d SER : %s. SER retenue : %s (la plus couverte).",
      commune$insee[1], sum(parts$part >= min_part),
      paste(sprintf("%s %.1f %%", parts$codeser[parts$part >= min_part],
                    100 * parts$part[parts$part >= min_part]), collapse = ", "),
      retenu$codeser), call. = FALSE)
  }
  list(code = retenu$codeser, nom = retenu$NomSER, parts = parts,
       hors_ser = max(0, 1 - sum(parts$part)), multiple = multiple)
}

#' Contexte d'une commune : contour, SER déduite, emprise
#'
#' Enchaîne [get_commune()] et [deduce_ser()] pour la configuration `emprise: commune`
#' de `config.yml` (clés `commune$insee` et `commune$buffer_m`).
#'
#' @param cfg Configuration de [read_config()] avec `commune`.
#' @param commune_source,commune_path Voir [get_commune()].
#' @param ser_source,ser_path Voir [deduce_ser()].
#' @param data_dir Dossier de cache (par défaut `cfg$cache_dir`).
#' @return Une liste : `insee`, `nom`, `buffer_m`, `ser_code`, `ser_nom`, `parts`,
#'   `multiple`, `hors_ser`.
#' @examples
#' cfg <- list(commune = list(insee = "21200", buffer_m = 1000), cache_dir = tempdir())
#' f <- system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
#' s <- system.file("extdata", "ser_couchey_extrait.gpkg", package = "sylvostation")
#' if (nzchar(f) && nzchar(s)) {
#'   suppressWarnings(commune_context(cfg, "file", f, "file", s)$ser_code)
#' }
#' @export
commune_context <- function(cfg, commune_source = c("wfs", "file"), commune_path = NULL,
                            ser_source = c("download", "file"), ser_path = NULL,
                            data_dir = if (is.null(cfg$cache_dir)) "data/cache" else cfg$cache_dir) {
  commune_source <- match.arg(commune_source)
  ser_source <- match.arg(ser_source)
  if (is.null(cfg$commune) || !.est_insee(cfg$commune$insee)) {
    stop("`commune$insee` (code INSEE \u00e0 cinq caract\u00e8res) est requis dans la configuration.",
         call. = FALSE)
  }
  com <- get_commune(cfg$commune$insee, source = commune_source, path = commune_path,
                     data_dir = data_dir)
  ser <- deduce_ser(com, source = ser_source, path = ser_path, data_dir = data_dir)
  list(insee = com$insee, nom = com$nom, buffer_m = cfg$commune$buffer_m,
       ser_code = ser$code, ser_nom = ser$nom, parts = ser$parts,
       multiple = ser$multiple, hors_ser = ser$hors_ser)
}

#' Emprise d'une commune avec tampon
#'
#' @param commune `sf` de [get_commune()].
#' @param buffer_m Tampon en mètres autour du contour (0 : le contour seul).
#' @return Un `sfc` (polygone) en EPSG:2154.
#' @examples
#' f <- system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
#' if (nzchar(f)) sf::st_bbox(commune_extent(get_commune("21200", source = "file", path = f), 500))
#' @export
commune_extent <- function(commune, buffer_m = 0) {
  if (!is.numeric(buffer_m) || length(buffer_m) != 1L || is.na(buffer_m) || buffer_m < 0) {
    stop("`buffer_m` doit \u00eatre un nombre positif ou nul (m\u00e8tres).", call. = FALSE)
  }
  assert_crs_2154(commune)
  g <- sf::st_union(sf::st_geometry(commune))
  if (buffer_m > 0) g <- sf::st_buffer(g, buffer_m)
  g
}

#' Écrire le résumé de la commune d'une emprise (SER déduite, parts)
#'
#' Écrit `commune.csv` dans `dir` : une ligne par SER qui recoupe le contour de la commune,
#' avec la commune, le code INSEE, le tampon, la part du contour, et la SER retenue. Sert à
#' dire, à côté des sorties, qu'un contour est sur plusieurs SER (le rapport n'en parle pas).
#'
#' @param ctx Résultat de [commune_context()].
#' @param dir Dossier de sortie (créé si besoin).
#' @return Le chemin du fichier écrit.
#' @examples
#' cfg <- list(commune = list(insee = "21200", buffer_m = 1000), cache_dir = tempdir())
#' f <- system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
#' s <- system.file("extdata", "ser_couchey_extrait.gpkg", package = "sylvostation")
#' if (nzchar(f) && nzchar(s)) {
#'   ctx <- suppressWarnings(commune_context(cfg, "file", f, "file", s))
#'   readLines(write_commune_summary(ctx, tempfile("sortie")))[1]
#' }
#' @export
write_commune_summary <- function(ctx, dir) {
  if (!is.list(ctx) || is.null(ctx$parts) || is.null(ctx$insee)) {
    stop("`ctx` doit venir de commune_context().", call. = FALSE)
  }
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  d <- data.frame(insee = ctx$insee, commune = ctx$nom, tampon_m = ctx$buffer_m,
                  ser = ctx$parts$codeser, nom_ser = ctx$parts$NomSER,
                  surface_ha = round(ctx$parts$surface_ha, 1),
                  part_du_contour = round(ctx$parts$part, 4),
                  ser_retenue = ctx$parts$codeser == ctx$ser_code,
                  contour_sur_plusieurs_ser = ctx$multiple, stringsAsFactors = FALSE)
  out <- file.path(dir, "commune.csv")
  utils::write.table(d, out, sep = ";", row.names = FALSE, qmethod = "double", fileEncoding = "UTF-8")
  out
}
