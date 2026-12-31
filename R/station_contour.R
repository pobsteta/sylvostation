# Mission 416 : station à partir du seul contour d'une forêt. Voir docs/adr/0010 et
# docs/regle-carhab-par-unite.md. La chaîne (`_targets.R`) et `run_station()` sont inchangés : on
# prépare un dossier de travail avec la copie du pipeline du paquet et une configuration.

.SER_ESSAYEES <- c("D11", "C20")
.DALLE_PRODUITS_MO <- 4.4   # MNT + MHC par dalle, relevé sur le cache D11 (2026-12-30)
.OCTETS_PAR_POINT <- 6      # LAZ compressé : estimation, à vérifier
# Départements BD Charm-50 sous les placettes de la GRECO C (config-marsannay.yml, provisoire)
.BDCHARM_C <- c("021", "052", "055", "070", "054", "008", "057", "038", "089", "071", "088", "001",
                "039", "025", "067", "068")
# Données nationales à télécharger (Mo), relevé sur le cache de D11 et C20 le 2026-12-30
.DONNEES_MO <- c(ser = 11, ifn = 478, taxref = 362, tichy = 19, safran = 5400, bdcharm = 440,
                 bdalti = 16, soilgrids = 390)
.TICHY <- "Indicator.values-tables-2022-11-07-Zenodo.v2.xlsx"
.TICHY_MD5 <- "3519d41639647dde8d80042fc98b2ef5"  # docs/referentiels.md § 14
# Adresse directe : à vérifier (la somme MD5 protège d'un mauvais fichier).
.TICHY_URL <- paste0("https://zenodo.org/records/7427088/files/", .TICHY, "?download=1")

.abs_path <- function(p) {
  p <- path.expand(p)
  if (!grepl("^(/|[A-Za-z]:)", p)) p <- file.path(getwd(), p)
  p
}

.departements_wfs <- function(zone, cache) {
  b <- sf::st_bbox(zone)
  q <- c(SERVICE = "WFS", VERSION = "2.0.0", REQUEST = "GetFeature",
         TYPENAMES = "ADMINEXPRESS-COG.LATEST:departement",  # nom de couche : vérifié le 2026-12-30
         SRSNAME = "EPSG:2154", OUTPUTFORMAT = "application/json",
         BBOX = paste0(paste(unname(b), collapse = ","), ",EPSG:2154"))
  url <- paste0(.COMMUNE_WFS_URL, "?",
                paste0(names(q), "=", vapply(q, utils::URLencode, "", reserved = TRUE),
                       collapse = "&"))
  tmp <- tempfile(fileext = ".json")
  on.exit(unlink(tmp), add = TRUE)
  .download_retry(url, tmp)
  d <- sf::st_read(tmp, quiet = TRUE)
  if (is.na(sf::st_crs(d))) sf::st_crs(d) <- 2154
  d <- sf::st_transform(d, 2154)
  d <- d[lengths(sf::st_intersects(d, zone)) > 0L, ]
  vapply(as.character(d$code_insee), function(x) {
    paste0(strrep("0", max(0L, 3L - nchar(x))), x)
  }, "", USE.NAMES = FALSE)
}

.sources_defaut <- function() {
  list(
    ser = function(cache) .download_once(.SER_URL, cache),
    bdforet = function(bbox, cache) fetch_bdforet(bbox, file.path(cache, "bdforet")),
    tiles = function(emprise) list_tiles(emprise),
    departements = .departements_wfs,
    carhab = function(bbox, cache) carhab_fetch(bbox, file.path(cache, "carhab")))
}

.lire_contour <- function(contour) {
  if (is.character(contour) && length(contour) == 1L) {
    if (!file.exists(contour)) stop("Fichier de contour introuvable : ", contour, call. = FALSE)
    contour <- sf::st_read(contour, quiet = TRUE)
  }
  if (!inherits(contour, c("sf", "sfc"))) {
    stop("Le contour doit \u00eatre un objet sf/sfc ou un fichier vectoriel.", call. = FALSE)
  }
  g <- sf::st_geometry(contour)
  if (is.na(sf::st_crs(g))) stop("Contour sans syst\u00e8me de coordonn\u00e9es.", call. = FALSE)
  if (!length(g) || all(sf::st_is_empty(g))) stop("Le contour est vide.", call. = FALSE)
  g <- g[!sf::st_is_empty(g)]
  if (!all(sf::st_dimension(g) == 2L)) {
    stop("Le contour doit \u00eatre un ou plusieurs polygones.", call. = FALSE)
  }
  g <- .polygones(sf::st_make_valid(sf::st_transform(g, 2154)))
  if (!length(g)) stop("Le contour est vide.", call. = FALSE)
  g
}

# Union des seuls polygones : une GEOMETRYCOLLECTION (bord partagé, épine) est sautée par
# `terra::vect()`, le masque serait vide sans rien dire.
.polygones <- function(g) {
  collection <- sf::st_geometry_type(g) == "GEOMETRYCOLLECTION"
  if (any(collection)) {
    g <- c(g[!collection], sf::st_collection_extract(g[collection], "POLYGON"))
  }
  g <- g[!sf::st_is_empty(g)]
  g <- g[sf::st_dimension(g) == 2L]
  if (length(g)) sf::st_union(g) else g
}

# Emprise approximative de la France métropolitaine et de la Corse, en degrés.
.en_metropole <- function(g) {
  b <- sf::st_bbox(sf::st_transform(g, 4326))
  isTRUE(b[["xmin"]] >= -5.5 && b[["xmax"]] <= 10 && b[["ymin"]] >= 41 && b[["ymax"]] <= 51.5)
}

# Raison de refuser un dossier qui porte un projet targets qui n'est pas de nous, sinon NULL.
.dossier_occupe <- function(d) {
  if (file.exists(file.path(d, "sylvostation-version.txt"))) return(NULL)
  la <- c("_targets.R", "config.yml", "_targets")
  la <- la[file.exists(file.path(d, la))]
  if (length(la)) {
    paste0("Le dossier ", d, " contient d\u00e9j\u00e0 un projet targets (", paste(la, collapse = ", "),
           ") qui n'est pas de sylvostation : donner un autre dossier.")
  }
}

.donnees_en_cache <- function(cache) {
  un <- function(...) file.exists(file.path(cache, ...))
  plein <- function(d) length(list.files(file.path(cache, d))) > 0L
  c(ser = un("ser_l93.zip"), ifn = un("export_dataifn_2005_2025.zip"),
    taxref = un("TAXREF_v18_2025.zip"), tichy = un(.TICHY), safran = plein("safran"),
    bdcharm = plein("bdcharm"), bdalti = plein("bdalti"), soilgrids = plein("soilgrids"))
}

.place_libre_mo <- function(chemin) {
  while (!dir.exists(chemin) && dirname(chemin) != chemin) chemin <- dirname(chemin)
  x <- tryCatch(suppressWarnings(system2("df", c("-Pk", shQuote(chemin)), stdout = TRUE,
                                         stderr = FALSE)), error = function(e) character(0))
  if (length(x) < 2L) return(NA_real_)
  as.numeric(strsplit(x[length(x)], " +")[[1]][4]) / 1024
}

#' Ce que demandera la station d'une forêt, avant de calculer
#'
#' Sylvoécorégion, dalles LiDAR HD et place, données nationales déjà en cache, place libre.
#' Un contour hors de France, sans forêt (BD Forêt V2) ou sans LiDAR HD donne un `statut` et un
#' `message`, pas une erreur. Rien n'est écrit dans `dossier` ; les couches téléchargées vont dans
#' `cache`.
#'
#' @param contour Objet `sf`/`sfc` ou fichier vectoriel, dans tout système de coordonnées.
#' @param dossier Dossier de travail de cette forêt.
#' @param cache Dossier de cache partagé entre les forêts.
#' @param sources Fonctions d'accès aux données (pour les tests) ; `NULL` = les services réels.
#' @return Une liste : `statut` (`"ok"`, `"dossier_occupe"` (un autre projet `targets` y est),
#'   `"contour_illisible"`, `"hors_france"`, `"sans_foret"`,
#'   `"sans_lidar"`, `"service_indisponible"`), `message`, puis si `"ok"` : `contour`, `foret`
#'   (EPSG:2154), `ser`, `ser_parts`, `plusieurs_ser`, `ser_essayee`, `dalles`, `n_dalles`,
#'   `part_lidar` (part du contour couverte par les dalles), `place_estimee_mo` (dalles) et
#'   `place_donnees_mo` (données nationales absentes du cache), estimations, `place_libre_mo`,
#'   `place_insuffisante` (avec avertissement), `donnees_en_cache`, `departements`.
#' @examples
#' \dontrun{
#' plan_station("foret.gpkg", "travail", "cache")
#' }
#' @export
plan_station <- function(contour, dossier, cache, sources = NULL) {
  src <- utils::modifyList(.sources_defaut(), as.list(sources))
  dossier <- .abs_path(dossier)
  cache <- .abs_path(cache)
  refus <- function(statut, message) list(statut = statut, message = message)
  indispo <- function(quoi, e) refus("service_indisponible",
                                     paste0(quoi, " : ", conditionMessage(e)))
  occupe <- .dossier_occupe(dossier)
  if (!is.null(occupe)) return(refus("dossier_occupe", occupe))
  g <- tryCatch(.lire_contour(contour), error = function(e) e)
  if (inherits(g, "error")) return(refus("contour_illisible", conditionMessage(g)))

  hors <- "Le contour est hors des sylvo\u00e9cor\u00e9gions de l'IGN (hors de France m\u00e9tropolitaine)."
  if (!.en_metropole(g)) return(refus("hors_france", hors))
  ser_f <- tryCatch(src$ser(cache), error = function(e) e)
  if (inherits(ser_f, "error")) return(indispo("Couche des sylvo\u00e9cor\u00e9gions", ser_f))
  com <- sf::st_sf(insee = "00000", geometry = g)
  ser <- tryCatch(suppressWarnings(deduce_ser(com, source = "file", path = ser_f)),
                  error = function(e) e)
  if (inherits(ser, "error")) {
    if (grepl("recoupe aucune SER", conditionMessage(ser))) return(refus("hors_france", hors))
    return(indispo("Lecture des sylvo\u00e9cor\u00e9gions", ser))
  }
  if (ser$hors_ser > 0.5) return(refus("hors_france", hors))

  bf <- tryCatch(src$bdforet(sf::st_bbox(g), cache), error = function(e) e)
  if (inherits(bf, "error")) return(indispo("BD For\u00eat V2", bf))
  # formations foresti\u00e8res : codes TFV en F (les landes, LA*, sont \u00e9cart\u00e9es)
  bf <- bf[grepl("^F", as.character(bf$code_tfv)), ]
  foret <- if (nrow(bf)) .polygones(suppressWarnings(sf::st_intersection(
    sf::st_union(sf::st_make_valid(sf::st_geometry(bf))), g))) else sf::st_sfc(crs = 2154)
  if (!length(foret) || sum(as.numeric(sf::st_area(foret))) <= 0) {
    return(refus("sans_foret", "Aucune for\u00eat de la BD For\u00eat V2 dans le contour."))
  }

  marge <- 200  # dem_marge_m de config.yml
  dalles <- tryCatch(src$tiles(sf::st_buffer(g, marge)), error = function(e) e)
  if (inherits(dalles, "error")) {
    if (grepl("Aucune dalle", conditionMessage(dalles))) {
      return(refus("sans_lidar", "Pas de LiDAR HD diffus\u00e9 sur ce contour."))
    }
    return(indispo("M\u00e9tadonn\u00e9es LiDAR HD", dalles))
  }

  greco <- substr(ser$code, 1, 1)
  deps <- switch(greco, C = .BDCHARM_C,
                 D = yaml::read_yaml(.fichier_pipeline("config.yml"))$bdcharm_departements, NULL)
  zone <- if (is.null(deps)) {
    x <- sf::st_read(.ser_geometrie(ser_f, ser$code, cache), quiet = TRUE)
    sf::st_union(sf::st_geometry(x), g)
  } else g
  d2 <- tryCatch(src$departements(zone, cache), error = function(e) e)
  if (inherits(d2, "error")) return(indispo("Contours des d\u00e9partements", d2))

  part <- ser$parts
  message <- if (ser$multiple) {
    paste0("Contour sur plusieurs sylvo\u00e9cor\u00e9gions (",
           paste(sprintf("%s %.0f %%", part$codeser, 100 * part$part), collapse = ", "),
           ") : ", ser$code, ", la plus couverte, est retenue.")
  } else paste0("Sylvo\u00e9cor\u00e9gion ", ser$code, ".")
  essayee <- ser$code %in% .SER_ESSAYEES
  if (!essayee) {
    message <- paste(message, "sylvostation n'a jamais \u00e9t\u00e9 essay\u00e9 dans cette r\u00e9gion.")
  }
  zone_lidar <- suppressWarnings(sf::st_intersection(g, sf::st_union(sf::st_geometry(dalles))))
  part_lidar <- min(1, sum(as.numeric(sf::st_area(zone_lidar))) / sum(as.numeric(sf::st_area(g))))
  if (part_lidar < 0.99) {
    message <- paste0(message, sprintf(" Le LiDAR HD ne couvre que %.0f %% du contour.",
                                       100 * part_lidar))
  }
  en_cache <- .donnees_en_cache(cache)
  place_dalles <- sum(dalles$nombre_points, na.rm = TRUE) * .OCTETS_PAR_POINT / 2^20 +
    nrow(dalles) * .DALLE_PRODUITS_MO
  place_donnees <- sum(.DONNEES_MO[names(en_cache)[!en_cache]])
  libre <- .place_libre_mo(cache)
  insuffisante <- isTRUE(libre < place_dalles + place_donnees)
  if (insuffisante) {
    alerte <- sprintf("Place libre : %.0f Mo, pour environ %.0f Mo \u00e0 \u00e9crire.", libre,
                      place_dalles + place_donnees)
    warning(alerte, call. = FALSE)
    message <- paste(message, alerte)
  }
  list(statut = "ok", message = message, dossier = dossier, cache = cache, contour = g,
       foret = foret, ser = ser$code, ser_parts = part, plusieurs_ser = ser$multiple,
       ser_essayee = essayee, dalles = dalles, n_dalles = nrow(dalles),
       part_lidar = part_lidar, place_estimee_mo = place_dalles, place_donnees_mo = place_donnees,
       place_libre_mo = libre, place_insuffisante = insuffisante, donnees_en_cache = en_cache,
       departements = sort(unique(c(deps, d2))))
}

# Géométrie de la SER retenue écrite dans le cache (pour chercher ses départements).
.ser_geometrie <- function(ser_f, code, cache) {
  x <- get_ser(code, source = "file", path = ser_f)
  dir.create(cache, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(cache, paste0("ser_", code, ".gpkg"))
  sf::st_write(x, f, delete_dsn = TRUE, quiet = TRUE)
  f
}

.fichier_pipeline <- function(nom) {
  f <- system.file("pipeline", nom, package = "sylvostation")
  if (!nzchar(f)) stop("Fichier du pipeline absent du paquet : ", nom, call. = FALSE)
  f
}

#' Préparer le dossier de travail d'une forêt
#'
#' Écrit dans `plan$dossier` la copie du pipeline, `config.yml`, le contour, le masque de forêt
#' (BD Forêt V2) et `config-station.yml`. Le contour et le masque ne sont réécrits que s'ils
#' changent, pour que la reprise ne refasse pas ce qui est fini.
#'
#' @param plan Résultat `"ok"` de [plan_station()].
#' @param controle_sols Allume le contrôle par la carte des sols d'INRAE ([write_soil_control()]) ;
#'   éteint par défaut : licence de la couche non trouvée.
#' @return Le chemin de `config-station.yml`.
#' @examples
#' \dontrun{
#' prepare_station_dir(plan_station("foret.gpkg", "travail", "cache"))
#' }
#' @export
prepare_station_dir <- function(plan, controle_sols = FALSE) {
  if (!identical(plan$statut, "ok")) stop("`plan` doit \u00eatre un plan \u00ab ok \u00bb.", call. = FALSE)
  d <- plan$dossier
  occupe <- .dossier_occupe(d)
  if (!is.null(occupe)) stop(occupe, call. = FALSE)
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  .noter_version(d)
  for (f in c("_targets.R", "config.yml")) {
    file.copy(.fichier_pipeline(f), file.path(d, f), overwrite = TRUE)
  }
  ecrire <- function(x, nom, couche) {
    f <- file.path(d, nom)
    ancien <- if (file.exists(f)) sf::st_geometry(sf::st_read(f, layer = couche, quiet = TRUE))
    wkt <- function(y) sf::st_as_text(y, digits = 9)
    if (is.null(ancien) || !identical(wkt(ancien), wkt(sf::st_geometry(x)))) {
      sf::st_write(x, f, layer = couche, delete_dsn = TRUE, quiet = TRUE)
    }
    f
  }
  # « 00000 » : faux code INSEE, la chaîne lit le contour par son entrée « commune »
  aoi <- ecrire(sf::st_sf(code_insee = "00000", nom_officiel = "For\u00eat", geometry = plan$contour),
                "aoi.gpkg", "aoi")
  masque <- ecrire(sf::st_sf(geometry = sf::st_union(plan$foret)), "forest_mask.gpkg", "forest_mask")
  # masque vide à la maille de la chaîne : arrêter avant les dalles
  grille <- build_grid(sf::st_bbox(plan$contour), 20)
  m <- forest_mask_file(masque, grille, layer = "forest_mask")
  if (!any(terra::values(m[["foret"]]) == 1, na.rm = TRUE)) {
    stop(structure(class = c("sylvostation_masque_vide", "error", "condition"), list(
      message = paste("Masque de for\u00eat vide \u00e0 la maille de 20 m : aucune cellule n'est",
                      "bois\u00e9e \u00e0 moiti\u00e9 au moins."), call = NULL)))
  }
  cfg <- list(
    base = "config.yml", ser_code = plan$ser, demo = FALSE, offline = FALSE, emprise = "commune",
    max_tiles = NULL, data_dir = plan$cache, cache_dir = plan$cache,
    laz_dir = file.path(plan$cache, "laz"), out_dir = file.path(d, "sorties"),
    tichy_path = file.path(plan$cache, .TICHY),
    bdcharm_departements = as.list(plan$departements),
    # 20 ans hors de la GRECO D : 30 ans ont épuisé la mémoire en GRECO C (config-marsannay.yml)
    safran_annees = if (startsWith(plan$ser, "D")) c(1996L, 2025L) else c(2006L, 2025L),
    commune = list(insee = "00000", buffer_m = 0L, fichier = aoi, couche = "aoi"),
    forest_mask_fichier = masque, forest_mask_couche = "forest_mask",
    controle_sols = isTRUE(controle_sols))
  f <- file.path(d, "config-station.yml")
  # « max_tiles: ~ » (toutes les dalles) doit rester écrit : une clé absente reprendrait la base
  writeLines(c(yaml::as.yaml(cfg[names(cfg) != "max_tiles"]), "max_tiles: ~"), f)
  f
}

# Version et commit de sylvostation gardés dans le dossier : targets ne suit pas le code du paquet.
# Seul un changement de VERSION met le magasin de côté (un seul ancien, marqué comme nôtre) ; commit
# illisible ou seul commit changé : rien.
.noter_version <- function(d) {
  commit <- tryCatch(as.character(producer_commit()), error = function(e) NA_character_)
  version <- as.character(utils::packageVersion("sylvostation"))
  f <- file.path(d, "sylvostation-version.txt")
  deja <- file.exists(f)
  if (deja && is.na(commit)) return(invisible())
  avant <- if (deja) sub(" .*", "", readLines(f, n = 1L, warn = FALSE)) else version
  store <- file.path(d, "_targets")
  if (!identical(avant, version) && dir.exists(store)) {
    ancien <- paste0(store, ".sylvostation-ancien")
    if (file.exists(ancien)) {
      if (!file.exists(file.path(ancien, "sylvostation-ancien.txt"))) {
        stop(ancien, " n'est pas de sylvostation : le d\u00e9placer avant de relancer.", call. = FALSE)
      }
      unlink(ancien, recursive = TRUE)
    }
    if (!file.rename(store, ancien)) stop("Magasin impossible \u00e0 renommer : ", store, call. = FALSE)
    writeLines(avant, file.path(ancien, "sylvostation-ancien.txt"))
    message("Version de sylvostation chang\u00e9e : recalcul complet (ancien magasin gard\u00e9 dans ",
            ancien, ").")
  }
  writeLines(paste(version, if (is.na(commit)) "inconnu" else commit), f)
  invisible()
}

#' Reprendre les fichiers déjà présents chez l'appelant
#'
#' Copie dans le cache les MNT et MHC (`mnt_<dalle>.tif`, `mhc_<dalle>.tif`, par paire, maille et
#' emprise conformes) et les LAZ de même nom que ceux diffusés. Le reste est ignoré, avec sa raison.
#'
#' @param fichiers Dossier ou chemins de l'appelant (lus, jamais modifiés).
#' @param dalles Table des dalles (`plan_station()$dalles`).
#' @param cache Dossier de cache partagé.
#' @param resolution_m Maille LiDAR attendue (m).
#' @return Liste : `repris` (chemins copiés), `deja_presents` (le cache a déjà un fichier de ce nom,
#'   c'est lui qui sert) et `ignores` (`fichier`, `raison`).
#' @examples
#' \dontrun{
#' reuse_station_files("mes_dalles", p$dalles, "cache")
#' }
#' @export
reuse_station_files <- function(fichiers, dalles, cache, resolution_m = 1) {
  f <- unlist(lapply(fichiers, function(x) {
    if (dir.exists(x)) list.files(x, full.names = TRUE, recursive = TRUE) else x
  }))
  laz_noms <- basename(dalles$url)
  raison <- vapply(f, function(x) {
    n <- basename(x)
    if (n %in% laz_noms) return("")
    m <- regmatches(n, regexec("^(mnt|mhc)_(.+)\\.tif$", n))[[1]]
    if (!length(m) || !m[3] %in% dalles$tile_id) return("nom inconnu")
    r <- tryCatch(terra::rast(x), error = function(e) NULL)
    if (is.null(r)) return("raster illisible")
    if (any(abs(terra::res(r) - resolution_m) > 1e-6)) return("maille diff\u00e9rente")
    if (!isTRUE(terra::same.crs(r, "EPSG:2154"))) return("syst\u00e8me de coordonn\u00e9es")
    b <- sf::st_bbox(dalles[dalles$tile_id == m[3], ])
    e <- as.vector(terra::ext(r))
    if (e[1] > b[["xmin"]] + 1 || e[2] < b[["xmax"]] - 1 || e[3] > b[["ymin"]] + 1 ||
        e[4] < b[["ymax"]] - 1) return("emprise incompl\u00e8te")
    autre <- file.path(dirname(x), sub("^(mnt|mhc)", if (m[2] == "mnt") "mhc" else "mnt", n))
    if (!file.exists(autre)) return("MNT ou MHC manquant (il faut les deux)")
    ""
  }, "")
  deja <- character(0)
  for (x in f[!nzchar(raison)]) {
    d <- file.path(cache, "lidar", if (grepl("\\.tif$", x)) "" else "laz")
    dir.create(d, recursive = TRUE, showWarnings = FALSE)
    dest <- file.path(d, basename(x))
    if (file.exists(dest)) {
      deja <- c(deja, x)
    } else if (!isTRUE(file.copy(x, dest))) {
      raison[[x]] <- "copie impossible"
    }
  }
  ok <- setdiff(f[!nzchar(raison)], deja)
  list(repris = unname(ok), deja_presents = unname(deja),
       ignores = data.frame(fichier = unname(f[nzchar(raison)]), raison = unname(raison[nzchar(raison)])))
}

.assurer_tichy <- function(cache) {
  f <- file.path(cache, .TICHY)
  if (file.exists(f)) return(invisible(f))
  dir.create(cache, recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(f, ".part")
  on.exit(unlink(tmp), add = TRUE)
  ok <- tryCatch({
    .download_retry(.TICHY_URL, tmp)
    identical(unname(tools::md5sum(tmp)), .TICHY_MD5)
  }, error = function(e) FALSE)
  if (!ok) {
    stop("Classeur Tichy absent : d\u00e9poser ", .TICHY, " (https://zenodo.org/records/7427088, MD5 ",
         .TICHY_MD5, ") dans ", cache, ".", call. = FALSE)
  }
  file.rename(tmp, f)
  invisible(f)
}

#' Station d'une forêt à partir de son contour
#'
#' Fait le plan, prépare le dossier, lance [run_station()] dans la session courante, puis compare à
#' CarHab. Aucun dépôt cloné n'est nécessaire. Pour pouvoir arrêter le calcul, l'appeler dans un
#' processus à part (`callr::r_bg()`) et arrêter ce processus ; un nouvel appel reprend sans refaire
#' les étapes finies. L'avancement détaillé se lit avec
#' `station_progress(file.path(dossier, "_targets"))`.
#'
#' Le producteur du contrat doit être identifiable : paquet installé par `remotes::install_github()`
#' ou chargé depuis un dépôt git.
#'
#' @inheritParams plan_station
#' @param unites Polygones facultatifs de la comparaison à CarHab (`sf` ou fichier) ; sinon le
#'   contour.
#' @param fichiers Dalles LiDAR ou MNT/MHC déjà présents chez l'appelant ([reuse_station_files()]).
#' @param progression `function(etape, detail)` appelée à chaque étape (`"plan"`, `"preparation"`,
#'   `"calcul"`, `"carhab"`, `"fini"`).
#' @param runner Fonction de calcul (pour les tests).
#' @inheritParams prepare_station_dir
#' @return Liste : `statut` et `message` (voir [plan_station()]) ; si `"ok"` : `livrable`
#'   (`station-gradients.json`), `type_station`, `sortie`, `plan`, `fichiers`, `carhab`.
#' @examples
#' \dontrun{
#' station_from_contour("foret.gpkg", "travail", "cache")
#' }
#' @export
station_from_contour <- function(contour, dossier, cache, unites = NULL, fichiers = NULL,
                                 progression = function(etape, detail) message(etape, " : ", detail),
                                 sources = NULL, runner = run_station, controle_sols = FALSE) {
  src <- utils::modifyList(.sources_defaut(), as.list(sources))
  progression("plan", "sylvo\u00e9cor\u00e9gion, for\u00eat, dalles")
  p <- plan_station(contour, dossier, cache, sources)
  if (p$statut != "ok") return(p[c("statut", "message")])
  progression("preparation", p$message)
  config <- tryCatch(prepare_station_dir(p, controle_sols), sylvostation_masque_vide = function(e) e)
  if (inherits(config, "condition")) {
    return(list(statut = "masque_vide", message = conditionMessage(config)))
  }
  repris <- if (!is.null(fichiers)) reuse_station_files(fichiers, p$dalles, p$cache)
  if (identical(runner, run_station)) .assurer_tichy(p$cache)
  progression("calcul", paste(p$n_dalles, "dalle(s) LiDAR"))
  debut <- Sys.time()
  res <- runner(depot = p$dossier, config = basename(config), store = "_targets")
  perime <- !is.na(res$contrat) && !.contrat_de_ce_calcul(res$contrat, res$sortie, debut)
  if (is.na(res$contrat) || perime) {
    if (!is.na(res$sortie)) .effacer_comparaison(res$sortie)
    raison <- if (perime) {
      paste("Ce calcul n'a pas \u00e9crit de contrat ; celui du dossier vient d'un calcul pr\u00e9c\u00e9dent",
            "(voir etat_de_preuve.csv).")
    } else paste(attr(res$contrat, "raison"), collapse = " ")
    return(list(statut = "sans_contrat", message = raison, sortie = res$sortie, plan = p))
  }
  progression("carhab", "comparaison par unit\u00e9")
  # une comparaison d'un calcul précédent ne doit pas passer pour celle-ci
  .effacer_comparaison(res$sortie)
  carhab <- tryCatch({
    u <- if (is.null(unites)) sf::st_sf(geometry = p$contour) else {
      if (is.character(unites)) unites <- sf::st_read(unites, quiet = TRUE)
      sf::st_transform(sf::st_as_sf(unites), 2154)
    }
    gr <- terra::rast(file.path(res$sortie, "gradients.tif"))
    polys <- src$carhab(sf::st_bbox(p$contour), p$cache)
    ref <- .references_regionales(file.path(p$dossier, "_targets"))
    methode <- .methode_hydrique_livrable(res$contrat)
    f_ph <- file.path(res$sortie, "ph_azote.tif")
    ph <- if (file.exists(f_ph)) terra::rast(f_ph)
    if (!is.null(ph) && !"ph" %in% names(ph)) ph <- NULL
    cmp <- compare_station_carhab(gr, polys, u, ref, methode_hydrique = methode, ph = ph)
    write_station_carhab(cmp, res$sortie)
  }, error = function(e) list(statut = "indisponible", message = conditionMessage(e)))
  progression("fini", res$contrat)
  list(statut = "ok", message = p$message, livrable = res$contrat,
       type_station = file.path(res$sortie, "type_station.tif"), sortie = res$sortie, plan = p,
       fichiers = repris, carhab = carhab)
}

# Bon s'il est écrit par ce calcul ou, quand targets n'a rien refait, s'il n'est pas plus ancien que
# les gradients (write_outputs() les écrit juste avant lui).
.contrat_de_ce_calcul <- function(contrat, sortie, debut) {
  t <- file.mtime(contrat)
  if (is.na(t)) return(FALSE)
  g <- file.mtime(file.path(sortie, "gradients.tif"))
  as.numeric(t) >= as.numeric(debut) - 0.05 || (!is.na(g) && t >= g)
}

.effacer_comparaison <- function(sortie) {
  unlink(file.path(sortie, c("comparaison_carhab.gpkg", "comparaison_carhab.csv")))
}

.references_regionales <- function(store) {
  if (!dir.exists(file.path(store, "meta"))) return(NULL)
  lire <- function(nom) tryCatch(suppressWarnings(readRDS(file.path(store, "objects", nom))),
                                 error = function(e) NULL)
  ref <- lire("placettes_greco")
  ph <- lire("ph_azote_reference")   # mêmes placettes, même ordre (bornes du pH)
  if (!is.null(ref) && !is.null(ph) && nrow(ph) == nrow(ref)) ref$ph <- ph$ph
  ref
}

.methode_hydrique_livrable <- function(contrat) {
  b <- tryCatch(jsonlite::read_json(contrat)$bandes, error = function(e) NULL)
  u <- unlist(lapply(b, function(x) if (identical(x$nom, "hydric")) x$unite))
  if (length(u) && grepl("repli", u[1])) "repli_ru" else "stress"
}

#' Comparer la station à CarHab par unité
#'
#' Applique la règle de `docs/regle-carhab-par-unite.md`. CarHab est une prédiction : rien n'est
#' calé ni corrigé sur lui.
#'
#' @param gradients `SpatRaster` en EPSG:2154 à bandes `trophic` et `hydric`.
#' @param carhab Polygones CarHab (`acidite_edaphique`, `humidite_edaphique`).
#' @param unites Polygones des unités (`sf`).
#' @param reference Placettes de la région classées par la chaîne ([greco_plot_values()]) : colonnes
#'   `hydric` et `ph` (pH prédit hors sac), ou `NULL`.
#' @param methode_hydrique `"repli_ru"` rend l'eau non comparable.
#' @param ph `SpatRaster` à bande `ph` (`ph_azote.tif` : indice de pH donné par les plantes, pas un
#'   pH mesuré) ; `NULL` (carte pH non livrée) : acidité
#'   « pas comparable ».
#' @return Liste : `unites` (`sf` : les colonnes de l'appelant, `rang_unite`, un verdict par axe ;
#'   une colonne `fid`, `geom` ou de même nom (casse ignorée) qu'une autre reçoit le suffixe
#'   `_appelant`) et `desaccords`.
#' @examples
#' \dontrun{
#' compare_station_carhab(gradients, polys, unites, reference, ph = terra::rast("ph_azote.tif"))
#' }
#' @export
compare_station_carhab <- function(gradients, carhab, unites, reference,
                                   methode_hydrique = "stress", ph = NULL) {
  assert_crs_2154(gradients)
  assert_crs_2154(carhab)
  assert_crs_2154(unites)
  code <- function(champ) {
    if (!nrow(carhab)) return(terra::rast(gradients, nlyrs = 1, vals = NA))
    v <- terra::vect(carhab)
    v$code <- as.integer(carhab_recode(carhab[[champ]], champ))
    terra::rasterize(v, terra::rast(gradients, nlyrs = 1), field = "code")
  }
  # l'acidité se compare au pH (règle datée du 2026-12-31), jamais à la richesse `trophic`
  acidite <- if (is.null(ph)) terra::rast(gradients, nlyrs = 1, vals = NA) else ph[["ph"]]
  pile <- c(gradients[[c("trophic", "hydric")]], code("acidite_edaphique"),
            code("humidite_edaphique"), acidite)
  names(pile) <- c("trophic", "hydric", "acid", "hum", "ph")
  seuils <- function(col) {
    x <- reference[[col]]
    x <- x[is.finite(x)]
    if (length(x) >= 3L) unname(stats::quantile(x, c(1, 2) / 3))
  }
  s_p <- seuils("ph")
  s_h <- seuils("hydric")
  dominant <- function(niv) {
    if (!length(niv)) return(NA_integer_)
    t <- table(niv)
    if (max(t) / length(niv) >= 0.5 && sum(t == max(t)) == 1L) {
      as.integer(names(which.max(t)))
    } else NA_integer_
  }
  station <- function(x, s) {
    x <- x[is.finite(x)]
    if (!length(x) || is.null(s)) return(NA_integer_)
    m <- stats::median(x)
    if (m < s[1]) 1L else if (m > s[2]) 3L else 2L
  }
  verdict <- function(a, b) {
    if (is.na(a) || is.na(b) || abs(a - b) == 1L) "pas comparable" else
      if (a == b) "d'accord" else "pas d'accord"
  }
  noms <- c("bas", "moyen", "haut")
  lignes <- lapply(seq_len(nrow(unites)), function(i) {
    v <- terra::extract(pile, terra::vect(unites[i, ]), ID = FALSE)
    v <- v[is.finite(v$trophic) | is.finite(v$hydric), , drop = FALSE]
    couvert <- function(x) nrow(v) > 0L && mean(!is.na(x)) >= 0.5
    ac <- if (couvert(v$acid)) dominant(c(1L, 1L, 2L, 3L, 3L)[v$acid[!is.na(v$acid)]]) else NA_integer_
    engorge <- if (any(!is.na(v$hum))) mean(v$hum[!is.na(v$hum)] >= 4) else NA_real_
    eau <- if (couvert(v$hum) && engorge < 0.5 && !identical(methode_hydrique, "repli_ru")) {
      dominant(v$hum[!is.na(v$hum) & v$hum <= 3])
    } else NA_integer_
    st_t <- station(v$ph, s_p)
    st_h <- station(v$hydric, s_h)
    data.frame(rang_unite = i, n_cellules = nrow(v),
               acidite_station = noms[st_t], acidite_carhab = noms[ac], acidite = verdict(st_t, ac),
               eau_station = noms[st_h], eau_carhab = noms[eau], eau = verdict(st_h, eau),
               part_engorgee_carhab = engorge, engorgement = "pas comparable")
  })
  resultat <- do.call(rbind, lignes)
  appelant <- sf::st_drop_geometry(unites)
  names(appelant) <- .noms_appelant(names(appelant), names(resultat))
  u <- sf::st_sf(cbind(appelant, resultat), geometry = sf::st_geometry(unites))
  list(unites = u, desaccords = u[u$acidite == "pas d'accord" | u$eau == "pas d'accord", ])
}

# Le GeoPackage ignore la casse et réserve `fid` et `geom` : ces colonnes de l'appelant prennent le
# suffixe `_appelant`, valeurs inchangées.
.noms_appelant <- function(noms, resultat) {
  pris <- tolower(c(resultat, "fid", "geom", "geometry"))
  for (i in seq_along(noms)) {
    n <- noms[i]
    k <- 1L
    while (tolower(n) %in% pris) {
      k <- k + 1L
      n <- paste0(noms[i], "_appelant", if (k > 2L) k - 1L)
    }
    noms[i] <- n
    pris <- c(pris, tolower(n))
  }
  noms
}

# Écrit la comparaison à côté du livrable.
write_station_carhab <- function(comparaison, dossier) {
  gpkg <- file.path(dossier, "comparaison_carhab.gpkg")
  sf::st_write(comparaison$unites, gpkg, layer = "unites", delete_dsn = TRUE, quiet = TRUE)
  if (nrow(comparaison$desaccords)) {
    sf::st_write(comparaison$desaccords, gpkg, layer = "desaccords", quiet = TRUE)
  }
  csv <- file.path(dossier, "comparaison_carhab.csv")
  utils::write.table(sf::st_drop_geometry(comparaison$unites), csv, sep = ";", row.names = FALSE,
                     qmethod = "double", fileEncoding = "UTF-8")
  list(statut = "ok", unites = comparaison$unites, fichiers = c(gpkg, csv),
       message = "CarHab est une pr\u00e9diction : un d\u00e9saccord dit o\u00f9 aller voir.")
}
