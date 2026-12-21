# Contrat station-gradients-v1 (mission 311, ADR 0007 de nemetonplateforme).
# Le schema fait foi : inst/schemas/station-gradients-v1.schema.json du paquet nemeton
# (>= 2026.12.23), jamais copie ici. nemeton reste en Suggests : les tests valident avec
# nemeton::valider_station_gradients().

# Description des bandes connues : sens, unite, avant_traitement. Choix (mission 311, reprise 1) :
# trophic et hydric sont d'avant le traitement (ADR 0008 de sylvostation : le trophique ne
# depend pas du peuplement actuel) ; que trophic ne soit pas une covariable est une decision
# de l'import (ADR 0007, decision 2), pas du contrat ; bioclim n'a pas d'unite (decision 12).
# hydric : sens et unite viennent de la methode de la carte (R/hydrique.R), jamais codes en dur.
.bandes_contrat <- list(
  trophic = list(sens = "plus haut = plus riche (gradient trophique pr\u00e9dit)",
                 unite = "indice sans dimension", avant_traitement = "oui"),
  hydric = NULL,
  bioclim = list(sens = NULL, unite = NA_character_, avant_traitement = "oui")
)

.bande_hydrique <- function(methode) {
  if (is.null(methode) || length(methode) != 1L || is.na(methode)) {
    stop("`methode_hydrique` est requise pour la bande hydric (m\u00e9thode de la carte hydrique, ",
         "jamais invent\u00e9e).", call. = FALSE)
  }
  unite <- if (identical(methode, "repli_ru")) "mm (r\u00e9serve utile, repli)" else
    "sans dimension (-Istress)"
  list(sens = .SENS_HYDRIQUE, unite = unite, avant_traitement = "oui")
}

#' Empreinte SHA-256 d'un masque
#'
#' Somme de contrôle SHA-256 (`tools::sha256sum()`, R >= 4.5) du fichier du masque, ou, pour
#' un `SpatRaster`, du GeoTIFF non compressé qui le porte, écrit dans un fichier temporaire.
#'
#' @param masque Chemin d'un fichier, ou `SpatRaster`.
#' @return Une chaîne de 64 caractères hexadécimaux.
#' @examples
#' f <- tempfile(); writeLines("masque", f)
#' mask_fingerprint(f)
#' @export
mask_fingerprint <- function(masque) {
  if (inherits(masque, "SpatRaster")) {
    f <- tempfile(fileext = ".tif")
    on.exit(unlink(f), add = TRUE)
    terra::writeRaster(masque, f, filetype = "GTiff", overwrite = TRUE)
    masque <- f
  }
  if (!is.character(masque) || length(masque) != 1L || !file.exists(masque)) {
    stop("`masque` doit \u00eatre un fichier existant ou un SpatRaster.", call. = FALSE)
  }
  if (!exists("sha256sum", envir = asNamespace("tools"), inherits = FALSE)) {
    stop("`tools::sha256sum()` demande R >= 4.5.", call. = FALSE)
  }
  unname(tools::sha256sum(masque))
}

#' Commit du producteur
#'
#' `git rev-parse HEAD` du dossier du paquet quand ce dossier est la **racine** d'un dépôt git
#' (un dépôt englobant étranger est ignoré) ; sinon le
#' `RemoteSha` du paquet installé (`DESCRIPTION`). Sans l'un ni l'autre : erreur, jamais un
#' faux hash. Si l'arbre a des modifications non commitées, le hash est gardé et l'attribut
#' `modifie` vaut `TRUE` ([write_station_contract()] écrit alors `producteur.modifie = true`).
#'
#' @param dir Dossier du paquet (par défaut celui de sylvostation).
#' @return Une chaîne hexadécimale de 7 à 40 caractères.
#' @examples
#' \dontrun{
#' producer_commit()
#' }
#' @export
producer_commit <- function(dir = find.package("sylvostation")) {
  ok <- function(x) length(x) == 1L && !is.na(x) && grepl("^[0-9a-f]{7,40}$", x)
  git <- function(...) tryCatch(suppressWarnings(system2("git", c("-C", shQuote(dir), ...),
                                                         stdout = TRUE, stderr = FALSE)),
                                error = function(e) NA_character_)
  # le HEAD n'est accepte que si `dir` est la racine du depot : un depot englobant etranger
  # (renv, bibliotheque dans un autre depot) ne decrit pas le paquet
  top <- git("rev-parse", "--show-toplevel")
  if (length(top) == 1L && !is.na(top) && is.null(attr(top, "status")) &&
      identical(normalizePath(top, mustWork = FALSE), normalizePath(dir, mustWork = FALSE))) {
    h <- git("rev-parse", "HEAD")
    if (ok(h) && is.null(attr(h, "status"))) {
      st <- git("status", "--porcelain")
      attr(h, "modifie") <- length(st) > 0L && is.null(attr(st, "status"))
      return(h)
    }
  }
  d <- file.path(dir, "DESCRIPTION")
  sha <- if (file.exists(d)) tryCatch(read.dcf(d, fields = "RemoteSha")[1, 1],
                                      error = function(e) NA_character_) else NA_character_
  if (ok(sha)) return(unname(sha))
  stop("Commit du producteur introuvable (ni d\u00e9p\u00f4t git \u00e0 la racine du paquet, ni RemoteSha) : ",
       "passer `commit` explicitement.", call. = FALSE)
}

.liste_axe <- function(axe) {
  if (is.null(axe) || !all(c("vars", "center", "scale", "loadings", "sens") %in% names(axe))) {
    stop("`axe_bioclim` doit \u00eatre le r\u00e9sultat de bioclim_axis() (vars, center, scale, loadings, sens).",
         call. = FALSE)
  }
  list(vars = as.list(unname(axe$vars)), center = as.list(unname(as.numeric(axe$center))),
       scale = as.list(unname(as.numeric(axe$scale))),
       loadings = as.list(unname(as.numeric(axe$loadings))),
       sens = axe$sens, statut = "provisoire")
}

#' Écrire le contrat `station-gradients.json`
#'
#' Écrit, à côté de `gradients.tif`, le contrat `station-gradients-v1` (ADR 0007 de
#' nemetonplateforme) : SER, emprise, masque et son empreinte SHA-256, grille (CRS,
#' résolution, dimensions, origine `xmin`/`ymax`), producteur (nom, version, commit), date de
#' calcul UTC, validation et bandes (avec l'axe de `bioclim`). Le schéma fait foi : celui du
#' paquet `nemeton` (>= 2026.12.23), non copié ici. Toute valeur absente est refusée, jamais
#' inventée. Les balises GDAL sont en ASCII (« NON VALIDE », sans accent). Le statut est `non_valide` sauf si l'accord de clé atteint le critère **et** que
#' la sortie n'est pas synthétique.
#'
#' @param path Chemin du JSON à écrire.
#' @param gradients `SpatRaster` des gradients (EPSG:2154), bandes `trophic`, `hydric`,
#'   `bioclim`.
#' @param ser_code Code SER (une lettre, deux chiffres).
#' @param masque Chemin du fichier du masque forestier, ou `SpatRaster` du masque.
#' @param accord_cle,critere Accord de clé (validation croisée) et critère, entre 0 et 1.
#' @param part_extrapolee Part des cellules extrapolées, entre 0 et 1. Lecture **large** (choix
#'   prudent) : cellules du polygone hors du masque d'apprentissage **ou** avec un gradient hors
#'   de l'étendue apprise, rapportées aux cellules du polygone.
#' @param axe_bioclim Axe de [bioclim_axis()] ; obligatoire si `bioclim` est une bande.
#' @param methode_hydrique Méthode de la carte hydrique (`hydric_grid$methode`, p. ex. `"biljou_topo"`,
#'   `"repli_ru"`) ; obligatoire si `hydric` est une bande : elle donne l'unité (-Istress sans
#'   dimension, ou mm de réserve utile en repli `repli_ru`) et le sens.
#' @param fichier Nom du GeoTIFF décrit, écrit dans le champ `fichier` (défaut :
#'   `gradients.tif` ; `write_outputs()` passe le nom réel, avec le préfixe `synth_`).
#' @param synthetic `TRUE` : sortie synthétique, jamais `valide`.
#' @param commit Commit du producteur ([producer_commit()] par défaut).
#' @param date_calcul `POSIXct`, maintenant par défaut ; écrite en UTC. C'est la **date d'écriture
#'   du livrable**, pas celle du premier calcul des cibles `targets`.
#' @return Le chemin du JSON, de façon invisible.
#' @examples
#' \dontrun{
#' write_station_contract("station-gradients.json", gradients, "C20", "foret.gpkg",
#'                        accord_cle = 0.432, critere = 0.7, part_extrapolee = 0.296,
#'                        axe_bioclim = bioclim_axis(d))
#' }
#' @export
write_station_contract <- function(path, gradients, ser_code, masque, accord_cle, critere,
                                   part_extrapolee, axe_bioclim = NULL,
                                   methode_hydrique = NULL, fichier = "gradients.tif", synthetic = TRUE,
                                   commit = producer_commit(), date_calcul = Sys.time()) {
  if (!requireNamespace("jsonlite", quietly = TRUE)) stop("Le paquet jsonlite est requis.", call. = FALSE)
  if (!inherits(gradients, "SpatRaster")) stop("`gradients` doit \u00eatre un SpatRaster.", call. = FALSE)
  assert_crs_2154(gradients)
  if (!is.character(ser_code) || length(ser_code) != 1L || !grepl("^[A-Z][0-9]{2}$", ser_code)) {
    stop("`ser_code` doit \u00eatre un code SER (une lettre, deux chiffres).", call. = FALSE)
  }
  unit <- function(x, nom) {
    if (!is.numeric(x) || length(x) != 1L || is.na(x) || x < 0 || x > 1) {
      stop("`", nom, "` doit \u00eatre un nombre dans [0, 1] (valeur absente : \u00e0 tirer du pipeline, ",
           "jamais invent\u00e9e).", call. = FALSE)
    }
    x
  }
  accord_cle <- unit(accord_cle, "accord_cle"); critere <- unit(critere, "critere")
  part_extrapolee <- unit(part_extrapolee, "part_extrapolee")
  if (!grepl("^[0-9a-f]{7,40}$", as.character(commit))) stop("`commit` doit \u00eatre un hash hexad\u00e9cimal.", call. = FALSE)
  noms <- names(gradients)
  inconnues <- setdiff(noms, names(.bandes_contrat))
  if (length(inconnues)) {
    stop("Bande(s) sans description dans le contrat : ", paste(inconnues, collapse = ", "), call. = FALSE)
  }
  bandes <- lapply(noms, function(n) {
    b <- if (n == "hydric") .bande_hydrique(methode_hydrique) else .bandes_contrat[[n]]
    out <- list(nom = n, sens = b$sens, unite = b$unite, avant_traitement = b$avant_traitement)
    if (n == "bioclim") {
      axe <- .liste_axe(axe_bioclim)
      out$sens <- axe$sens
      out$axe <- axe
    }
    out
  })
  e <- terra::ext(gradients)
  x <- list(
    version_schema = 1L, fichier = fichier, ser = ser_code,
    emprise = list(xmin = e$xmin, ymin = e$ymin, xmax = e$xmax, ymax = e$ymax),
    masque = list(empreinte = mask_fingerprint(masque)),
    grille = list(crs = "EPSG:2154", resolution_m = terra::res(gradients)[1],
                  nb_colonnes = terra::ncol(gradients), nb_lignes = terra::nrow(gradients),
                  xmin = e$xmin, ymax = e$ymax),
    producteur = list(nom = "sylvostation",
                      version = as.character(utils::packageVersion("sylvostation")),
                      commit = as.character(commit)),
    date_calcul = format(as.POSIXct(date_calcul), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    validation = list(
      statut = .statut_contrat(accord_cle, critere, synthetic),
      accord_cle = list(valeur = accord_cle, critere = critere),
      part_extrapolee = part_extrapolee),
    bandes = bandes)
  if (isTRUE(attr(commit, "modifie"))) x$producteur$modifie <- TRUE
  if (is.character(masque)) x$masque$fichier <- basename(masque)
  writeLines(jsonlite::toJSON(x, auto_unbox = TRUE, na = "null", digits = NA, pretty = TRUE),
             path, useBytes = TRUE)
  invisible(path)
}

.statut_contrat <- function(accord_cle, critere, synthetic) {
  if (!isTRUE(synthetic) && accord_cle >= critere) "valide" else "non_valide"
}

# Balises GDAL a poser dans les GeoTIFF : posees sur le SpatRaster en memoire avant
# l'ecriture, les pilotes GTiff et COG les gardent (terra::metags()).
.balises_contrat <- function(commit, statut) {
  c(VALIDATION_STATUT = if (statut == "valide") "VALIDE" else "NON VALIDE",
    PRODUCTEUR = "sylvostation", COMMIT = commit, SCHEMA = "station-gradients-v1",
    SCHEMA_VERSION = "1")
}
