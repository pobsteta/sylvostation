# Stations azonales (mission 055) : alluviales, tourbeuses, forets humides, eboulis.
# Regle validee par Pascal le 2026-11-22 (journal) ; sources et mesures : docs/referentiels.md, par. 43.
# Couches : BD Charm-50 (polygones geologiques, BRGM) et ZDH CIGAL (zones a dominante humide,
# DDT 68, Licence Ouverte 2.0). Ce sont des POLYGONES cartographies, pas des placettes IFN : les
# croiser avec la carte est permis (regle des 700 m, CLAUDE.md).

# Notations BD Charm-50 du fond de vallee actif (alluvions recentes a actuelles), relues dans les
# DBF des 7 departements de la GRECO D (referentiels, par. 43.2). D11 : `Fy-zV`, `Fz3V` seules.
# `Fy-z1R`, `Fz2R/FyR` (basses terrasses rhenanes recouvertes de limons) et `FzOE` ne sont pas dans cette
# liste : elles sont en plaine rhenane, hors de D11 et de la GRECO D, et restent annotees
# `terrasse_cone`. A trancher quand une SER rhenane sera traitee (decision de l'orchestrateur, 055).
.AZONAL_ALLUVIALE <- c("Fy-zV", "Fz3V", "Fz2V/Fy", "Fz3R", "Fz", "FzI", "Fy-zI")
# Notations de tourbe (088 `Tz`, `Tx-y` ; 070 et 090 `T` ; 057 `Tz`, referentiels par. 43.3).
.AZONAL_TOURBE <- c("Tz", "T", "Tx-y")

#' Familles azonales : classes de la carte et annotations
#'
#' Table de la regle azonale (decisions de Pascal, journal du 2026-11-22). Deux familles sont
#' des **classes** qui prennent le pas sur le type de la cellule (`alluviale`, `tourbeuse`) ;
#' trois sont des **annotations** : le type est garde, un motif (hachures) le signale
#' (`terrasse_cone`, `foret_humide`, `eboulis`).
#'
#' @return Un `data.frame` : `code`, `role` (`classe` ou `annotation`), `bit` (valeur de
#'   l'annotation dans la couche des annotations, `NA` pour une classe), `libelle`, `motif`
#'   (trame de l'annotation sur la carte), `source`.
#' @examples
#' azonal_families()[, c("code", "role", "bit")]
#' @export
azonal_families <- function() {
  data.frame(
    code = c("alluviale", "tourbeuse", "terrasse_cone", "foret_humide", "eboulis"),
    role = c("classe", "classe", "annotation", "annotation", "annotation"),
    bit = c(NA, NA, 1L, 2L, 4L),
    libelle = c("alluviale (fond de vall\u00e9e actif)", "tourbeuse",
                "terrasse ou c\u00f4ne alluvial", "for\u00eat humide",
                "\u00e9boulis, non confirm\u00e9 par le LiDAR"),
    motif = c("couleur propre (classe)", "couleur propre (classe)",
              "hachures obliques montantes", "hachures obliques descendantes",
              "hachures horizontales"),
    source = c("BD Charm-50 (BRGM) : alluvions r\u00e9centes \u00e0 actuelles, fond de vall\u00e9e",
               "BD Charm-50 (BRGM) : tourbes ; ZDH CIGAL classe 3.1",
               "BD Charm-50 (BRGM) : autres alluvions F* (basses terrasses, c\u00f4nes, fluvio-glaciaire)",
               "ZDH CIGAL (DDT 68) classe 1.1, hors alluvions F*",
               "BD Charm-50 (BRGM) : \u00e9boulis E"),
    stringsAsFactors = FALSE)
}

#' Famille azonale de chaque formation de la BD Charm-50
#'
#' Lit la notation et la description de chaque formation ([read_geology()]) :
#' - `tourbeuse` : `Tz`, `T`, `Tx-y` ;
#' - `alluviale` : notations du fond actif (`Fy-zV`, `Fz3V` en D11 ; ailleurs `Fz`, `Fz3R`,
#'   `FzI`, `Fy-zI`, `Fz2V/Fy`, relues dans les DBF) ;
#' - `terrasse_cone` : les autres alluvions `F*` (basses terrasses, cônes, fluvio-glaciaire) ;
#' - `eboulis` : `E` dont la description commence par « éboulis » et ne cite pas de
#'   colluvions (en 054 et 057, `E` mêle éboulis et colluvions : non retenu).
#' Les autres formations (`Cp`, `CFz`, `E-GP`, moraines...) ne sont pas azonales.
#'
#' @param geol `sf` de [read_geology()] (colonnes `NOTATION`, `DESCR`).
#' @return Un vecteur caractère (une valeur par formation, `NA` si non azonale).
#' @examples
#' g <- read_geology(system.file("extdata", "bdcharm50_emprise_test.gpkg", package = "sylvostation"))
#' table(classify_azonal_geology(g), useNA = "ifany")
#' @export
classify_azonal_geology <- function(geol) {
  if (!is.data.frame(geol) || !all(c("NOTATION", "DESCR") %in% names(geol))) {
    stop("`geol` doit avoir les colonnes NOTATION et DESCR.", call. = FALSE)
  }
  not <- trimws(as.character(geol$NOTATION))
  des <- .norm_texte(geol$DESCR)
  fam <- rep(NA_character_, length(not))
  fam[not %in% .AZONAL_TOURBE] <- "tourbeuse"
  fam[not %in% .AZONAL_ALLUVIALE] <- "alluviale"
  fam[is.na(fam) & grepl("^F", not)] <- "terrasse_cone"
  fam[not == "E" & grepl("^eboulis", des) & !grepl("colluvion", des)] <- "eboulis"
  fam
}

.ZDH_WFS <- paste0("https://ogc.geo-ide.developpement-durable.gouv.fr/wxs?map=/opt/data/stack/",
                   "mapfiles/1.4/org_38078/8a70cc31-d121-42fd-ade3-40804142879e.internet.map")
.ZDH_LAYER <- "ms:L_CIGAL_ZDH_068"

#' Zones à dominante humide (ZDH CIGAL) sur une emprise
#'
#' Lit la couche `ms:L_CIGAL_ZDH_068` (DDT 68 / CIGAL, Licence Ouverte 2.0, 1/10 000, images de
#' 2001 à 2008 ; docs/referentiels.md, par. 43.3) par le WFS 2.0.0 (sortie GML seule,
#' pagination `STARTINDEX`, `BBOX` en `urn:ogc:def:crs:EPSG::2154`, x = est, y = nord), ou dans un
#' fichier. Seules les classes utiles à la règle azonale sont gardées : `1.1` (forêts et fourrés
#' humides) et `3.1` (tourbières à sphaignes). La couche ne couvre que l'Alsace et les parcs des
#' Vosges du Nord et des Ballons des Vosges (couverture du 067 et de D12 : à vérifier).
#'
#' @param emprise `sf`/`sfc`, `bbox` ou `c(xmin, ymin, xmax, ymax)` en EPSG:2154.
#' @param source `"wfs"` (réseau) ou `"file"` (lit `path`, par exemple l'extrait de `inst/extdata`).
#' @param path Fichier (GeoPackage, GML...) si `source = "file"`.
#' @param classes Classes `CODE_CLASS` gardées.
#' @param taille_page Nombre d'objets par page du WFS.
#' @param cache_dir Dossier de cache (`data/cache/zdh`) : la couche lue par le WFS y est écrite ; si le
#'   WFS échoue, elle est relue ici avec un avertissement. `NULL` : pas de cache.
#' @return Un `sf` (EPSG:2154) : `ID`, `CODE_CLASS`, `CLASS_N3`, `SURF` (m²), géométrie ; vide si
#'   rien ne recoupe l'emprise, avec alors l'attribut `hors_couverture = TRUE` (hors Alsace).
#' @examples
#' z <- get_zdh(c(xmin = 1007000, ymin = 6790000, xmax = 1022000, ymax = 6805000), source = "file",
#'              path = system.file("extdata", "zdh_cigal_emprise_test.gpkg", package = "sylvostation"))
#' table(z$CODE_CLASS)
#' @export
get_zdh <- function(emprise, source = c("wfs", "file"), path = NULL, classes = c("1.1", "3.1"),
                    taille_page = 500L, cache_dir = NULL) {
  source <- match.arg(source)
  b <- .as_bbox(emprise)
  if (source == "file") {
    if (is.null(path) || !file.exists(path)) stop("`path` doit \u00eatre un fichier existant.", call. = FALSE)
    z <- sf::st_read(path, quiet = TRUE)
    if (is.na(sf::st_crs(z))) sf::st_crs(z) <- 2154
    z <- sf::st_transform(z, 2154)
    # l'emprise est appliquee aussi au fichier : seuls les polygones qui la recoupent sont gardes
    z <- z[lengths(sf::st_intersects(z, sf::st_as_sfc(b))) > 0, ]
  } else {
    cache <- if (is.null(cache_dir)) NULL else file.path(cache_dir, sprintf(
      "zdh_cigal_%s.gpkg", paste(round(c(b[["xmin"]], b[["ymin"]], b[["xmax"]], b[["ymax"]])), collapse = "_")))
    z <- tryCatch(.fetch_zdh_wfs(b, taille_page), error = function(e) {
      if (!is.null(cache) && file.exists(cache)) {
        warning("ZDH CIGAL : WFS indisponible (", conditionMessage(e), ") ; relecture du cache ", cache,
                call. = FALSE)
        return(sf::st_read(cache, quiet = TRUE))
      }
      stop(e)
    })
    # copie dans data/cache/ de ce que le WFS vient de donner (une couche vide n'est pas ecrite)
    if (!is.null(cache) && NROW(z) && !file.exists(cache)) {
      dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
      sf::st_write(z, cache, delete_dsn = TRUE, quiet = TRUE)
    }
  }
  # couche vide sur l'emprise (tous codes) : hors couverture (Alsace et deux parcs seulement)
  hors <- !NROW(z)
  if (hors) {
    out <- .zdh_vide()
  } else {
    if (is.na(sf::st_crs(z))) sf::st_crs(z) <- 2154
    z <- sf::st_transform(z, 2154)
    if (!"CODE_CLASS" %in% names(z)) stop("Colonne CODE_CLASS absente de la ZDH.", call. = FALSE)
    z <- z[z$CODE_CLASS %in% classes, intersect(c("ID", "CODE_CLASS", "CLASS_N3", "SURF"), names(z))]
    z <- sf::st_make_valid(z)
    out <- z[!duplicated(sf::st_drop_geometry(z)[, intersect(c("ID", "CODE_CLASS"), names(z)), drop = FALSE]), ]
  }
  attr(out, "hors_couverture") <- hors
  out
}

# Lit les pages du WFS (toutes classes) ; `sf` vide si rien ne recoupe l'emprise.
.fetch_zdh_wfs <- function(b, taille_page) {
  pages <- list()
  debut <- 0L
  repeat {
    q <- c(SERVICE = "WFS", VERSION = "2.0.0", REQUEST = "GetFeature", TYPENAMES = .ZDH_LAYER,
           COUNT = taille_page, STARTINDEX = debut, SORTBY = "ID",
           BBOX = sprintf("%s,%s,%s,%s,urn:ogc:def:crs:EPSG::2154", b[["xmin"]], b[["ymin"]],
                          b[["xmax"]], b[["ymax"]]))
    url <- paste0(.ZDH_WFS, "&", paste0(names(q), "=", vapply(q, utils::URLencode, "", reserved = TRUE),
                                        collapse = "&"))
    tmp <- tempfile(fileext = ".gml")
    .download_retry(url, tmp)  # reprise sur incident reseau (mission 026)
    p <- .read_gml_surfaces(tmp)
    unlink(tmp)
    if (!nrow(p)) break
    pages[[length(pages) + 1L]] <- p
    if (nrow(p) < taille_page) break
    debut <- debut + taille_page
  }
  if (!length(pages)) return(.zdh_vide())
  do.call(rbind, pages)
}

# Le GML du WFS donne des MULTISURFACE, que GEOS ne lit pas (« Unknown WKB type 12 ») : GDAL les
# convertit en MULTIPOLYGON par un shapefile temporaire (releve du 2026-11-22, mission 055).
.read_gml_surfaces <- function(path) {
  d <- tempfile("zdh_gml")
  dir.create(d)
  on.exit(unlink(d, recursive = TRUE), add = TRUE)
  out <- file.path(d, "zdh.shp")
  sf::gdal_utils("vectortranslate", path, out, options = c("-nlt", "MULTIPOLYGON"), quiet = TRUE)
  x <- sf::st_read(out, quiet = TRUE)
  if (is.na(sf::st_crs(x))) sf::st_crs(x) <- 2154
  x
}

.zdh_vide <- function() {
  sf::st_sf(ID = character(), CODE_CLASS = character(), CLASS_N3 = character(), SURF = numeric(),
            geometry = sf::st_sfc(crs = 2154))
}

#' Masques azonaux sur la grille
#'
#' Rasterise sur la grille (cellule retenue si son centre est dans le polygone) les cinq familles
#' de [azonal_families()] : `alluviale` (BD Charm, fond actif), `tourbeuse` (BD Charm `Tz`, `T`,
#' `Tx-y` **ou** ZDH 3.1), `terrasse_cone` (autres alluvions `F*`), `foret_humide` (ZDH 1.1 hors
#' toute alluvion `F*`) et `eboulis`. Les masques sont indépendants : la priorité entre eux est
#' celle d'[apply_azonal()].
#'
#' @param geol `sf` de [read_geology()] (EPSG:2154).
#' @param zdh `sf` de [get_zdh()] (EPSG:2154) ou `NULL` (ZDH absente : ni forêt humide ni tourbe ZDH).
#' @param template `SpatRaster` modèle (EPSG:2154), la grille de la carte.
#' @return Un `SpatRaster` à 5 couches 0/1 (`alluviale`, `tourbeuse`, `terrasse_cone`,
#'   `foret_humide`, `eboulis`), sur `template`.
#' @examples
#' g <- read_geology(system.file("extdata", "bdcharm50_emprise_test.gpkg", package = "sylvostation"))
#' tpl <- terra::rast(xmin = 1007000, xmax = 1022000, ymin = 6790000, ymax = 6805000,
#'                    resolution = 100, crs = "EPSG:2154")
#' terra::global(azonal_layers(g, NULL, tpl), "sum")
#' @export
azonal_layers <- function(geol, zdh = NULL, template) {
  if (!inherits(template, "SpatRaster")) stop("`template` doit \u00eatre un SpatRaster.", call. = FALSE)
  assert_crs_2154(template)
  assert_crs_2154(geol)
  if (!is.null(zdh)) assert_crs_2154(zdh)
  fam <- classify_azonal_geology(geol)
  tpl <- terra::rast(template, nlyrs = 1)
  terra::values(tpl) <- 0
  masque <- function(x) {
    if (is.null(x) || !NROW(x)) return(tpl)
    m <- terra::rasterize(terra::vect(sf::st_geometry(x)), tpl, field = 1, touches = FALSE,
                          background = 0)
    m
  }
  allu <- masque(geol[which(fam == "alluviale"), ])
  tour <- masque(geol[which(fam == "tourbeuse"), ])
  terr <- masque(geol[which(fam == "terrasse_cone"), ])
  ebou <- masque(geol[which(fam == "eboulis"), ])
  z_h <- if (is.null(zdh)) NULL else zdh[zdh$CODE_CLASS %in% "1.1", ]
  z_t <- if (is.null(zdh)) NULL else zdh[zdh$CODE_CLASS %in% "3.1", ]
  tour <- terra::ifel(tour + masque(z_t) > 0, 1, 0)
  # forêt humide : hors alluvions F* (alluviale ou terrasse/cône ; règle de Pascal)
  fh <- terra::ifel(masque(z_h) > 0 & allu + terr == 0, 1, 0)
  r <- c(allu, tour, terr, fh, ebou)
  names(r) <- c("alluviale", "tourbeuse", "terrasse_cone", "foret_humide", "eboulis")
  r
}

#' Appliquer la règle azonale à la carte des types
#'
#' Priorité (règle de Pascal, journal du 2026-11-22), cellule par cellule et **seulement sous
#' forêt** (cellules non vides de `type_map`) : (1) `tourbeuse` prend le pas ; (2) `alluviale`
#' prend le pas sur le type ; (3) sinon le type est gardé et reçoit des **annotations**
#' (`terrasse_cone`, `foret_humide`, `eboulis`, qui peuvent se cumuler). Une classe n'entre dans la
#' légende que si une couche en contient sous forêt (la tourbe est vide en D11 : le rapport le
#' dit). Les modèles, gradients, seuils et fusions des types zonaux ne changent pas : les cellules
#' azonales sont retirées du type, pas les seuils.
#'
#' @param type_map Liste de [type_raster()] (`raster`, `legend`).
#' @param layers `SpatRaster` d'[azonal_layers()] sur la même grille.
#' @param type_legend Légende des types ([real_type_legend()], `id`, `type`, `azonal`...) ; à
#'   défaut `type_map$legend` avec `azonal = FALSE`.
#' @return Une liste : `raster` (codes de types, plus un code par classe azonale présente),
#'   `legend` (la légende + les classes azonales, `azonal = TRUE`, colonne `annotation`), `annotation`
#'   (`SpatRaster` entier : 0 = aucune, sinon somme des `bit` de [azonal_families()] ; `NA` hors
#'   forêt) et `surfaces` (une ligne par famille : surface dans l'emprise et sous forêt).
#' @examples
#' tpl <- terra::rast(nrows = 2, ncols = 2, xmin = 1007000, xmax = 1007040, ymin = 6790000,
#'                    ymax = 6790040, crs = "EPSG:2154", vals = 1)
#' tm <- type_raster(tpl, 1:4, c("a", "a", "b", "b"))
#' ly <- c(tpl * 0, tpl * 0, tpl * 0, tpl * 0, tpl * 0)
#' names(ly) <- azonal_families()$code
#' ly[["alluviale"]][1] <- 1
#' apply_azonal(tm, ly)$legend
#' @export
apply_azonal <- function(type_map, layers, type_legend = NULL) {
  if (!is.list(type_map) || !all(c("raster", "legend") %in% names(type_map))) {
    stop("`type_map` doit venir de type_raster().", call. = FALSE)
  }
  fam <- azonal_families()
  if (!inherits(layers, "SpatRaster") || !all(fam$code %in% names(layers))) {
    stop("`layers` doit venir de azonal_layers().", call. = FALSE)
  }
  r <- type_map$raster
  assert_crs_2154(r)
  assert_crs_2154(layers)
  if (!isTRUE(terra::compareGeom(r, layers, stopOnError = FALSE))) {
    stop("`layers` doit \u00eatre sur la m\u00eame grille que `type_map`.", call. = FALSE)
  }
  leg <- if (is.null(type_legend)) {
    transform(type_map$legend, azonal = FALSE)
  } else type_legend
  v <- terra::values(r, mat = FALSE)
  sous_foret <- !is.na(v)
  m <- function(code) terra::values(layers[[code]], mat = FALSE) %in% 1 & sous_foret
  tour <- m("tourbeuse")
  allu <- m("alluviale") & !tour
  ann <- rep(NA_integer_, length(v))
  ann[sous_foret] <- 0L
  zonal <- sous_foret & !tour & !allu
  for (k in which(fam$role == "annotation")) {
    sel <- m(fam$code[k]) & zonal
    ann[sel] <- ann[sel] + fam$bit[k]
  }
  surf <- function(masque) {
    c(emprise_ha = sum(terra::values(layers[[masque]], mat = FALSE) %in% 1, na.rm = TRUE),
      foret_ha = sum(m(masque)))
  }
  cell_ha <- prod(terra::res(r)) / 1e4
  s <- do.call(rbind, lapply(fam$code, surf)) * cell_ha
  surfaces <- data.frame(code = fam$code, role = fam$role, libelle = fam$libelle,
                         surface_emprise_ha = s[, 1], surface_foret_ha = s[, 2],
                         stringsAsFactors = FALSE)
  # surface effectivement retiree du type / annotee (apres priorite)
  surfaces$surface_appliquee_ha <- c(sum(allu), sum(tour),
                                     vapply(fam$bit[3:5], function(b) sum(bitwAnd(ann[sous_foret], b) > 0), 0)) * cell_ha
  surfaces$part_foret_pct <- 100 * surfaces$surface_appliquee_ha / (sum(sous_foret) * cell_ha)
  surfaces$source <- fam$source
  surfaces$motif <- fam$motif
  surfaces$active <- c(any(allu), any(tour), rep(NA, 3))
  # nouveaux codes : ordre alphabetique des classes presentes, apres les types
  nouveaux <- c(if (any(allu)) "alluviale", if (any(tour)) "tourbeuse")
  nouveaux <- sort(nouveaux)
  id0 <- if (nrow(leg)) max(leg$id) else 0L
  ids <- stats::setNames(id0 + seq_along(nouveaux), nouveaux)
  v[allu] <- if (any(allu)) ids[["alluviale"]] else v[allu]
  v[tour] <- if (any(tour)) ids[["tourbeuse"]] else v[tour]
  out <- terra::rast(r, nlyrs = 1)
  terra::values(out) <- v
  names(out) <- names(r)
  a <- terra::rast(r, nlyrs = 1)
  terra::values(a) <- ann
  names(a) <- "annotation"
  if (length(nouveaux)) {
    for (cl in setdiff(c("libelle_court", "libelle_long", "libelle_statut"), names(leg))) leg[[cl]] <- NA_character_
    add <- data.frame(id = unname(ids), type = nouveaux, azonal = TRUE, stringsAsFactors = FALSE)
    for (cl in setdiff(names(leg), names(add))) add[[cl]] <- NA
    lib <- c(alluviale = "alluviale (fond de vall\u00e9e actif, BD Charm-50)",
             tourbeuse = "tourbeuse (BD Charm-50, ZDH 3.1)")
    add$libelle_court <- paste0(nouveaux, " \u00b7 azonal")
    add$libelle_long <- paste0(lib[nouveaux], " \u00b7 station azonale, prend le pas sur le type des gradients")
    add$libelle_statut <- "r\u00e8gle azonale du 2026-11-22 ; polygones 1/50 000 (BD Charm-50) et 1/10 000 (ZDH)"
    leg$annotation <- NA_character_
    add$annotation <- lib[nouveaux]
    leg <- rbind(leg, add[, names(leg)])
    rownames(leg) <- NULL
  } else if (!"annotation" %in% names(leg)) {
    leg$annotation <- NA_character_
  }
  list(raster = out, legend = leg, annotation = a, surfaces = surfaces)
}

#' Lignes de la clé de terrain pour les stations azonales
#'
#' La clé de détermination ([build_key()]) ne couvre que les types zonaux : les stations azonales
#' viennent des couches cartographiées, pas des observables de l'IFN. Ces lignes l'écrivent dans la
#' clé, avec les surfaces, et disent ce qu'il faut confirmer sur le terrain.
#'
#' @param surfaces Table `surfaces` d'[apply_azonal()].
#' @return Un vecteur de lignes de texte.
#' @examples
#' azonal_key_lines(data.frame(code = azonal_families()$code, surface_appliquee_ha = c(10, 0, 5, 3, 2)))
#' @export
azonal_key_lines <- function(surfaces) {
  fam <- azonal_families()
  if (!is.data.frame(surfaces) || !all(c("code", "surface_appliquee_ha") %in% names(surfaces))) {
    stop("`surfaces` doit venir d'apply_azonal().", call. = FALSE)
  }
  ha <- surfaces$surface_appliquee_ha[match(fam$code, surfaces$code)]
  f <- function(x) format(round(x, 1), decimal.mark = ",", trim = TRUE)
  txt <- paste0("  ", fam$libelle, " : ", fam$source, " ; ", f(ha), " ha sous for\u00eat")
  c("", "Stations azonales (hors cl\u00e9 : lues sur la carte, \u00e0 confirmer sur le terrain) :",
    "  Les classes alluviale et tourbeuse remplacent le type des gradients ; les autres familles le gardent et l'annotent.",
    paste0(txt, ifelse(fam$role == "classe", " (classe)", paste0(" (annotation : ", fam$motif, ")"))),
    "  Tourbi\u00e8res de moins de 0,2 ha : absentes des deux sources (BD Charm-50 \u00e0 1/50 000, ZDH 0,2 ha).")
}

#' Table de l'annotation azonale (une ligne par annotation)
#'
#' @param surfaces Table `surfaces` d'[apply_azonal()].
#' @return Un `data.frame` des annotations : `code`, `bit`, `libelle`, `motif`, `surface_ha`,
#'   `part_foret_pct`, `source`.
#' @examples
#' s <- data.frame(code = azonal_families()$code, surface_appliquee_ha = 1, part_foret_pct = 1)
#' azonal_annotations_table(s)
#' @export
azonal_annotations_table <- function(surfaces) {
  fam <- azonal_families()
  fam <- fam[fam$role == "annotation", ]
  i <- match(fam$code, surfaces$code)
  data.frame(code = fam$code, bit = fam$bit, libelle = fam$libelle, motif = fam$motif,
             surface_ha = surfaces$surface_appliquee_ha[i], part_foret_pct = surfaces$part_foret_pct[i],
             source = fam$source, stringsAsFactors = FALSE)
}

#' Écrire les annotations azonales dans `types.gpkg`
#'
#' Ajoute au GeoPackage de la carte des types la couche `annotations` : polygones (EPSG:2154) des
#' cellules annotées, avec le code `annotation` (somme des bits de [azonal_families()]) et le texte
#' de chaque annotation. Fonction d'écriture : modifie le fichier en place.
#'
#' @param path Chemin de `types.gpkg` (existant).
#' @param annotation `SpatRaster` d'[apply_azonal()].
#' @return `path`, de façon invisible.
#' @examples
#' \dontrun{
#' write_azonal_annotations("types.gpkg", azonal$annotation)
#' }
#' @export
write_azonal_annotations <- function(path, annotation) {
  if (!file.exists(path)) stop("GeoPackage introuvable : ", path, call. = FALSE)
  assert_crs_2154(annotation)
  a <- annotation
  a[a == 0] <- NA
  if (all(is.na(terra::values(a, mat = FALSE)))) return(invisible(path))
  p <- sf::st_as_sf(terra::as.polygons(a, dissolve = TRUE))
  names(p)[1] <- "annotation"
  fam <- azonal_families()
  fam <- fam[fam$role == "annotation", ]
  p$texte <- vapply(p$annotation, function(k) {
    paste(fam$libelle[bitwAnd(as.integer(k), fam$bit) > 0], collapse = " + ")
  }, "")
  p$area_ha <- as.numeric(sf::st_area(p)) / 1e4
  sf::st_write(p, path, layer = "annotations", delete_layer = TRUE, quiet = TRUE)
  invisible(path)
}
