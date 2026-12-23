# Gradient hydrique (mission 019, ADR 0006) : dictionnaire IFN des codes de texture,
# granulometrie representative (soiltexture), reserve utile par euptf2, indice de
# contrainte hydrique BILJOU (biljouR) sur climat SAFRAN.

#' Lire le dictionnaire IFN des codes de texture
#'
#' Lit l'extrait du fichier `metadonnees.csv` des données brutes de l'IFN (archive
#' `export_dataifn_2005_2025.zip`, Licence Ouverte 2.0) qui définit les modalités des
#' unités `TEXT` (campagnes 2005-2016) et `TEXT1` (campagnes 2017 et suivantes),
#' utilisées par les colonnes `TEXT1` et `TEXT2` d'`ECOLOGIE` (`docs/referentiels.md`,
#' § 22). Chaque code 1 à 9 y est défini par une liste d'abréviations de classes de
#' texture (par exemple `4` : « Ls, Lsa, Lms, Lls : limon dominant + sable »). Les
#' abréviations sont lues dans la définition (texte avant « : »), jamais recopiées à
#' la main.
#'
#' Les abréviations sont celles du **triangle de l'Aisne** (Jamagne, 1967 ; classes de
#' `soiltexture::TT.get("FR.AISNE.TT")`) : les 15 classes de ce triangle y figurent
#' chacune une fois, et les codes 1 à 9 en forment une partition. L'IFN ne nomme pas
#' le triangle : l'identification est faite par les abréviations. Une abréviation
#' n'appartient pas au triangle de l'Aisne : `Als` (code 8, « argile limono-sableuse »
#' du triangle du GEPPA) ; elle est rendue dans `hors_triangle`.
#'
#' @param path Chemin de l'extrait (par défaut `inst/extdata/ifn_texture_dictionnaire.csv`).
#' @param unite `"TEXT1"` (2017 et suivantes, avec le code `H`) ou `"TEXT"` (2005-2016).
#' @return Un `data.frame` : `unite`, `campagnes`, `code`, `libelle`, `definition`,
#'   `classes` (abréviations en majuscules, séparées par des virgules), `classes_aisne`
#'   (celles du triangle de l'Aisne), `hors_triangle`. Codes `0` (absence de terre fine)
#'   et `H` (texture organique) : classes vides.
#' @examples
#' read_texture_dictionary()[, c("code", "libelle", "classes_aisne")]
#' @export
read_texture_dictionary <- function(path = system.file("extdata", "ifn_texture_dictionnaire.csv",
                                                       package = "sylvostation"),
                                    unite = c("TEXT1", "TEXT")) {
  unite <- match.arg(unite)
  if (!nzchar(path) || !file.exists(path)) {
    stop("Dictionnaire IFN des textures introuvable : ", path, call. = FALSE)
  }
  d <- utils::read.delim(path, sep = ";", colClasses = "character", encoding = "UTF-8")
  requis <- c("unite", "campagnes", "code", "libelle", "definition")
  if (!all(requis %in% names(d))) {
    stop("Dictionnaire : colonnes manquantes : ",
         paste(setdiff(requis, names(d)), collapse = ", "), call. = FALSE)
  }
  d <- d[d$unite == unite, requis, drop = FALSE]
  aisne <- .AISNE_CLASSES
  cls <- lapply(d$definition, function(def) {
    if (!grepl(":", def, fixed = TRUE)) return(character(0))
    # espaces insecables (U+00A0) avant le deux-points dans metadonnees.csv
    toupper(trimws(strsplit(sub(":.*$", "", def), ",", fixed = TRUE)[[1]],
                   whitespace = "[\\h\\v]"))
  })
  d$classes <- vapply(cls, paste, character(1), collapse = ",")
  d$classes_aisne <- vapply(cls, function(x) paste(x[x %in% aisne], collapse = ","), character(1))
  d$hors_triangle <- vapply(cls, function(x) paste(x[!x %in% aisne], collapse = ","), character(1))
  attr(d, "source") <- paste("IGN, Inventaire forestier national, donnees brutes,",
                             "metadonnees.csv (export du 2026-10-07), Licence Ouverte 2.0")
  rownames(d) <- NULL
  d
}

# Classes du triangle de l'Aisne, abreviations de soiltexture::TT.get("FR.AISNE.TT").
.AISNE_CLASSES <- c("ALO", "A", "AL", "AS", "LA", "LAS", "LSA", "SA", "LM", "LMS", "LS",
                    "SL", "S", "LL", "LLS")

# Aire signee et centre de gravite d'un polygone (coordonnees cartesiennes x, y).
.aire_centre <- function(x, y) {
  x2 <- c(x[-1], x[1])
  y2 <- c(y[-1], y[1])
  cr <- x * y2 - x2 * y
  a <- sum(cr) / 2
  c(aire = abs(a), cx = sum((x + x2) * cr) / (6 * a), cy = sum((y + y2) * cr) / (6 * a))
}

#' Granulométrie représentative d'un code de texture IFN
#'
#' Pour chaque code de texture IFN, rend les pourcentages d'argile (< 2 µm), de limon
#' (2-50 µm) et de sable (50-2000 µm) du **centre de gravité** de la réunion des
#' polygones de ses classes dans le triangle de l'Aisne (`soiltexture`,
#' `FR.AISNE.TT`, mêmes limites granulométriques que les fonctions de pédotransfert
#' `euptf2`). Le centre de la réunion est la moyenne des centres des classes pondérée
#' par leur aire ; il est calculé dans le plan (argile, limon), image affine du
#' triangle, qui conserve centres et rapports d'aires. Les classes hors du triangle
#' (`Als`, code 8) ne sont pas comptées (colonne `hors_triangle`).
#'
#' C'est une valeur **représentative**, pas une mesure : la texture IFN est estimée au
#' toucher et la classe couvre une plage (voir `aire`, part du triangle couverte).
#'
#' @param code Vecteur de codes de texture IFN (`"0"` à `"9"`, `"H"`).
#' @param dictionnaire Résultat de [read_texture_dictionary()].
#' @return Un `data.frame`, une ligne par élément de `code` : `code`, `argile`, `limon`,
#'   `sable` (%), `classes` (classes de l'Aisne retenues), `hors_triangle`, `aire`
#'   (part de l'aire du triangle). `NA` pour `0`, `H`, un code vide ou inconnu.
#' @examples
#' texture_to_psd(c("1", "4", "6", "9", "H"))
#' @export
texture_to_psd <- function(code, dictionnaire = read_texture_dictionary()) {
  if (!requireNamespace("soiltexture", quietly = TRUE)) {
    stop("Le paquet `soiltexture` est requis (install.packages(\"soiltexture\")).",
         call. = FALSE)
  }
  tt <- soiltexture::TT.get("FR.AISNE.TT")
  pts <- tt$tt.points
  poly <- lapply(tt$tt.polygons, function(p) .aire_centre(pts$CLAY[p$points], pts$SILT[p$points]))
  code <- toupper(trimws(as.character(code)))
  ligne <- function(k) {
    vide <- data.frame(code = k, argile = NA_real_, limon = NA_real_, sable = NA_real_,
                       classes = NA_character_, hors_triangle = NA_character_,
                       aire = NA_real_, stringsAsFactors = FALSE)
    i <- match(k, dictionnaire$code)
    if (is.na(k) || is.na(i) || !nzchar(dictionnaire$classes_aisne[i])) return(vide)
    cl <- strsplit(dictionnaire$classes_aisne[i], ",", fixed = TRUE)[[1]]
    m <- do.call(rbind, poly[cl])
    a <- m[, "aire"]
    cx <- sum(a * m[, "cx"]) / sum(a)
    cy <- sum(a * m[, "cy"]) / sum(a)
    data.frame(code = k, argile = 100 * cx, limon = 100 * cy, sable = 100 * (1 - cx - cy),
               classes = dictionnaire$classes_aisne[i],
               hors_triangle = dictionnaire$hors_triangle[i],
               aire = sum(a) / 0.5, stringsAsFactors = FALSE)
  }
  out <- do.call(rbind, lapply(code, ligne))
  rownames(out) <- NULL
  out
}

# Charge en elements grossiers (CAILLOUX) : fraction du volume au centre de la classe
# IFN (unites 1/10PCT et 1/10PCT_X de metadonnees.csv) : 0 = moins de 5 % -> 0,025 ;
# k = 1..9 -> k/10 ; 10 = plus de 95 % -> 0,975 ; X = absence -> 0 ; vide -> 0.
.cailloux_frac <- function(x) {
  x <- toupper(trimws(as.character(x)))
  k <- suppressWarnings(as.numeric(x))
  f <- ifelse(is.na(k), 0, ifelse(k <= 0, 0.025, ifelse(k >= 10, 0.975, k / 10)))
  f[x %in% "X"] <- 0
  f
}

# Couches d'une placette : epaisseurs (cm), codes et profondeurs moyennes (cm).
# PROF1 = profondeur de l'horizon superieur, PROF2 = profondeur de sondage (dm).
# Sol homogene : TEXT1 = 0 ou vide, PROF1 vide (IGN_DB_doc_ecologie.pdf, p. 6).
.couches_sol <- function(pl) {
  col <- function(v) {
    if (v %in% names(pl)) toupper(trimws(as.character(pl[[v]])))
    else rep(NA_character_, nrow(pl))
  }
  p1 <- suppressWarnings(as.numeric(col("PROF1"))) * 10
  p2 <- suppressWarnings(as.numeric(col("PROF2"))) * 10
  t1 <- col("TEXT1")
  t2 <- col("TEXT2")
  t1[t1 %in% ""] <- NA_character_
  t2[t2 %in% ""] <- NA_character_
  deux <- !is.na(p1) & !is.na(t1)
  obs <- col("OBSPEDO")
  data.frame(
    ep_haut = ifelse(deux, p1, 0),
    ep_bas = p2 - ifelse(deux, p1, 0),
    z_haut = ifelse(deux, p1 / 2, NA_real_),
    z_bas = ifelse(deux, (p1 + p2) / 2, p2 / 2),
    code_haut = ifelse(deux, t1, NA_character_),
    code_bas = t2,
    cail = .cailloux_frac(col("CAILLOUX")),
    sans_fosse = obs %in% c("5", "X") | is.na(p2) | is.na(t2),
    organique = t1 %in% "H" | t2 %in% "H",
    caillouteux = obs %in% "R",
    stringsAsFactors = FALSE)
}

# Paquet disponible ? (enveloppe de requireNamespace, remplacable dans les tests)
.has_pkg <- function(pkg) requireNamespace(pkg, quietly = TRUE)

# Prediction ponctuelle euptf2 d'une cible (FC_2, FC, WP) ; les objets ranger sont lus
# par utils::data(package =) : euptfFun() exige le paquet attache et ecrit dans
# l'environnement global.
.euptf_pred <- function(cible, ptf, df) {
  e <- new.env(parent = emptyenv())
  nom <- paste(cible, ptf, sep = "_")
  utils::data(list = nom, package = "euptf2", envir = e)
  suppressWarnings(euptf2::ptfFun.pred(e[[nom]], df))
}

# Eau disponible (cm3/cm3) par euptf2 pour des (code, profondeur moyenne cm), calculee
# comme difference de fonctions ponctuelles (README d'euptf2) : AWC_2 = FC_2 - WP
# (pF 2,0 - 4,2), AWC = FC - WP (pF 2,5 - 4,2).
# PTF01 : predicteurs USSAND, USSILT, USCLAY, DEPTH_M (which_PTF(), verifie le 2026-11-17).
.euptf_awc <- function(code, z, cible, ptf, psd) {
  out <- rep(NA_real_, length(code))
  zero <- code %in% "0"
  out[zero] <- 0
  i <- match(code, psd$code)
  ok <- !is.na(i) & !is.na(psd$argile[i]) & !is.na(z)
  if (!any(ok)) return(out)
  df <- data.frame(USSAND = psd$sable[i[ok]], USSILT = psd$limon[i[ok]],
                   USCLAY = psd$argile[i[ok]], DEPTH_M = z[ok])
  fc <- if (cible == "AWC_2") "FC_2" else "FC"
  out[ok] <- .euptf_pred(fc, ptf, df) - .euptf_pred("WP", ptf, df)
  out
}

#' Réserve utile par la texture IFN : euptf2, contre-vérifiée par Bruand et al. (2004)
#'
#' Chaîne de l'ADR 0006 : code de texture IFN ([read_texture_dictionary()]) →
#' granulométrie représentative ([texture_to_psd()]) → eau disponible par la fonction
#' de pédotransfert européenne `euptf2` (Szabó, Weynants et Weber 2021, *Geoscientific
#' Model Development* 14 : 151-175 ; PTF01 : sable, limon, argile et profondeur) →
#' réserve utile `ru_mm` = somme sur les deux horizons de l'eau disponible × épaisseur,
#' réduite par la charge en éléments grossiers.
#'
#' * **Eau disponible** : `cible = "AWC_2"` (défaut) = θ à -100 cm (pF 2,0) moins θ à
#'   -15 000 cm (pF 4,2), comme la colonne « défaut » de Bruand et al. ; `"AWC"` :
#'   capacité au champ à -330 cm (pF 2,5). Calculée comme **différence des fonctions
#'   ponctuelles** `FC_2` (ou `FC`) et `WP`, comme le recommande le README d'`euptf2`,
#'   et non par la fonction `AWC_2` directe. Profondeur `DEPTH_M` : milieu de l'horizon.
#' * **Horizons** : `PROF1` (horizon supérieur, dm) et `PROF2` (profondeur de sondage,
#'   dm) ; sol homogène (`TEXT1` 0 ou vide, `PROF1` vide) : un seul horizon `TEXT2`.
#' * **Cailloux** : `CAILLOUX` en dixièmes du volume, pris au centre de la classe IFN
#'   (`0` = moins de 5 % → 2,5 % ; `10` = plus de 95 % → 97,5 % ; `X` = absence).
#' * **Cas particuliers** : sans fosse (`OBSPEDO` 5 ou X), sans `PROF2` ou `TEXT2` : `NA` ;
#'   horizon organique (`H`) : `NA` (non modélisé) ; `OBSPEDO` R (horizon entièrement
#'   caillouteux) : 0 ; code `0` (absence de terre fine) : 0 pour l'horizon.
#'
#' **Deux sources** : `ru_euptf2_mm` (chaîne ci-dessus) et `ru_bruand_mm`, calculée avec
#' les mêmes épaisseurs et cailloux et les coefficients de [ru_coefficients()] (Bruand
#' et al. 2004, colonne défaut, horizon A pour `TEXT1`, horizons E, B, C pour `TEXT2`).
#' `ru_mm` reprend celle de `ru_source` (`"euptf2"` par défaut, décision de
#' l'orchestrateur du 2026-11-17) ; `ecart_mm` = `ru_euptf2_mm` - `ru_bruand_mm`. Avec
#' `ru_source = "bruand2004"`, `euptf2` et `soiltexture` ne sont pas requis (colonnes
#' `euptf2` à `NA` s'ils manquent).
#'
#' `ru_verifie` (attribut) vaut `TRUE` seulement si la chaîne est entièrement sourcée :
#' dictionnaire IFN lu, classes identifiées dans le triangle de l'Aisne, `euptf2`
#' appelé. La colonne `texture_partielle` signale les placettes dont un code comporte
#' une classe hors du triangle (`Als`, code 8), non représentée dans la granulométrie.
#'
#' @param pl Tableau des placettes (`ifn$placettes` de [load_ifn()], `sf` accepté) avec
#'   `PROF1`, `PROF2`, `TEXT1`, `TEXT2`, `CAILLOUX`, `OBSPEDO` (en caractères).
#' @param ru_source Source de `ru_mm` : `"euptf2"` (défaut) ou `"bruand2004"`.
#' @param cible `"AWC_2"` (pF 2,0, défaut) ou `"AWC"` (pF 2,5).
#' @param ptf Fonction de pédotransfert `euptf2` (`"PTF01"` : granulométrie et profondeur).
#' @param dictionnaire Résultat de [read_texture_dictionary()].
#' @return Un `data.frame` (une ligne par placette, `id_placette` si présent) :
#'   `ep_haut_cm`, `ep_bas_cm`, `code_haut`, `code_bas`, `cailloux`, `awc_haut`,
#'   `awc_bas` (cm3/cm3), `ru_euptf2_mm`, `ru_bruand_mm`, `ru_mm`, `ecart_mm`,
#'   `texture_partielle`. Attributs `ru_verifie`, `ru_source`, `source`, `cible`, `ptf`.
#' @examples
#' \donttest{
#' if (all(vapply(c("euptf2", "soiltexture", "ranger"), requireNamespace, TRUE,
#'                quietly = TRUE))) {
#'   ifn <- load_ifn(system.file("extdata", package = "sylvostation"),
#'                   files = c("PLACETTE", "ECOLOGIE"))
#'   ru <- ru_from_texture(ifn$placettes)
#'   summary(ru$ru_mm)
#' }
#' }
#' @export
ru_from_texture <- function(pl, ru_source = c("euptf2", "bruand2004"),
                            cible = c("AWC_2", "AWC"), ptf = "PTF01",
                            dictionnaire = read_texture_dictionary()) {
  ru_source <- match.arg(ru_source)
  cible <- match.arg(cible)
  if (!is.data.frame(pl)) stop("`pl` doit \u00eatre un tableau de placettes.", call. = FALSE)
  paquets <- c("euptf2", "ranger", "soiltexture")
  manque <- paquets[!vapply(paquets, .has_pkg, logical(1))]
  if (ru_source == "euptf2" && length(manque)) {
    stop("Paquet(s) requis : ", paste(manque, collapse = ", "),
         " (euptf2 : remotes::install_github(\"tkdweber/euptf2\")).", call. = FALSE)
  }
  avec_euptf <- !length(manque)
  if (!is.character(ptf) || length(ptf) != 1L || !grepl("^PTF[0-9]{2}$", ptf)) {
    stop("`ptf` doit \u00eatre de la forme \"PTF01\".", call. = FALSE)
  }
  if (inherits(pl, "sf")) pl <- sf::st_drop_geometry(pl)
  c0 <- .couches_sol(pl)
  codes <- unique(stats::na.omit(c(c0$code_haut, c0$code_bas)))
  if (avec_euptf) {
    psd <- texture_to_psd(codes, dictionnaire)
    awc_h <- .euptf_awc(c0$code_haut, c0$z_haut, cible, ptf, psd)
    awc_b <- .euptf_awc(c0$code_bas, c0$z_bas, cible, ptf, psd)
  } else {
    awc_h <- awc_b <- rep(NA_real_, nrow(c0))
  }
  awc_h[c0$ep_haut == 0] <- 0
  ru <- (c0$ep_haut * awc_h + c0$ep_bas * awc_b) * 10 * (1 - c0$cail)  # cm x cm3/cm3 x 10 = mm

  b <- ru_coefficients()
  coef <- function(code, tab) unname(tab[code])
  bh <- ifelse(c0$ep_haut == 0, 0, coef(c0$code_haut, b$haut))
  bb <- coef(c0$code_bas, b$bas)
  rub <- (c0$ep_haut * bh + c0$ep_bas * bb) * (1 - c0$cail)

  na <- c0$sans_fosse | c0$organique
  ru[na] <- NA_real_
  rub[na] <- NA_real_
  ru[c0$caillouteux] <- 0
  rub[c0$caillouteux] <- 0

  hors <- dictionnaire$code[nzchar(dictionnaire$hors_triangle)]
  out <- data.frame(
    ep_haut_cm = c0$ep_haut, ep_bas_cm = c0$ep_bas,
    code_haut = c0$code_haut, code_bas = c0$code_bas, cailloux = c0$cail,
    awc_haut = ifelse(c0$ep_haut == 0, NA_real_, awc_h), awc_bas = awc_b,
    ru_euptf2_mm = ru, ru_bruand_mm = rub,
    ru_mm = if (ru_source == "euptf2") ru else rub, ecart_mm = ru - rub,
    texture_partielle = c0$code_haut %in% hors | c0$code_bas %in% hors,
    stringsAsFactors = FALSE)
  if ("id_placette" %in% names(pl)) out <- cbind(id_placette = pl$id_placette, out)
  dico_ok <- !is.null(attr(dictionnaire, "source")) &&
    setequal(unlist(strsplit(dictionnaire$classes_aisne[nzchar(dictionnaire$classes_aisne)], ",")),
             .AISNE_CLASSES)
  attr(out, "ru_verifie") <- isTRUE(dico_ok)
  attr(out, "ru_source") <- ru_source
  attr(out, "cible") <- cible
  attr(out, "ptf") <- ptf
  attr(out, "source") <- paste0(
    "Dictionnaire IFN (metadonnees.csv) ; triangle de l'Aisne (soiltexture, FR.AISNE.TT), ",
    "centre de gravite des classes ; euptf2 ", ptf, " ", cible, " = ",
    if (cible == "AWC_2") "FC_2" else "FC", " - WP (Szabo et al. 2021) ; ",
    "Bruand et al. 2004 ; ru_mm = ", ru_source)
  out
}

# Mailles SAFRAN (SIM2) : centres en Lambert II etendu (LAMBX, LAMBY en hm, EPSG:27572),
# rendus en Lambert-93 (x = est, y = nord).
.mailles_safran <- function(safran) {
  # unique() sur le data.frame passait par Map() : plus de 10 Go pour 23 millions de lignes
  # (mission 043). Meme resultat : premiere occurrence de chaque couple, dans l'ordre.
  cle <- suppressWarnings(as.numeric(safran$LAMBX)) * 1e5 + suppressWarnings(as.numeric(safran$LAMBY))
  m <- safran[!duplicated(cle), c("LAMBX", "LAMBY"), drop = FALSE]
  m <- m[stats::complete.cases(m), , drop = FALSE]
  p <- sf::st_as_sf(data.frame(m, x = m$LAMBX * 100, y = m$LAMBY * 100),
                    coords = c("x", "y"), crs = 27572)
  xy <- sf::st_coordinates(sf::st_transform(p, 2154))
  data.frame(maille = paste(m$LAMBX, m$LAMBY, sep = "_"), LAMBX = m$LAMBX, LAMBY = m$LAMBY,
             x = xy[, 1], y = xy[, 2], stringsAsFactors = FALSE)
}

# Maille la plus proche de chaque point (x = est, y = nord, Lambert-93) ; NA au-dela de
# la demi-diagonale d'une maille de 8 km (point hors de la grille fournie).
.maille_proche <- function(x, y, mailles, dmax = 8000 * sqrt(2) / 2 + 1) {
  .maille_proche_vec(x, y, mailles, dmax)   # vectorise (mission 028) : meme resultat
}

# ATTENTION : cette fonction REECRIT les internes de biljouR 0.1.0 (boucle d'etat de
# `biljou_run()`). Elle n'est valable que pour `biljou_soil(ewm = r)`, un sol a UNE couche
# sans macroporosite. Garde-fou : les tests la comparent a `biljou_run()` (sautes si biljouR
# est absent) et un test echoue si biljouR n'est plus en version 0.1.0 : il faut alors
# reverifier la boucle contre la nouvelle version avant de changer ce test.
# Coeur BILJOU vectorise (mission 028). Meme bilan que `biljouR::biljou_run()` pour un sol
# a UNE couche (`biljou_soil(ewm = r)`, sans macroporosite), mais toutes les colonnes
# (couples profil de PET x reserve utile) avancent ensemble, jour par jour, au lieu d'une
# passe de 11 000 jours par colonne. Les fonctions de `biljouR` (interception, transpiration,
# sous-bois, LAI) sont appelees telles quelles, une fois, sur la serie entiere ; seule la
# boucle d'etat (reserve du sol) est ecrite ici, avec les memes operations dans le meme ordre
# (egalite a l'arrondi pres, testee contre `.biljou_ru_ref()`). Les sommes annuelles passent
# par `colSums()` comme `sum()` (accumulateur etendu).
#   meteo    : data.frame de `biljouR::safran_to_meteo()` (date, doy, rain, pet), tri par date ;
#   PET      : matrice (jours x profils) d'ETP, ou NULL (colonne `meteo$pet`) ;
#   prof_idx : profil de PET de chaque colonne ;  ewm : reserve utile (mm > 0) de chaque colonne ;
#   RAIN     : matrice (jours x series) de pluie, ou NULL (colonne `meteo$rain`), mission 033 :
#              une serie de pluie par point du reseau interpole ; rain_idx : serie de chaque colonne.
# Rend une matrice (colonnes x is, nj, n) comme `.biljou_ru()`.
.biljou_cols <- function(meteo, PET = NULL, prof_idx = NULL, ewm, param, chunk = 200L,
                         RAIN = NULL, rain_idx = NULL) {
  rew_c <- 0.4; k <- 0.5; et_max_ratio <- 1.2; wet <- 0.2   # defauts de biljou_run()
  nd <- nrow(meteo)
  np <- length(ewm)
  out <- matrix(NA_real_, np, 3, dimnames = list(NULL, c("is", "nj", "n")))
  if (!np) return(out)
  if (is.null(PET)) PET <- matrix(meteo$pet, ncol = 1L)
  if (is.null(prof_idx)) prof_idx <- rep(1L, np)
  if (is.null(RAIN)) RAIN <- matrix(meteo$rain, ncol = 1L)
  if (is.null(rain_idx)) rain_idx <- rep(1L, np)
  if (anyNA(RAIN) || anyNA(PET) || any(!is.finite(ewm)) || any(ewm <= 0)) {
    stop("BILJOU : pluie, ETP ou r\u00e9serve utile manquante ou non positive.", call. = FALSE)
  }
  ft <- match.arg(param$forest_type, c("broadleaved", "coniferous"))
  doy <- if ("doy" %in% names(meteo)) meteo$doy else as.integer(format(as.Date(meteo$date), "%j"))
  year <- if (inherits(meteo$date, "Date")) as.integer(format(meteo$date, "%Y")) else rep(1L, nd)
  lai <- biljouR::biljou_lai(doy, param$lai_max, ft, param$budburst, param$leaf_fall)
  # interception par serie de pluie (rainfall_interception() n'accepte qu'un vecteur)
  INTER <- vapply(seq_len(ncol(RAIN)), function(j) {
    biljouR::rainfall_interception(RAIN[, j], lai, ft, k = k)
  }, numeric(nd))
  INTER <- matrix(INTER, nd)
  TF <- RAIN - INTER
  ip <- if (ft == "broadleaved" && !is.null(param$budburst)) {
    doy >= param$budburst & doy <= param$leaf_fall
  } else rep(TRUE, nd)
  ipi <- cumsum(ip)                  # rang du jour dans la saison
  yr_ip <- year[ip]
  ans <- sort(unique(yr_ip))
  if (!length(ans)) return(out)
  for (d0 in seq(1L, np, by = chunk)) {
    cols <- d0:min(np, d0 + chunk - 1L)
    nc <- length(cols)
    P <- PET[, prof_idx[cols], drop = FALSE]
    inter <- INTER[, rain_idx[cols], drop = FALSE]
    tf_t <- t(TF[, rain_idx[cols], drop = FALSE])
    in_t <- t(inter)
    tp0 <- t(matrix(pmax(0, biljouR::potential_transpiration(P, lai) - wet * inter), nd))
    eu0 <- t(biljouR::potential_understorey_evap(P, lai, k = k))
    cap <- t(et_max_ratio * P)
    w <- ewm[cols]
    ew <- w * 1
    SWD <- matrix(0, sum(ip), nc)
    NJ <- matrix(0, sum(ip), nc)
    for (t in seq_len(nd)) {
      rb <- ew / w
      low <- rb < rew_c
      tp <- tp0[, t]
      eu <- eu0[, t]
      if (any(low)) {
        f <- rb[low] / rew_c
        tp[low] <- tp[low] * f
        eu[low] <- eu[low] * f
      }
      eu <- pmax(0, eu)
      dry <- tp + eu
      it <- in_t[, t]
      sc <- (dry + it > cap[, t]) & dry > 0
      if (any(sc)) {
        s <- pmax(0, cap[sc, t] - it[sc]) / dry[sc]
        tp[sc] <- tp[sc] * s
        eu[sc] <- eu[sc] * s
      }
      ew <- ew + pmin(tf_t[, t], w - ew)    # infiltration (une couche)
      eut <- pmin(eu, ew)
      ew <- ew - eut
      ok <- tp > 1e-12 & ew > 1e-12          # prelevement racinaire (une couche)
      if (any(ok)) ew[ok] <- ew[ok] - pmin(tp[ok], ew[ok])
      if (ip[t]) {
        SWD[ipi[t], ] <- pmax(0, rew_c * w - ew)
        NJ[ipi[t], ] <- (ew / w) < rew_c
      }
    }
    IS <- NJs <- matrix(NA_real_, length(ans), nc)
    for (a in seq_along(ans)) {
      r <- which(yr_ip == ans[a])
      IS[a, ] <- colSums(SWD[r, , drop = FALSE]) / w / rew_c
      NJs[a, ] <- colSums(NJ[r, , drop = FALSE])
    }
    out[cols, "is"] <- apply(IS, 2, mean)
    out[cols, "nj"] <- apply(NJs, 2, mean)
    out[cols, "n"] <- length(ans)
  }
  out
}

# Indices BILJOU moyens (sur les annees) pour une meteo et des reserves utiles.
.biljou_ru <- function(meteo, ru, param) {
  out <- matrix(NA_real_, length(ru), 3, dimnames = list(NULL, c("is", "nj", "n")))
  ok <- !is.na(ru) & ru > 0
  if (any(ok)) out[ok, ] <- .biljou_cols(meteo, NULL, NULL, ru[ok], param)
  out
}

.SENS_HYDRIQUE <- "plus haut = plus humide"

#' Gradient hydrique : indice de contrainte hydrique BILJOU sur climat SAFRAN
#'
#' Calcule, avec le modèle de bilan hydrique journalier BILJOU (paquet `biljouR`,
#' Granier et al. 1999), l'indice de contrainte hydrique `Istress` (définition de
#' l'outil en ligne de l'INRAE : somme sur les jours de stress de (0,4 - REW) / 0,4) et
#' le nombre de jours de stress `NJstress` (REW < 0,4), en moyenne annuelle, à partir de
#' la réserve utile et du climat journalier SAFRAN (SIM2, Météo-France, maille 8 km).
#' Le gradient hydrique devient cet indice ; la réserve utile en est une entrée
#' (ADR 0006).
#'
#' * **Placettes** (`x` = `sf` de points en EPSG:2154 avec la colonne `ru_col`) : avec
#'   `interpolation = "bilineaire"` (défaut, mission 033), les séries journalières
#'   (`PRELIQ`, `PRENEI`, `ETP`) sont interpolées bilinéairement entre les centres des
#'   mailles SAFRAN, lues au point publié ([safran_weights()]) ; avec `"proche"`, le
#'   point prend la série de la maille la plus proche (avant 033). Les deux sont des
#'   variables larges (champ lissé à 8 km), croisables avec l'IFN :
#'   [assert_no_fine_extract_on_ifn()] est appelée avec `coarse_safran`. Un calcul BILJOU
#'   par couple (série, réserve utile). `maille_safran` reste la maille la plus proche.
#' * **Grille** (`x` = `SpatRaster` de réserve utile en mm, EPSG:2154) : pour chaque
#'   maille SAFRAN (la plus proche, quelle que soit `interpolation`), l'indice est calculé
#'   sur une suite de réserves utiles (pas `pas_ru`) puis interpolé linéairement pour
#'   chaque pixel (descente d'échelle par la réserve utile).
#' * **Sens** : `grad_hydrique` est orienté « plus haut = plus humide » dans les deux
#'   modes (attribut `sens`) : `-is_biljou` en mode nominal, la réserve utile en repli.
#' * **Repli** : sans `safran` ou sans le paquet `biljouR`, l'indice vaut `NA` et
#'   `grad_hydrique` reprend la réserve utile ; l'attribut `methode` vaut `"repli_ru"`
#'   et la raison est dans l'attribut `repli` (avertissement émis).
#' * Une réserve utile nulle ou absente donne un indice `NA` (BILJOU exige un réservoir
#'   positif).
#'
#' Paramètres de végétation **provisoires** (mission 019) : `lai_max = 6`, feuillus,
#' débourrement au jour 110 et chute des feuilles au jour 300 (valeurs de l'exemple de
#' `biljouR`) ; ils sont à mesurer par comparaison à l'humidité bioindiquée, et à geler
#' avant la phase 1.
#'
#' @param x `sf` de points (EPSG:2154) ou `SpatRaster` de réserve utile (EPSG:2154).
#' @param safran `data.frame` SIM2 quotidien (colonnes `LAMBX`, `LAMBY`, `DATE`
#'   AAAAMMJJ, `PRELIQ`, `PRENEI`, `ETP` en mm, noms des fichiers `QUOT_SIM2_AAAA.csv.gz`
#'   de meteo.data.gouv.fr ; suffixe `_Q` accepté) ou `NULL`.
#' @param ru_col Colonne de réserve utile (mm) de `x` (points).
#' @param annees Années à garder (`NULL` : toutes).
#' @param lai_max,forest_type,budburst,leaf_fall Paramètres de [biljouR::biljou_run()].
#' @param pas_ru Pas (mm) de la suite de réserves utiles pour une grille.
#' @param interpolation `"bilineaire"` (défaut) ou `"proche"` (points seulement).
#' @return Points : `x` avec `maille_safran`, `is_biljou`, `nj_stress`, `n_annees`,
#'   `grad_hydrique` (= `-is_biljou`, ou la réserve utile en repli). Grille :
#'   `SpatRaster` à trois couches `is_biljou`, `nj_stress`, `grad_hydrique`. Attributs
#'   `methode` (`"biljou"` ou `"repli_ru"`), `sens`, `parametres`.
#' @examples
#' \donttest{
#' s <- utils::read.csv2(system.file("extdata", "safran_sim2_extrait.csv",
#'                                   package = "sylvostation"))
#' m <- s[1, c("LAMBX", "LAMBY")]
#' xy <- sf::st_coordinates(sf::st_transform(sf::st_as_sf(data.frame(x = m$LAMBX * 100,
#'   y = m$LAMBY * 100), coords = c("x", "y"), crs = 27572), 2154))
#' p <- sf::st_as_sf(data.frame(id = 1:2, ru_mm = c(60, 150), x = xy[1], y = xy[2]),
#'                   coords = c("x", "y"), crs = 2154)
#' hydric_stress(p, s)
#' }
#' @export
hydric_stress <- function(x, safran = NULL, ru_col = "ru_mm", annees = NULL,
                          lai_max = 6, forest_type = "broadleaved",
                          budburst = 110, leaf_fall = 300, pas_ru = 10,
                          interpolation = c("bilineaire", "proche")) {
  interpolation <- match.arg(interpolation)
  param <- list(lai_max = lai_max, forest_type = forest_type, budburst = budburst,
                leaf_fall = leaf_fall, statut = "provisoire (mission 019)")
  grille <- inherits(x, "SpatRaster")
  if (!grille && !inherits(x, "sf")) {
    stop("`x` doit \u00eatre un sf de points ou un SpatRaster de r\u00e9serve utile.", call. = FALSE)
  }
  assert_crs_2154(x)
  if (!grille) {
    if (!ru_col %in% names(x)) stop("Colonne `", ru_col, "` absente de `x`.", call. = FALSE)
    assert_no_fine_extract_on_ifn(x, "coarse_safran")
  }

  raison <- NULL
  if (is.null(safran)) raison <- "climat SAFRAN absent"
  else if (!.has_pkg("biljouR")) raison <- "paquet biljouR absent"
  if (!is.null(raison)) {
    warning("Gradient hydrique en repli sur la r\u00e9serve utile : ", raison, ".", call. = FALSE)
    if (grille) {
      out <- c(x * NA, x * NA, x)
      names(out) <- c("is_biljou", "nj_stress", "grad_hydrique")
    } else {
      out <- x
      out$maille_safran <- NA_character_
      out$is_biljou <- NA_real_
      out$nj_stress <- NA_real_
      out$n_annees <- NA_real_
      out$grad_hydrique <- x[[ru_col]]
    }
    attr(out, "methode") <- "repli_ru"
    attr(out, "sens") <- .SENS_HYDRIQUE
    attr(out, "repli") <- raison
    attr(out, "parametres") <- param
    return(out)
  }

  requis <- c("LAMBX", "LAMBY", "DATE", "PRELIQ_Q", "PRENEI_Q", "ETP_Q")
  if (is.data.frame(safran)) {
    # fichiers QUOT_SIM2_AAAA.csv.gz de meteo.data.gouv.fr : PRELIQ, PRENEI, ETP (sans _Q)
    for (v in c("PRELIQ", "PRENEI", "ETP")) {
      if (!paste0(v, "_Q") %in% names(safran) && v %in% names(safran)) {
        names(safran)[names(safran) == v] <- paste0(v, "_Q")
      }
    }
  }
  if (!is.data.frame(safran) || !all(requis %in% names(safran))) {
    stop("`safran` doit avoir les colonnes : ", paste(requis, collapse = ", "), ".",
         call. = FALSE)
  }
  safran <- as.data.frame(safran)
  for (v in setdiff(requis, "DATE")) safran[[v]] <- suppressWarnings(as.numeric(safran[[v]]))
  if (!is.null(annees)) {
    safran <- safran[as.integer(substr(as.character(safran$DATE), 1, 4)) %in% annees, , drop = FALSE]
    if (!nrow(safran)) stop("Aucune journ\u00e9e SAFRAN pour les ann\u00e9es demand\u00e9es.", call. = FALSE)
  }
  mailles <- .mailles_safran(safran)
  cle <- paste(safran$LAMBX, safran$LAMBY, sep = "_")
  meteo_de <- function(m) {
    s <- safran[cle == m, , drop = FALSE]
    biljouR::safran_to_meteo(s, cols = list(date = "DATE", rain_liq = "PRELIQ_Q",
                                            rain_sol = "PRENEI_Q", pet = "ETP_Q"))
  }

  if (!grille) {
    xy <- sf::st_coordinates(x)  # x = est, y = nord
    ma <- .maille_proche(xy[, 1], xy[, 2], mailles)
    ru <- as.numeric(x[[ru_col]])
    res <- matrix(NA_real_, nrow(x), 3, dimnames = list(NULL, c("is", "nj", "n")))
    if (interpolation == "proche") {
      for (m in unique(stats::na.omit(ma))) {
        met <- meteo_de(m)
        i <- which(ma == m)
        u <- unique(ru[i])
        r <- .biljou_ru(met, u, param)
        res[i, ] <- r[match(ru[i], u), , drop = FALSE]
      }
    } else {
      res <- .biljou_points_bilineaire(safran, mailles, xy, ru, param)
    }
    out <- x
    out$maille_safran <- ma
    out$is_biljou <- res[, "is"]
    out$nj_stress <- res[, "nj"]
    out$n_annees <- res[, "n"]
    out$grad_hydrique <- -out$is_biljou   # plus haut = plus humide
  } else {
    xy <- terra::xyFromCell(x, seq_len(terra::ncell(x)))
    v <- terra::values(x)[, 1]
    ma <- .maille_proche(xy[, 1], xy[, 2], mailles)
    is <- nj <- rep(NA_real_, length(v))
    for (m in unique(stats::na.omit(ma))) {
      i <- which(ma == m & !is.na(v) & v > 0)
      if (!length(i)) next
      seq_ru <- unique(c(seq(pas_ru, max(v[i]) + pas_ru, by = pas_ru)))
      r <- .biljou_ru(meteo_de(m), seq_ru, param)
      is[i] <- stats::approx(seq_ru, r[, "is"], xout = v[i], rule = 2)$y
      nj[i] <- stats::approx(seq_ru, r[, "nj"], xout = v[i], rule = 2)$y
    }
    out <- c(x, x, x)
    terra::values(out) <- cbind(is, nj, -is)
    names(out) <- c("is_biljou", "nj_stress", "grad_hydrique")
  }
  attr(out, "methode") <- "biljou"
  attr(out, "sens") <- .SENS_HYDRIQUE
  attr(out, "parametres") <- param
  attr(out, "interpolation") <- if (grille) "proche" else interpolation
  out
}

# BILJOU aux points sur les series SAFRAN interpolees bilineairement (mission 033) :
# PRELIQ, PRENEI, ETP (suffixe _Q) ponderes entre les centres des mailles ; une colonne par
# couple (serie, RU) distinct. Rend une matrice (points x is, nj, n).
.biljou_points_bilineaire <- function(safran, mailles, xy, ru, param, chunk = 3000L) {
  res <- matrix(NA_real_, nrow(xy), 3, dimnames = list(NULL, c("is", "nj", "n")))
  # Par blocs de `chunk` points (mission 043) : sur la GRECO C (plus de 20 000 placettes), les
  # matrices jours x points (1 Go chacune) et la matrice dense des poids depassaient la memoire.
  # Chaque point est traite independamment : memes valeurs qu'en un seul bloc.
  large <- NULL
  tous <- seq_len(nrow(xy))
  for (b in split(tous, ceiling(tous / chunk))) {
    W <- .safran_poids(xy[b, 1], xy[b, 2], mailles)
    ok <- !apply(is.na(W), 1, any) & is.finite(ru[b]) & ru[b] > 0
    if (!any(ok)) next
    Wk <- W[ok, , drop = FALSE]
    rm(W)
    cle_w <- apply(signif(Wk, 12), 1, paste, collapse = ",")
    uk <- unique(cle_w)
    Wu <- Wk[match(uk, cle_w), , drop = FALSE]
    if (is.null(large)) large <- .safran_large(safran, c("PRELIQ_Q", "PRENEI_Q", "ETP_Q"), mailles)
    RAIN <- .safran_interp(large$v$PRELIQ_Q, Wu) + .safran_interp(large$v$PRENEI_Q, Wu)
    PET <- .safran_interp(large$v$ETP_Q, Wu)
    met <- biljouR::safran_to_meteo(
      data.frame(DATE = large$DATE, PRELIQ_Q = RAIN[, 1], PRENEI_Q = 0, ETP_Q = PET[, 1]),
      cols = list(date = "DATE", rain_liq = "PRELIQ_Q", rain_sol = "PRENEI_Q", pet = "ETP_Q"))
    serie <- match(cle_w, uk)
    rub <- ru[b][ok]
    couple <- paste(serie, rub)
    uc <- !duplicated(couple)
    r <- .biljou_cols(met, PET, serie[uc], rub[uc], param, RAIN = RAIN, rain_idx = serie[uc])
    res[b[ok], ] <- r[match(couple, couple[uc]), , drop = FALSE]
    rm(RAIN, PET, Wk, Wu, r)
  }
  res
}

# ---- Descente d'echelle hydrique (mission 021) ------------------------------------------

# SSI SAFRAN en MJ m-2 j-1. Unite verifiee le 2026-11-18 : J/cm2, cumul quotidien
# ]00UTC-00UTC], libelle « Rayonnement visible » (Meteo-France, « Donnees quotidiennes
# SIM », document du 2026-03-31, params.pdf du cache SAFRAN). 1 J/cm2 = 0,01 MJ/m2.
.ssi_mj <- function(ssi) ssi * 0.01

# Rayonnement extraterrestre journalier sur le plat (MJ m-2 j-1), FAO-56 (Allen et al.
# 1998, eq. 21), meme formule que biljouR::penman_pet().
.ra_mj <- function(doy, lat) {
  phi <- lat * pi / 180
  dr <- 1 + 0.033 * cos(2 * pi / 365 * doy)
  decl <- 0.409 * sin(2 * pi / 365 * doy - 1.39)
  ws <- acos(pmax(pmin(-tan(phi) * tan(decl), 1), -1))
  24 * 60 / pi * 0.082 * dr * (ws * sin(phi) * sin(decl) + cos(phi) * cos(decl) * sin(ws))
}

# Controle de plausibilite : un rayonnement au sol ne depasse pas le rayonnement
# extraterrestre du jour (avertissement sinon : unite ou donnee douteuse).
.check_ssi <- function(rg_mj, doy, lat) {
  trop <- which(rg_mj > .ra_mj(doy, lat))
  if (length(trop)) {
    warning(length(trop), " jour(s) SAFRAN avec SSI sup\u00e9rieur au rayonnement ",
            "extraterrestre : unit\u00e9 (J/cm2) ou donn\u00e9e \u00e0 v\u00e9rifier.", call. = FALSE)
  }
  invisible(length(trop))
}

# Noms SAFRAN sans suffixe `_Q` (fichiers de meteo.data.gouv.fr), colonnes numeriques.
.safran_norm <- function(safran) {
  s <- as.data.frame(safran)
  for (v in c("PRELIQ", "PRENEI", "ETP", "T", "FF", "HU", "SSI")) {
    q <- paste0(v, "_Q")
    if (!v %in% names(s) && q %in% names(s)) names(s)[names(s) == q] <- v
  }
  for (v in intersect(c("LAMBX", "LAMBY", "PRELIQ", "PRENEI", "ETP", "T", "FF", "HU", "SSI"),
                      names(s))) {
    s[[v]] <- suppressWarnings(as.numeric(s[[v]]))
  }
  s
}

# Position d'un point le long d'un axe de noeuds de `nr` m (mission 043) : indice `c0` du noeud a
# gauche et poids `t` (0 a 1) vers le noeud suivant, d'apres les CENTRES REELS des noeuds (un noeud
# de bord, rogne a l'emprise, a son centre decale). `lo`, `hi` : bornes de l'axe.
.axe_noeud <- function(x, lo, hi, nr) {
  cc <- function(c) (pmax(lo + c * nr, lo) + pmin(lo + (c + 1) * nr, hi)) / 2
  c0 <- floor((x - lo) / nr - 0.5)
  c0 <- ifelse(x < cc(c0), c0 - 1, ifelse(x >= cc(c0 + 1), c0 + 1, c0))
  a <- cc(c0); b <- cc(c0 + 1)
  list(c0 = c0, t = pmin(pmax(ifelse(b > a, (x - a) / (b - a), 0), 0), 1))
}

# Maille SAFRAN la plus proche, vectorisee pour une grille (x = est, y = nord).
.maille_proche_vec <- function(x, y, mailles, dmax = 8000 * sqrt(2) / 2 + 1) {
  best <- rep(Inf, length(x))
  out <- rep(NA_character_, length(x))
  for (j in seq_len(nrow(mailles))) {
    d <- sqrt((mailles$x[j] - x)^2 + (mailles$y[j] - y)^2)
    p <- d < best
    best[p] <- d[p]
    out[p] <- mailles$maille[j]
  }
  out[best > dmax] <- NA_character_
  out
}

#' Réserve utile uniforme par maille SAFRAN (médiane des placettes IFN)
#'
#' Réserve utile **provisoire** de la carte hydrique (mission 021) : aucune
#' source ne donne la réserve utile à cette échelle (`docs/referentiels.md` § 25.3), et aucune
#' modulation topographique publiée n'a été trouvée (§ 25.2) ; la réserve utile est donc
#' **uniforme dans chaque maille SAFRAN de 8 km**, égale à la médiane des réserves utiles
#' (euptf2, [ru_from_texture()]) des placettes IFN de la maille. Une maille sans placette,
#' ou avec moins de `min_placettes` placettes (mission 033, valeur **provisoire**,
#' `ru_min_placettes` de `config.yml`), prend la médiane des placettes des mailles de
#' l'emprise, sinon celle de toutes les placettes fournies (GRECO), et la colonne
#' `origine` le dit (`n_placettes` garde l'effectif de la maille). Jamais de modulation par
#' la topographie.
#'
#' Le rattachement d'une placette à sa maille de 8 km est une opération à maille large,
#' permise aux placettes IFN ([assert_no_fine_extract_on_ifn()] avec `coarse_safran`).
#'
#' @param points `sf` de points (EPSG:2154), par exemple les placettes IFN, avec la
#'   colonne `ru_col`.
#' @param safran `data.frame` SIM2 (colonnes `LAMBX`, `LAMBY`).
#' @param emprise Emprise de la carte (bbox, `sf` ou `c(xmin, ymin, xmax, ymax)`,
#'   EPSG:2154) : mailles dont le centre est à moins d'une demi-diagonale (5,7 km).
#'   `NULL` : toutes les mailles de `safran`.
#' @param ru_col Colonne de réserve utile (mm).
#' @param min_placettes Effectif minimal de placettes pour garder la médiane de la maille
#'   (1 : toute maille avec au moins une placette). Le seuil de 5 retenu par la
#'   mission 033 est provisoire, non sourcé : à vérifier.
#' @return `data.frame` : `maille`, `ru_mm`, `n_placettes`, `origine`, `statut`.
#' @examples
#' s <- read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv",
#'                               package = "sylvostation"))
#' m <- sylvostation:::.mailles_safran(s)
#' p <- mark_ifn(sf::st_as_sf(data.frame(ru_mm = c(80, 120), x = m$x[1:2], y = m$y[1:2]),
#'                            coords = c("x", "y"), crs = 2154))
#' ru_by_safran_cell(p, s)
#' @export
ru_by_safran_cell <- function(points, safran, emprise = NULL, ru_col = "ru_mm",
                              min_placettes = 1) {
  if (!is.numeric(min_placettes) || length(min_placettes) != 1L || is.na(min_placettes) ||
      min_placettes < 1) {
    stop("`min_placettes` doit \u00eatre un entier >= 1.", call. = FALSE)
  }
  if (!inherits(points, "sf")) stop("`points` doit \u00eatre un sf de points.", call. = FALSE)
  assert_crs_2154(points)
  if (!ru_col %in% names(points)) stop("Colonne `", ru_col, "` absente de `points`.", call. = FALSE)
  assert_no_fine_extract_on_ifn(points, "coarse_safran")
  if (!is.data.frame(safran) || !all(c("LAMBX", "LAMBY") %in% names(safran))) {
    stop("`safran` doit avoir les colonnes LAMBX et LAMBY.", call. = FALSE)
  }
  mailles <- .mailles_safran(.safran_norm(safran))
  xy <- sf::st_coordinates(points)   # x = est, y = nord
  ma <- .maille_proche(xy[, 1], xy[, 2], mailles)
  ru <- suppressWarnings(as.numeric(points[[ru_col]]))
  ok <- is.finite(ru) & ru > 0
  if (!any(ok)) stop("Aucune placette avec une r\u00e9serve utile positive.", call. = FALSE)
  if (!is.null(emprise)) {
    b <- .as_bbox(emprise)
    m <- 8000 * sqrt(2) / 2
    mailles <- mailles[mailles$x >= b[["xmin"]] - m & mailles$x <= b[["xmax"]] + m &
                         mailles$y >= b[["ymin"]] - m & mailles$y <= b[["ymax"]] + m, , drop = FALSE]
  }
  if (!nrow(mailles)) stop("Aucune maille SAFRAN sur l'emprise.", call. = FALSE)
  emp <- ok & ma %in% mailles$maille
  med_emp <- if (any(emp)) stats::median(ru[emp]) else NA_real_
  med_tout <- stats::median(ru[ok])
  lignes <- lapply(mailles$maille, function(m) {
    i <- ok & ma %in% m
    n <- sum(i)
    peu <- if (n > 0) paste0(" (moins de ", min_placettes, " placettes dans la maille)") else ""
    if (n >= min_placettes) {
      data.frame(maille = m, ru_mm = stats::median(ru[i]), n_placettes = n,
                 origine = "placettes de la maille", stringsAsFactors = FALSE)
    } else if (!is.na(med_emp)) {
      data.frame(maille = m, ru_mm = med_emp, n_placettes = n,
                 origine = paste0("m\u00e9diane des mailles de l'emprise", peu),
                 stringsAsFactors = FALSE)
    } else {
      data.frame(maille = m, ru_mm = med_tout, n_placettes = n,
                 origine = paste0("m\u00e9diane de toutes les placettes (GRECO)", peu),
                 stringsAsFactors = FALSE)
    }
  })
  out <- do.call(rbind, lignes)
  out$statut <- "provisoire (mission 021) : RU uniforme par maille SAFRAN"
  out
}

# Meteo BILJOU d'une maille avec l'ETP de Penman (biljouR) sur un rayonnement
# rg = SSI x 0,01 x k(mois) ; kprof : 12 facteurs mensuels.
.meteo_topo <- function(sm, kprof, lat, alt) {
  mois <- as.integer(substr(as.character(sm$DATE), 5, 6))
  d <- data.frame(DATE = sm$DATE, PRELIQ = sm$PRELIQ, PRENEI = sm$PRENEI, T = sm$T,
                  FF = sm$FF, HU = sm$HU, RG = .ssi_mj(sm$SSI) * kprof[mois])
  biljouR::safran_to_meteo(d, cols = list(date = "DATE", rain_liq = "PRELIQ",
                                          rain_sol = "PRENEI", tmean = "T", rg = "RG",
                                          wind = "FF", rh = "HU"),
                           compute_pet = TRUE, latitude = lat, altitude = alt)
}

# Decalage de la temperature journaliere d'une serie SAFRAN de `dT` degC (mission 039) ;
# humidite relative recalculee a pression de vapeur constante (pression de vapeur saturante
# de FAO-56, eq. 11), bornee a [0, 100].
.t_shift <- function(sm, dT) {
  if (!is.finite(dT) || dT == 0) return(sm)
  es <- function(t) 0.6108 * exp(17.27 * t / (t + 237.3))
  t0 <- sm$T
  sm$T <- t0 + dT
  if ("HU" %in% names(sm)) sm$HU <- pmin(100, pmax(0, sm$HU * es(t0) / es(sm$T)))
  sm
}

# Interpolation lineaire a une dimension, constante hors des noeuds.
.interp1 <- function(x, y, xout) {
  ok <- is.finite(x) & is.finite(y)
  if (!any(ok)) return(rep(NA_real_, length(xout)))
  if (sum(ok) == 1L || length(unique(x[ok])) == 1L) return(rep(mean(y[ok]), length(xout)))
  stats::approx(x[ok], y[ok], xout = xout, rule = 2, ties = mean)$y
}

# Table (RU x k) : lineaire en k pour chaque RU, puis lineaire en RU. `uc` : vecteur (une RU par
# ligne) ou matrice (plusieurs RU par ligne, mission 056) ; la table en k n'est calculee qu'une fois.
.interp_table <- function(knodes, U, tab, kc, uc) {
  V <- matrix(NA_real_, length(kc), length(U))
  for (j in seq_along(U)) V[, j] <- .interp1(knodes, tab[j, ], kc)
  une <- function(u) {
    if (length(U) == 1L) return(V[, 1])
    j <- findInterval(u, U, all.inside = TRUE)
    t <- pmin(pmax((u - U[j]) / (U[j + 1] - U[j]), 0), 1)
    n <- seq_along(kc)
    V[cbind(n, j)] * (1 - t) + V[cbind(n, j + 1)] * t
  }
  if (!is.matrix(uc)) return(une(uc))
  out <- matrix(NA_real_, nrow(uc), ncol(uc))
  for (q in seq_len(ncol(uc))) out[, q] <- une(uc[, q])
  out
}

#' Carte de l'indice de contrainte hydrique à la maille de sortie : BILJOU modulé par le rayonnement
#'
#' Descente d'échelle de l'indice `Istress` de BILJOU (ADR 0006) par la méthode A de
#' `docs/referentiels.md` § 25.4 (adaptation **non validée** de Dyer 2009) : l'ETP est
#' modulée par le rayonnement reçu par la pente ; ni la réserve utile, ni TWI, ni MRVBF,
#' ni HAND n'entrent dans BILJOU (ils restent des prédicteurs à part).
#'
#' **Climat de la cellule (mission 033).** Avec `interpolation = "bilineaire"` (défaut), les
#' séries journalières SAFRAN (`PRELIQ`, `PRENEI`, `T`, `FF`, `HU`, `SSI`) sont
#' interpolées bilinéairement entre les centres des mailles de 8 km ([safran_weights()])
#' au centre de chaque nœud d'un réseau de `node_res` m (1 km, carrés partant du coin
#' nord-ouest de la grille, rognés à son emprise) :
#' toutes les cellules du nœud partagent cette météo, sans saut aux limites des mailles.
#' Latitude et altitude de Penman sont pondérées de même (altitude moyenne des mailles,
#' **provisoire**, sans correction des températures : option A différée). Avec `"proche"`,
#' chaque cellule prend la série de sa maille (comportement d'avant 033). La réserve utile
#' reste celle de la maille la plus proche ([ru_by_safran_cell()]).
#'
#' **Marches de 1 km (mission 058).** Avec `t_lapse`, la température et l'altitude de Penman d'un
#' nœud étaient celles de l'altitude **moyenne** du nœud : toutes ses cellules partageaient la même
#' correction, d'où une marche à la limite de deux nœuds (sur un extrait de D11, l'écart entre
#' voisines est 2,1 fois plus fort au bord d'un nœud qu'à l'intérieur ; neutraliser la correction
#' d'altitude seule le ramène à 1,4, la série météo du nœud à 2,0, les poids mensuels de k à 2,1).
#' Avec `dt_cellule = TRUE`, chaque cellule reçoit sa propre correction (voir `dt_cellule`). La
#' météo du nœud (pluie, rayonnement, température de base) reste constante par nœud : sa part dans
#' la marche, faible sur un terrain humide (2,02 contre 2,13), atteint la moitié sur un terrain
#' sec (extrait sud-est de D11 : 2,34 avec `dt_cellule`, 1,30 en plus d'une météo commune).
#' Avec `interp_noeuds = "tables"` (ou `TRUE`), la valeur de chaque cellule est interpolée entre les quatre nœuds
#' les plus proches (voir `interp_noeuds`), et la météo varie sans marche.
#'
#' Pour chaque cellule `x` de la grille, avec la météo de son nœud (ou de sa maille) :
#' 1. rayonnement du jour `d` : rg(x, d) = SSI(nœud, d) × 0,01 × k(x, mois de d)
#'    (SSI en J/cm², unité vérifiée dans le document « Données quotidiennes SIM » de
#'    Météo-France du 2026-03-31 ; k de [solar_factor()]). Ce document nomme `SSI`
#'    « Rayonnement visible » : il est lu ici comme le rayonnement global de courte
#'    longueur d'onde, **à vérifier** ; la hauteur du vent `FF` (10 m supposés par
#'    `biljouR`) est aussi **à vérifier** ;
#' 2. ETP du jour. **Mission 054, `etp_carte = "safran_rapport"` (non défaut : la bonne échelle
#'    par rapport aux bornes, activée avec la correction de la RU apprise)** : l'ETP SAFRAN
#'    (`ETP_Q`, Penman-Monteith FAO-56) interpolée au nœud, multipliée par le rapport
#'    `Penman(k, T corrigée, altitude du nœud) / Penman(k = 1, T SAFRAN, altitude des
#'    mailles)`, jour par jour, `Penman` étant `biljouR::penman_pet(T, rg, wind_to_2m(FF, 10),
#'    HU, doy, latitude, altitude)` ; la carte est ainsi sur la même échelle que les bornes des
#'    classes, calculées aux placettes avec l'ETP SAFRAN (le Penman de 1948 seul, sans
#'    résistance de surface, dépasse l'ETP SAFRAN de 16 à 20 % sur les mailles de la GRECO D).
#'    Sans correction de température, le rapport vaut 1 pour k = 1 : l'ETP est l'ETP SAFRAN
#'    interpolée. Sans colonne `ETP`, repli signalé sur le Penman seul. **`etp_carte =
#'    "penman"`** : ETP de Penman de `biljouR` ([biljouR::safran_to_meteo()] avec
#'    `compute_pet = TRUE`), comportement d'avant 054 ; latitude du
#'    centre de la maille, altitude = moyenne de `altitude` dans la maille (**provisoire**) ;
#' 3. `Istress(x)` = BILJOU(ETP(x), P(nœud), RU(maille)) ;
#' 4. **plat de référence** (`is_plat`) par la même formule avec k = 1 : l'écart
#'    `is_topo - is_plat` est purement topographique (avec `etp_carte = "penman"`, l'ETP SAFRAN,
#'    Penman-Monteith, n'est pas la référence).
#'
#' **Table par nœud (ou par maille).** BILJOU ne tourne pas cellule par cellule (environ 2 s par
#' passe sur 30 ans). Dans chaque nœud (ou maille), chaque cellule reçoit un facteur scalaire `k_sv`, moyenne de ses 12
#' facteurs mensuels pondérée par le rayonnement SAFRAN moyen des jours de la saison de
#' BILJOU (`budburst` à `leaf_fall`) ; les cellules sont classées par pas de `pas_k`, et
#' BILJOU tourne une fois par classe avec le profil mensuel moyen de la classe, et par
#' réserve utile (une seule valeur si la RU est uniforme par maille, sinon une suite de
#' pas `pas_ru`). Chaque cellule est interpolée linéairement en `k_sv` puis en RU.
#' **Écart mesuré** : sur `n_controle` cellules tirées dans chaque maille, BILJOU tourne
#' avec le vrai profil de 12 facteurs et la météo de leur nœud ; l'écart à la table est rendu (attribut `ecart`),
#' sans seuil bloquant.
#'
#' **Points** (`points`, `sf` en EPSG:2154) : calcul direct, sans table, pour des points
#' précis (relevés GNSS, points au sol), météo interpolée au point même.
#' [assert_no_fine_extract_on_ifn()] est appelée
#' d'abord : **k n'est jamais appliqué aux placettes IFN** (localisées à 700 m), dont
#' l'indice reste celui de [hydric_stress()], sans k.
#'
#' **Replis** (attribut `methode`, avertissement) : `"biljou_topo"` (k de `r.sun`) ;
#' `"biljou_climatique"` (k = 1, GRASS absent) ; `"climatique_etp_safran"` (colonnes
#' `T`, `FF`, `HU` ou `SSI` absentes : BILJOU sur l'ETP SAFRAN de la maille la plus
#' proche, sans k ni interpolation) ; `"repli_ru"`
#' (SAFRAN ou `biljouR` absent : la réserve utile).
#'
#' Valeurs **provisoires** (§ 25.5) : ciel clair pour k, passage de Turc au Penman de
#' `biljouR`, Linke 3,0, albédo 0,2, jours de Klein, RU uniforme par maille, pas des
#' suites, altitude moyenne de la maille ; paramètres de végétation de [hydric_stress()].
#'
#' @param k `SpatRaster` à 12 couches (EPSG:2154), de [solar_factor()].
#' @param ru Réserve utile : `data.frame` (`maille`, `ru_mm`) de [ru_by_safran_cell()],
#'   ou `SpatRaster` (mm) sur la grille de `k`.
#' @param safran `data.frame` SIM2 quotidien avec `LAMBX`, `LAMBY`, `DATE`, `PRELIQ`,
#'   `PRENEI`, `T`, `FF`, `HU`, `SSI` (suffixe `_Q` accepté), ou `NULL`.
#' @param points `NULL` (grille) ou `sf` de points précis (EPSG:2154).
#' @param altitude `SpatRaster` d'altitude (m) sur la grille, ou `NULL` (0 m).
#' @param annees Années à garder (`NULL` : toutes).
#' @param lai_max,forest_type,budburst,leaf_fall Paramètres de [biljouR::biljou_run()].
#' @param pas_k Pas des classes de `k_sv` (provisoire).
#' @param pas_ru Pas de la suite de RU si `ru` est un raster.
#' @param n_controle Cellules de contrôle par maille (calcul direct).
#' @param seed Graine du tirage des cellules de contrôle.
#' @param k_methode Méthode de `k` (`attr(k, "methode")` par défaut).
#' @param interpolation `"bilineaire"` (défaut, mission 033) ou `"proche"`.
#' @param t_lapse `NULL` (aucune correction, comportement d'avant 039) ou gradient
#'   altitudinal de la température (°C/m, ou liste de [safran_lapse_rate()]). Mission 039 :
#'   la température journalière de chaque nœud (ou point) est décalée de
#'   `t_lapse × (z_nœud − z_bilinéaire)` (`z_nœud` = altitude moyenne de ses cellules dans
#'   `altitude`, `z_bilinéaire` = altitude des mailles `alt_mailles` interpolée avec les mêmes
#'   poids), l'humidité relative recalculée à pression de vapeur constante (FAO-56, éq. 11), et
#'   l'altitude de Penman est `z_nœud`. Gradient constant chaque jour : inversions hivernales
#'   ignorées (à vérifier). Exige `interpolation = "bilineaire"` et `altitude`.
#' @param alt_mailles `data.frame` de [safran_cell_altitude()] (si `t_lapse`).
#' @param etp_carte `"penman"` (défaut) : Penman de `biljouR` seul (comportement d'avant 054) ;
#'   `"safran_rapport"` (mission 054) : ETP SAFRAN modulée par le rapport de Penman, la bonne
#'   échelle par rapport aux bornes, non activée par défaut tant que la RU apprise est trop uniforme.
#' @param ru_decalages `NULL` (défaut, RU ponctuelle seule) ou vecteur croissant de décalages
#'   (mm) de la RU, par exemple les quantiles des résidus de [ru_residual_law()] (mission 056) :
#'   l'Istress est aussi calculé pour la RU `max(ru + décalage, ru_plancher)` de chaque cellule,
#'   sur la même table BILJOU (seule la table (RU x k) est élargie, pas de nouvelle passe de
#'   calcul par décalage). Grille seulement. Les couches sont rendues dans l'attribut
#'   `grad_quantiles` (`gq01`... = -Istress, plus haut = plus humide).
#' @param ru_plancher RU minimale (mm) des RU décalées (10 mm = pas des nœuds de RU,
#'   provisoire : à vérifier).
#' @param dt_cellule `FALSE` (défaut, comportement d'avant 058) ou `TRUE` (mission 058) : la
#'   correction de température `t_lapse` et l'altitude de Penman sont celles de **chaque cellule**
#'   et non de l'altitude moyenne de son nœud. Le nœud garde sa table BILJOU ; la table est
#'   complétée par deux tables d'écart, calculées pour les décalages de température extrêmes
#'   `e = t_lapse x (z_cellule - z_nœud)` des cellules du nœud (aux `n_k_dt` classes de k les
#'   mieux espacées et au plat), puis l'Istress de la cellule reçoit la correction quadratique en
#'   `e` interpolée en k et en RU (l'effet de la température sur l'Istress est lisse). Exige
#'   `t_lapse`, `altitude` et `interpolation = "bilineaire"` ; sans objet pour des points.
#' @param n_k_dt Nombre de classes de k où sont calculées les tables d'écart de `dt_cellule`
#'   (au moins 2 ; provisoire, à vérifier par l'écart aux cellules de contrôle).
#' @param node_res Pas (m) du réseau des nœuds de calcul de la météo interpolée (1000).
#' @param interp_noeuds `"bilineaire"` (défaut, mission 043, décision de Pascal du 2026-11-30) : l'Istress
#'   du plat de chaque nœud (base climatique, avant l'effet de `k`) est interpolé entre les centres
#'   des nœuds voisins, l'effet de `k` propre à la cellule s'y ajoute ; le poids d'un coin sans nœud voisin
#'   est réparti sur les coins présents, poids renormalisés (nombre de cellules concernées :
#'   `parametres$interp_bord`). `"aucune"` : un
#'   (ou `FALSE`) : Istress constant par nœud (comportement d'avant). `"bilineaire"` est sans effet si `interpolation = "proche"` ou
#'   pour des `points`.
#'   `"tables"` (ou `TRUE`, mission 058) : l'Istress de chaque cellule
#'   est la moyenne, pondérée bilinéairement par la position de la cellule, des valeurs que lui
#'   donnent les tables des **quatre nœuds les plus proches** (chacune évaluée au k, à la RU et à
#'   la température de la cellule, avec la météo du centre de son nœud) : la météo varie alors
#'   de façon continue d'une cellule à l'autre. Les classes de k, les RU et les décalages de
#'   température de la table d'un nœud sont ceux des cellules qui l'utilisent (les quatre carrés
#'   voisins), donc plus de classes et de passes BILJOU. Grille avec `interpolation = "bilineaire"`.
#'   Avec `"tables"`, l'attribut `ecart` compare la table du nœud **propre** de chaque
#'   cellule de contrôle au calcul direct : il ne couvre pas l'erreur de l'interpolation spatiale
#'   entre nœuds ; et `n_noeuds_k` (attribut `mailles`) compte les classes de k des tables
#'   élargies aux carrés voisins, non celles des seules cellules du nœud.
#'   L'interpolation bilinéaire (aucune référence publiée lue) et ce pas de 1 km sont
#'   provisoires : à vérifier.
#' @return Grille : `SpatRaster` `is_topo`, `nj_topo`, `is_plat`, `k_sv`, `ru_maille`,
#'   `grad_hydrique_carte` (= `-is_topo`, plus haut = plus humide). Points : `points` avec ces
#'   colonnes et `maille_safran`. Attributs `methode`, `k_methode`, `ecart`, `mailles`,
#'   `parametres`, `sens`, `repli` ; avec `ru_decalages` : `grad_quantiles` (`SpatRaster`) et
#'   `ru_decalages` (liste `decalages`, `plancher`).
#' @examples
#' \donttest{
#' s <- read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv",
#'                               package = "sylvostation"))
#' m <- sylvostation:::.mailles_safran(s)[1, ]
#' k <- terra::rast(xmin = m$x - 50, xmax = m$x + 50, ymin = m$y - 50, ymax = m$y + 50,
#'                  resolution = 50, crs = "EPSG:2154", nlyrs = 12)
#' terra::values(k) <- matrix(c(1.3, 1, 1, 0.7), 4, 12)
#' names(k) <- sprintf("k_%02d", 1:12)
#' h <- hydric_stress_grid(k, data.frame(maille = m$maille, ru_mm = 100), s, n_controle = 2)
#' terra::values(h)
#' }
#' @export
hydric_stress_grid <- function(k, ru, safran = NULL, points = NULL, altitude = NULL,
                               annees = NULL, lai_max = 6, forest_type = "broadleaved",
                               budburst = 110, leaf_fall = 300, pas_k = 0.02, pas_ru = 10,
                               n_controle = 30, seed = 1, k_methode = attr(k, "methode"),
                               interpolation = c("bilineaire", "proche"), node_res = 1000,
                               t_lapse = NULL, alt_mailles = NULL,
                               etp_carte = c("penman", "safran_rapport"),
                               ru_decalages = NULL, ru_plancher = 10, dt_cellule = FALSE,
                               n_k_dt = 5L,
                               interp_noeuds = c("bilineaire", "aucune", "tables")) {
  interpolation <- match.arg(interpolation)
  etp_carte <- match.arg(etp_carte)
  # logique accepte (mission 058) : TRUE = "tables", FALSE = "aucune"
  if (is.logical(interp_noeuds)) interp_noeuds <- if (isTRUE(interp_noeuds)) "tables" else "aucune"
  interp_noeuds <- match.arg(interp_noeuds)
  nq <- length(ru_decalages)
  if (nq) {
    if (!is.numeric(ru_decalages) || anyNA(ru_decalages) || is.unsorted(ru_decalages)) {
      stop("`ru_decalages` doit \u00eatre un vecteur num\u00e9rique croissant, sans NA.", call. = FALSE)
    }
    if (!is.numeric(ru_plancher) || length(ru_plancher) != 1L || !(ru_plancher > 0)) {
      stop("`ru_plancher` doit \u00eatre un nombre positif (mm).", call. = FALSE)
    }
    if (!is.null(points)) {
      stop("`ru_decalages` n'existe que pour la grille (pas pour des points).", call. = FALSE)
    }
  }
  corr_t <- !is.null(t_lapse)
  if (corr_t) {
    if (is.list(t_lapse)) t_lapse <- t_lapse$gradient
    if (!is.numeric(t_lapse) || length(t_lapse) != 1L || !is.finite(t_lapse)) {
      stop("`t_lapse` doit \u00eatre un gradient (\u00b0C/m) ou le r\u00e9sultat de safran_lapse_rate().",
           call. = FALSE)
    }
    .check_alt_mailles(alt_mailles)
    if (is.null(altitude)) stop("`altitude` est requise pour corriger la temp\u00e9rature.", call. = FALSE)
    if (interpolation != "bilineaire") {
      stop("La correction de temp\u00e9rature (`t_lapse`) exige `interpolation = \"bilineaire\"`.",
           call. = FALSE)
    }
  }
  if (isTRUE(dt_cellule)) {
    if (!corr_t || !is.null(points)) {
      stop("`dt_cellule` exige `t_lapse` et une grille (pas des points).", call. = FALSE)
    }
    if (t_lapse == 0) {
      stop("`dt_cellule` exige un gradient `t_lapse` non nul (l'altitude de Penman de la cellule ",
           "se d\u00e9duit du d\u00e9calage de temp\u00e9rature divis\u00e9 par ce gradient).", call. = FALSE)
    }
    if (!is.numeric(n_k_dt) || length(n_k_dt) != 1L || n_k_dt < 2) {
      stop("`n_k_dt` doit \u00eatre un entier >= 2.", call. = FALSE)
    }
  }
  dt_cellule <- isTRUE(dt_cellule)
  par_tables <- interp_noeuds == "tables"
  if (par_tables && (!is.null(points) || interpolation != "bilineaire")) {
    stop("`interp_noeuds = \"tables\"` (ou TRUE) exige une grille et `interpolation = \"bilineaire\"`.", call. = FALSE)
  }
  if (!is.numeric(node_res) || length(node_res) != 1L || !(node_res > 0)) {
    stop("`node_res` doit \u00eatre un nombre positif (m).", call. = FALSE)
  }
  if (!inherits(k, "SpatRaster") || terra::nlyr(k) != 12L) {
    stop("`k` doit \u00eatre un SpatRaster \u00e0 12 couches (solar_factor()).", call. = FALSE)
  }
  assert_crs_2154(k)
  if (is.null(k_methode)) k_methode <- "inconnue"
  pts <- !is.null(points)
  if (pts) {
    if (!inherits(points, "sf")) stop("`points` doit \u00eatre un sf de points.", call. = FALSE)
    assert_crs_2154(points)
    # regle bloquante : k est une variable fine, jamais aux placettes IFN
    assert_no_fine_extract_on_ifn(points, names(k))
  }
  if (is.data.frame(ru)) {
    if (!all(c("maille", "ru_mm") %in% names(ru))) {
      stop("`ru` doit avoir les colonnes maille et ru_mm (ru_by_safran_cell()).", call. = FALSE)
    }
  } else if (inherits(ru, "SpatRaster")) {
    assert_crs_2154(ru)
    if (!terra::compareGeom(ru, k, stopOnError = FALSE)) {
      stop("`ru` (raster) doit \u00eatre sur la grille de `k`.", call. = FALSE)
    }
  } else {
    stop("`ru` doit \u00eatre un data.frame (maille, ru_mm) ou un SpatRaster.", call. = FALSE)
  }
  if (!is.null(altitude)) assert_crs_2154(altitude)
  if (!is.numeric(pas_k) || length(pas_k) != 1L || !(pas_k > 0)) {
    stop("`pas_k` doit \u00eatre un nombre positif.", call. = FALSE)
  }
  param <- list(lai_max = lai_max, forest_type = forest_type, budburst = budburst,
                leaf_fall = leaf_fall, pas_k = pas_k, pas_ru = pas_ru, n_controle = n_controle,
                rg = "SSI x 0,01 x k (SSI en J/cm2, v\u00e9rifi\u00e9 2026-11-18)",
                etp = if (etp_carte == "penman")
                  "Penman biljouR (penman_pet, vent ramen\u00e9 \u00e0 2 m depuis 10 m)" else
                  "ETP SAFRAN interpol\u00e9e x rapport Penman(k, T corrig\u00e9e) / Penman(k = 1, T SAFRAN)",
                etp_carte = etp_carte,
                interpolation = interpolation, node_res = node_res,
                t_lapse = if (corr_t) t_lapse else NA_real_, dt_cellule = dt_cellule,
                interp_noeuds = interp_noeuds,
                statut = "provisoire (r\u00e9f\u00e9rentiels \u00a7 25.5, mission 021)")

  # cellules ou points : coordonnees (x = est, y = nord), facteurs, RU
  if (pts) {
    xy <- sf::st_coordinates(points)
    K <- as.matrix(terra::extract(k, xy[, 1:2, drop = FALSE])[, names(k), drop = FALSE])
  } else {
    xy <- terra::xyFromCell(k, seq_len(terra::ncell(k)))
    K <- terra::values(k, mat = TRUE)
  }
  colnames(K) <- NULL
  valid <- stats::complete.cases(K)

  noms <- c("is_topo", "nj_topo", "is_plat", "k_sv", "ru_maille", "grad_hydrique_carte")
  rendre <- function(res, methode, ecart = NULL, mailles = NULL, repli = NULL) {
    if (pts) {
      out <- points
      for (v in noms) out[[v]] <- res[, v]
      out$maille_safran <- ma
    } else {
      out <- terra::rast(k, nlyrs = length(noms))
      terra::values(out) <- res[, noms]
      names(out) <- noms
    }
    attr(out, "methode") <- methode
    attr(out, "k_methode") <- k_methode
    attr(out, "ecart") <- ecart
    attr(out, "mailles") <- mailles
    attr(out, "parametres") <- param
    attr(out, "sens") <- .SENS_HYDRIQUE
    attr(out, "repli") <- repli
    if (nq && !pts && !is.null(gq)) {
      g <- terra::rast(k, nlyrs = nq)
      terra::values(g) <- gq
      names(g) <- sprintf("gq%02d", seq_len(nq))
      attr(out, "grad_quantiles") <- g
      attr(out, "ru_decalages") <- list(decalages = ru_decalages, plancher = ru_plancher)
    }
    out
  }
  res <- matrix(NA_real_, nrow(K), length(noms), dimnames = list(NULL, noms))
  gq <- if (nq && !pts) matrix(NA_real_, nrow(K), nq) else NULL

  raison <- NULL
  if (is.null(safran)) raison <- "climat SAFRAN absent"
  else if (!.has_pkg("biljouR")) raison <- "paquet biljouR absent"
  s <- if (is.null(safran)) NULL else .safran_norm(safran)
  mailles <- if (is.null(s)) NULL else .mailles_safran(s)
  ma <- if (is.null(mailles)) rep(NA_character_, nrow(K)) else
    .maille_proche_vec(xy[, 1], xy[, 2], mailles)
  ru_c <- if (is.data.frame(ru)) ru$ru_mm[match(ma, ru$maille)] else {
    if (pts) terra::extract(ru, xy[, 1:2, drop = FALSE])[, 1] else terra::values(ru, mat = FALSE)
  }
  if (is.data.frame(ru) && is.null(mailles)) ru_c <- rep(NA_real_, nrow(K))
  res[, "ru_maille"] <- ru_c
  if (!is.null(raison)) {
    warning("Carte hydrique en repli sur la r\u00e9serve utile : ", raison, ".", call. = FALSE)
    res[, "grad_hydrique_carte"] <- ru_c
    return(rendre(res, "repli_ru", repli = raison))
  }

  requis <- c("LAMBX", "LAMBY", "DATE", "PRELIQ", "PRENEI")
  if (!all(requis %in% names(s))) {
    stop("`safran` doit avoir les colonnes : ", paste(requis, collapse = ", "), ".", call. = FALSE)
  }
  if (!is.null(annees)) {
    s <- s[as.integer(substr(as.character(s$DATE), 1, 4)) %in% annees, , drop = FALSE]
    if (!nrow(s)) stop("Aucune journ\u00e9e SAFRAN pour les ann\u00e9es demand\u00e9es.", call. = FALSE)
  }
  cle <- paste(s$LAMBX, s$LAMBY, sep = "_")
  bio <- list(lai_max = lai_max, forest_type = forest_type, budburst = budburst,
              leaf_fall = leaf_fall)

  # repli : sans T, FF, HU ou SSI, pas de Penman ; BILJOU sur l'ETP SAFRAN, sans k
  clim <- c("T", "FF", "HU", "SSI")
  absent <- clim[vapply(clim, function(v) !v %in% names(s) || all(is.na(s[[v]])), logical(1))]
  if (length(absent)) {
    if (!"ETP" %in% names(s)) {
      stop("`safran` n'a ni T, FF, HU, SSI ni ETP.", call. = FALSE)
    }
    msg <- paste0("colonnes SAFRAN absentes ou vides (", paste(absent, collapse = ", "),
                  ") : BILJOU sur l'ETP SAFRAN, sans k")
    warning("Carte hydrique sans modulation topographique : ", msg, ".", call. = FALSE)
    for (m in unique(stats::na.omit(ma))) {
      i <- which(ma == m & valid & is.finite(ru_c) & ru_c > 0)
      if (!length(i)) next
      sm <- s[cle == m, , drop = FALSE]
      met <- biljouR::safran_to_meteo(sm, cols = list(date = "DATE", rain_liq = "PRELIQ",
                                                     rain_sol = "PRENEI", pet = "ETP"))
      U <- sort(unique(ru_c[i]))
      r <- .biljou_ru(met, U, bio)
      res[i, "is_topo"] <- .interp1(U, r[, "is"], ru_c[i])
      res[i, "nj_topo"] <- .interp1(U, r[, "nj"], ru_c[i])
    }
    res[, "is_plat"] <- res[, "is_topo"]
    res[, "grad_hydrique_carte"] <- -res[, "is_topo"]
    return(rendre(res, "climatique_etp_safran", repli = msg))
  }

  # altitude de chaque maille : moyenne des cellules du raster `altitude` dans la maille
  alt_m <- stats::setNames(rep(0, nrow(mailles)), mailles$maille)
  if (!is.null(altitude)) {
    axy <- terra::xyFromCell(altitude, seq_len(terra::ncell(altitude)))
    av <- terra::values(altitude, mat = FALSE)
    am <- .maille_proche_vec(axy[, 1], axy[, 2], mailles)
    moy <- tapply(av, am, mean, na.rm = TRUE)
    moy <- moy[is.finite(moy)]
    alt_m[names(moy)] <- moy
    alt_connue <- names(moy)
  }
  lat_m <- sf::st_coordinates(sf::st_transform(sf::st_as_sf(mailles, coords = c("x", "y"),
                                                            crs = 2154), 4326))[, 2]
  if (exists(".Random.seed", envir = globalenv())) {
    old <- get(".Random.seed", envir = globalenv())
    on.exit(assign(".Random.seed", old, envir = globalenv()), add = TRUE)
  }
  set.seed(seed)
  utile <- valid & is.finite(ru_c) & ru_c > 0
  mm <- Filter(function(m) length(which(ma == m & utile)) > 0, unique(stats::na.omit(ma)))
  # pre-passe sequentielle : controle de plausibilite du SSI (avertissements dans l'ordre)
  # et tirage des cellules de controle, par maille (meme suite de nombres aleatoires
  # qu'avant la mission 033, quelle que soit l'interpolation)
  ctls <- list()
  for (m in mm) {
    i <- which(ma == m & utile)
    sm <- s[cle == m, , drop = FALSE]
    sm <- sm[order(sm$DATE), , drop = FALSE]
    doy <- as.integer(format(as.Date(as.character(sm$DATE), "%Y%m%d"), "%j"))
    .check_ssi(.ssi_mj(sm$SSI), doy, lat_m[mailles$maille == m])
    if (!pts) {
      ctls[[m]] <- if (n_controle > 0) i[sample.int(length(i), min(n_controle, length(i)))] else
        integer(0)
    }
  }
  ctl_tous <- unlist(ctls, use.names = FALSE)

  # unites de calcul : une serie meteo partagee par des cellules (ou un point)
  #  - "proche" : la maille SAFRAN (avant 033) ;
  #  - "bilineaire" (mission 033) : un noeud du reseau de `node_res` m (grille) ou le point
  #    lui-meme, avec les series interpolees entre les centres des mailles au centre du
  #    noeud ; latitude et altitude ponderees de meme.
  vars_s <- c("PRELIQ", "PRENEI", "T", "FF", "HU", "SSI")
  # ETP de la carte (mission 054) : l'ETP SAFRAN module par le rapport de Penman ; sans la
  # colonne ETP, repli sur le Penman seul (signale)
  rapport <- etp_carte == "safran_rapport"
  if (rapport && (!"ETP" %in% names(s) || all(is.na(s$ETP)))) {
    warning("Carte hydrique : colonne ETP SAFRAN absente ou vide, ETP de Penman de biljouR sans ",
            "mise \u00e0 l'\u00e9chelle SAFRAN.", call. = FALSE)
    rapport <- FALSE
    param$etp_carte <- "penman"
    param$etp <- "Penman biljouR (penman_pet, vent ramen\u00e9 \u00e0 2 m depuis 10 m)"
  }
  if (rapport) vars_s <- c(vars_s, "ETP")
  if (interpolation == "proche") {
    unites <- lapply(mm, function(m) {
      sm <- s[cle == m, , drop = FALSE]
      sm <- sm[order(sm$DATE), c("DATE", vars_s), drop = FALSE]
      i <- which(ma == m & utile)
      list(i = i, sm = sm, sm0 = sm, lat = lat_m[mailles$maille == m], alt = unname(alt_m[m]),
           alt0 = unname(alt_m[m]), ctl = if (pts) i else ctls[[m]], maille = m)
    })
  } else {
    cand <- which(!is.na(ma) & utile)
    if (pts) {
      grp_u <- seq_along(cand)
    } else {
      e <- terra::ext(k)
      col <- floor((xy[cand, 1] - e$xmin) / node_res)
      lig <- floor((e$ymax - xy[cand, 2]) / node_res)
      grp_u <- match(paste(col, lig), unique(paste(col, lig)))
    }
    if (pts) {
      gx <- xy[cand, 1]
      gy <- xy[cand, 2]
    } else {
      # centre du carre du noeud, rogne a l'emprise de la grille : ne depend pas des
      # cellules valides (une petite grille a pour noeud son centre)
      cu <- col[match(seq_len(max(grp_u)), grp_u)]
      lu <- lig[match(seq_len(max(grp_u)), grp_u)]
      gx <- (pmax(e$xmin + cu * node_res, e$xmin) + pmin(e$xmin + (cu + 1) * node_res, e$xmax)) / 2
      gy <- (pmin(e$ymax - lu * node_res, e$ymax) + pmax(e$ymax - (lu + 1) * node_res, e$ymin)) / 2
    }
    Wn <- .safran_poids(gx, gy, mailles)
    large <- .safran_large(s, vars_s, mailles)
    # mission 058 : les quatre noeuds les plus proches de chaque cellule et leurs poids bilineaires
    # (interpolation par axe entre les centres des noeuds, constante au-dela du premier et du
    # dernier) ; chaque noeud calcule sa table sur les cellules qui l'utilisent
    ext_cells <- ext_wt <- NULL
    if (par_tables) {
      cols_u <- sort(unique(cu))
      rows_u <- sort(unique(lu))
      xc <- gx[match(cols_u, cu)]
      yc <- -gy[match(rows_u, lu)]                       # croissant (y = nord, signe change)
      nodo <- matrix(NA_integer_, length(cols_u), length(rows_u))
      nodo[cbind(match(cu, cols_u), match(lu, rows_u))] <- seq_along(cu)
      axe <- function(v, cc) {
        j <- findInterval(v, cc)
        a <- pmax(j, 1L)
        b <- pmin(j + 1L, length(cc))
        t <- ifelse(a == b, 0, (v - cc[a]) / (cc[b] - cc[a]))
        list(a = a, b = b, t = pmin(pmax(t, 0), 1))
      }
      ax <- axe(xy[cand, 1], xc)
      ay <- axe(-xy[cand, 2], yc)
      uu <- c(nodo[cbind(ax$a, ay$a)], nodo[cbind(ax$b, ay$a)],
              nodo[cbind(ax$a, ay$b)], nodo[cbind(ax$b, ay$b)])
      ww <- c((1 - ax$t) * (1 - ay$t), ax$t * (1 - ay$t), (1 - ax$t) * ay$t, ax$t * ay$t)
      cc4 <- rep(seq_along(cand), 4L)
      ok4 <- !is.na(uu)
      cc4 <- cc4[ok4]
      uu <- uu[ok4]
      ww <- ww[ok4]
      # un couple (cellule, noeud) une seule fois (poids sommes aux limites de la grille)
      cle4 <- paste(cc4, uu)
      id4 <- match(cle4, unique(cle4))
      ww <- as.numeric(rowsum(ww, id4))
      cc4 <- cc4[match(seq_along(ww), id4)]
      uu <- uu[match(seq_along(ww), id4)]
      garde <- ww > 0 | uu == grp_u[cc4]                      # le noeud propre est toujours garde
      cc4 <- cc4[garde]
      uu <- uu[garde]
      ww <- ww[garde]
      par_u <- split(seq_along(uu), factor(uu, levels = seq_along(gx)))
      ext_cells <- lapply(par_u, function(ix) cand[cc4[ix]])
      ext_wt <- lapply(par_u, function(ix) ww[ix])
    }
    # temperature corrigee du relief (mission 039) : altitude moyenne des cellules du noeud
    # (ou du point) contre altitude des mailles interpolee avec les memes poids
    if (corr_t) {
      ext_z <- function() {
        v <- terra::extract(altitude[[1]], xy[, 1:2, drop = FALSE])
        v[[ncol(v)]]
      }
      z_cel <- if (!pts && terra::compareGeom(altitude, k, stopOnError = FALSE)) {
        terra::values(altitude[[1]], mat = FALSE)
      } else ext_z()
      zm_s <- alt_mailles$z_moy[match(mailles$maille, alt_mailles$maille)]
    }
    alt_ok <- if (is.null(altitude)) rep(TRUE, nrow(mailles)) else mailles$maille %in% alt_connue
    pondere <- function(w, v, ok = rep(TRUE, length(v))) {
      w <- w * ok
      if (sum(w) > 0) sum(w * v) / sum(w) else 0
    }
    unites <- lapply(seq_along(gx), function(u) {
      propre <- cand[grp_u == u]
      i <- if (par_tables) ext_cells[[u]] else propre
      w <- Wn[u, ]
      sm <- .safran_point(large, w)
      alt <- pondere(w, unname(alt_m[mailles$maille]), alt_ok)
      sm0 <- sm
      alt0 <- alt
      dT <- NA_real_
      e <- NULL
      if (corr_t) {
        zn <- mean(z_cel[propre], na.rm = TRUE)
        zb <- if (any(w > 0 & is.na(zm_s))) NA_real_ else sum(w * zm_s, na.rm = TRUE)
        if (is.finite(zn) && is.finite(zb)) {
          dT <- t_lapse * (zn - zb)
          sm <- .t_shift(sm, dT)
          alt <- zn
          # mission 058 : decalage de temperature de chaque cellule par rapport au noeud
          if (dt_cellule) {
            e <- t_lapse * (z_cel[i] - zn)
            e[!is.finite(e)] <- 0
          }
        }
      }
      list(i = i, wt = if (par_tables) ext_wt[[u]] else NULL, sm = sm, sm0 = sm0, alt0 = alt0,
           lat = pondere(w, lat_m), alt = alt, dT = dT, e = e,
           col = if (pts) NA_real_ else cu[u], lig = if (pts) NA_real_ else lu[u],
           ctl = if (pts) i else intersect(propre, ctl_tous),
           maille = .maille_proche_vec(gx[u], gy[u], mailles))
    })
  }

  # une unite : toutes les passes BILJOU (plat, classes de k, cellules de controle ou points)
  # avancent ensemble dans `.biljou_cols()` (mission 028)
  calcul_unite <- function(un) {
    i <- un$i
    sm <- un$sm
    lat <- un$lat
    alt <- un$alt
    doy <- as.integer(format(as.Date(as.character(sm$DATE), "%Y%m%d"), "%j"))
    # poids mensuels : rayonnement SAFRAN des jours de la saison BILJOU
    mois <- as.integer(substr(as.character(sm$DATE), 5, 6))
    sv <- doy >= budburst & doy <= leaf_fall
    w <- vapply(1:12, function(j) sum(sm$SSI[sv & mois == j], na.rm = TRUE), numeric(1))
    if (sum(w) <= 0) w <- rep(1, 12)
    w <- w / sum(w)
    kc <- as.numeric(K[i, , drop = FALSE] %*% w)
    ruq <- if (nq) pmax(outer(ru_c[i], ru_decalages, "+"), ru_plancher) else NULL
    U <- sort(unique(c(ru_c[i], ruq)))
    if (!is.data.frame(ru) && length(U) > 1L) {
      U <- seq(pas_ru * floor(min(U) / pas_ru), pas_ru * ceiling(max(U) / pas_ru), by = pas_ru)
      U <- U[U > 0]
    }
    o <- list(i = i, wt = un$wt, k_sv = kc, maille = un$maille,
              dT = if (is.null(un$dT)) NA_real_ else un$dT)
    ctl <- un$ctl
    # profils mensuels de k a passer dans Penman : plat, puis classes, puis controles/points
    if (!pts) {
      cl <- floor(kc / pas_k)
      grp <- sort(unique(cl))
      prof <- t(vapply(grp, function(g) colMeans(K[i[cl == g], , drop = FALSE]), numeric(12)))
      knodes <- as.numeric(prof %*% w)
    }
    profs <- c(list(rep(1, 12)),
               if (!pts) lapply(seq_along(grp), function(g) prof[g, ]),
               lapply(ctl, function(c) K[c, ]))
    # meteo (dates, pluie) lue une fois via le plat ; les autres profils ne changent que
    # le rayonnement, donc l'ETP : Penman direct, sans relire les dates (mission 028)
    met0 <- .meteo_topo(sm, profs[[1]], lat, alt)
    pen <- function(p, s_, z) as.numeric(biljouR::penman_pet(
      tmean = s_$T, rg = .ssi_mj(s_$SSI) * p[mois], wind = biljouR::wind_to_2m(s_$FF, 10),
      rh = s_$HU, doy = doy, latitude = lat, altitude = z))
    if (rapport) {
      # ETP SAFRAN du noeud x Penman(k, T corrigee, altitude du noeud) / Penman(k = 1, T SAFRAN,
      # altitude des mailles) ; sans correction de T, le rapport vaut 1 pour k = 1
      den <- pen(rep(1, 12), un$sm0, un$alt0)
      rap <- function(p, s_ = sm, z = alt) {
        r <- pen(p, s_, z) / den
        r[!is.finite(r)] <- 1
        e <- s_$ETP * r
        bad <- !is.finite(e)               # jour sans ETP SAFRAN : Penman seul
        e[bad] <- pen(p, s_, z)[bad]
        e
      }
      pet_de <- rap
      PET <- do.call(cbind, lapply(profs, rap))
      met0$pet <- PET[, 1]
    } else {
      pet_de <- pen
      PET <- do.call(cbind, c(list(met0$pet), lapply(profs[-1], function(p) pen(p, sm, alt))))
    }
    ng <- if (pts) 0L else length(grp)
    # colonnes : plat x U ; classes x U ; un calcul direct par controle (RU de la cellule)
    pidx <- c(rep(1L, length(U)), rep(seq_len(ng) + 1L, each = length(U)),
            seq_along(ctl) + 1L + ng)
    ew <- c(U, rep(U, ng), ru_c[ctl])
    nU <- length(U)
    # mission 058 : temperature et altitude de chaque cellule (et non du noeud)
    dtm <- dt_cellule && !pts && is.finite(un$dT) && !is.null(un$e) && length(un$e) > 0L
    if (dtm) {
      # controles : le calcul direct prend la temperature et l'altitude de la cellule elle-meme
      for (q in seq_along(ctl)) {
        ec <- un$e[match(ctl[q], i)]
        if (is.finite(ec) && ec != 0) {
          PET[, 1L + ng + q] <- pet_de(K[ctl[q], ], .t_shift(un$sm0, un$dT + ec), alt + ec / t_lapse)
        }
      }
      # decalages extremes de T dans le noeud (au moins +-0,05 degC autour de 0)
      elo <- min(un$e, -0.05)
      ehi <- max(un$e, 0.05)
      sel <- unique(round(seq(1, ng, length.out = min(as.integer(n_k_dt), ng))))
      pe <- c(list(rep(1, 12)), lapply(sel, function(g) prof[g, ]))   # plat, puis classes choisies
      npe <- length(pe)
      mk <- function(ee) do.call(cbind, lapply(pe, function(p)
        pet_de(p, .t_shift(un$sm0, un$dT + ee), alt + ee / t_lapse)))
      np0 <- ncol(PET)
      PET <- cbind(PET, mk(elo), mk(ehi))
      pidx <- c(pidx, rep(np0 + seq_len(2L * npe), each = nU))
      ew <- c(ew, rep(U, 2L * npe))
    }
    r <- .biljou_cols(met0, PET, pidx, ew, bio)
    plat <- r[seq_len(nU), , drop = FALSE]
    o$is_plat <- .interp1(U, plat[, "is"], ru_c[i])
    o$nj_plat <- .interp1(U, plat[, "nj"], ru_c[i])
    # courbes du plat (k = 1) du noeud selon la RU : base climatique propre au noeud (mission 043)
    o$U <- U; o$plat_is <- plat[, "is"]; o$plat_nj <- plat[, "nj"]
    o$col <- un$col; o$lig <- un$lig
    dir <- r[length(U) * (1L + ng) + seq_along(ctl), , drop = FALSE]
    o$n_noeuds_ru <- length(U)
    if (pts) {
      o$is_topo <- dir[, "is"]
      o$nj_topo <- dir[, "nj"]
      o$n_noeuds_k <- NA_integer_
      return(o)
    }
    tab_is <- tab_nj <- matrix(NA_real_, length(U), ng)
    for (g in seq_len(ng)) {
      rg <- r[length(U) * g + seq_along(U), , drop = FALSE]
      tab_is[, g] <- rg[, "is"]
      tab_nj[, g] <- rg[, "nj"]
    }
    # noeud du plat (k = 1) : deja calcule
    knodes <- c(knodes, 1)
    tab_is <- cbind(tab_is, plat[, "is"])
    tab_nj <- cbind(tab_nj, plat[, "nj"])
    o$is_topo <- .interp_table(knodes, U, tab_is, kc, ru_c[i])
    o$nj_topo <- .interp_table(knodes, U, tab_nj, kc, ru_c[i])
    if (nq) o$is_q <- .interp_table(knodes, U, tab_is, kc, ruq)
    o$n_noeuds_k <- length(knodes)
    if (dtm) {
      # tables d'ecart (T cellule - T noeud) = I(e) - I(0) aux k choisis, puis correction
      # quadratique en e (nulle en e = 0, exacte en elo et ehi), interpolee en k et en RU
      off <- nU * (1L + ng) + length(ctl)
      base_rows <- function(m) if (m == 1L) plat else r[nU * sel[m - 1L] + seq_len(nU), , drop = FALSE]
      ecart_tab <- function(col) {
        lo <- hi <- matrix(NA_real_, nU, npe)
        for (m in seq_len(npe)) {
          b <- base_rows(m)[, col]
          lo[, m] <- r[off + (m - 1L) * nU + seq_len(nU), col] - b
          hi[, m] <- r[off + (npe + m - 1L) * nU + seq_len(nU), col] - b
        }
        list(lo = lo, hi = hi)
      }
      kn_e <- c(knodes[sel], 1)
      ordre <- c(seq_len(npe)[-1L], 1L)             # classes d'abord, plat (k = 1) en dernier
      det <- elo * ehi * (ehi - elo)
      quad <- function(Dl, Dh, ec) {
        a <- (Dl * ehi^2 - elo^2 * Dh) / det
        b <- (elo * Dh - ehi * Dl) / det
        a * ec + b * ec^2
      }
      corr <- function(col, uc) {
        D <- ecart_tab(col)
        quad(.interp_table(kn_e, U, D$lo[, ordre, drop = FALSE], kc, uc),
             .interp_table(kn_e, U, D$hi[, ordre, drop = FALSE], kc, uc), un$e)
      }
      Dp <- ecart_tab("is")
      o$is_plat <- pmax(o$is_plat + quad(.interp1(U, Dp$lo[, 1], ru_c[i]),
                                         .interp1(U, Dp$hi[, 1], ru_c[i]), un$e), 0)
      o$is_topo <- pmax(o$is_topo + corr("is", ru_c[i]), 0)
      o$nj_topo <- pmax(o$nj_topo + corr("nj", ru_c[i]), 0)
      if (nq) o$is_q <- pmax(o$is_q + corr("is", ruq), 0)
    }
    # ecart a un calcul direct sur les cellules de controle de l'unite
    o$ctl <- ctl
    o$direct <- dir[, "is"]
    o$table <- o$is_topo[match(ctl, i)]
    o
  }
  sorties <- lapply(unites, calcul_unite)
  # Interpolation bilineaire entre les centres des noeuds de `node_res` m (mission 043, decision de
  # Pascal du 2026-11-30). Seule la base climatique du noeud, l'Istress du PLAT (k = 1) a la RU de la
  # cellule, est constante par noeud avec sa serie meteo : c'est elle qui est interpolee (et le nombre
  # de jours de stress du plat). L'effet de k propre a la cellule (Istress topo - Istress plat, dans
  # son noeud) est garde et s'ajoute. Coin sans noeud voisin (bord de l'emprise, noeud sans cellule
  # valide) : son poids est reparti sur les coins presents (poids renormalises, rampe continue) ;
  # nombre de cellules concernees dans attr(, "parametres")$interp_bord.
  if (!pts && interpolation == "bilineaire" && interp_noeuds == "bilineaire" && length(sorties)) {
    e_k <- terra::ext(k)
    cle_n <- vapply(sorties, function(o) paste(o$col, o$lig), "")
    nouveau <- lapply(sorties, function(o) {
      xi <- xy[o$i, 1]; yi <- xy[o$i, 2]
      ax <- .axe_noeud(xi, e_k$xmin, e_k$xmax, node_res)
      ay <- .axe_noeud(e_k$ymax - yi, 0, e_k$ymax - e_k$ymin, node_res)   # lignes comptees depuis le haut
      c0 <- ax$c0; l0 <- ay$c0; tx <- ax$t; ty <- ay$t
      ru_i <- ru_c[o$i]
      bord <- rep(FALSE, length(xi))
      interp <- function(propre, champ, ru_x) {
        # Poids renormalises (decision de Pascal, 2026-11-30) : le poids d'un coin sans noeud voisin
        # (bord de l'emprise, noeud sans cellule valide) est reparti sur les coins presents. Les poids ne
        # dependent que de la position de la cellule dans son carre de noeuds, jamais de son noeud :
        # la rampe est donc continue d'un noeud au suivant, y compris au bord.
        acc <- numeric(length(xi)); wsom <- numeric(length(xi))
        for (dc in 0:1) for (dl in 0:1) {
          w <- (if (dc) tx else 1 - tx) * (if (dl) ty else 1 - ty)
          j <- match(paste(c0 + dc, l0 + dl), cle_n)
          val <- rep(NA_real_, length(xi))
          for (jj in unique(stats::na.omit(j))) {
            r <- which(j == jj)
            nb <- sorties[[jj]]
            val[r] <- .interp1(nb$U, nb[[champ]], ru_x[r])
          }
          present <- is.finite(val)
          bord <<- bord | !present
          acc <- acc + ifelse(present, w * val, 0)
          wsom <- wsom + ifelse(present, w, 0)
        }
        ifelse(wsom > 0, acc / wsom, propre)
      }
      # decalage = base interpolee - base du noeud propre, a la meme RU : la correction de
      # temperature par cellule (`dt_cellule`, mission 058) deja dans is_plat / is_topo est gardee
      decale <- function(champ, ru_x) {
        propre <- .interp1(o$U, o[[champ]], ru_x)
        interp(propre, champ, ru_x) - propre
      }
      d_q <- NULL
      if (nq) {
        ruq <- pmax(outer(ru_i, ru_decalages, "+"), ru_plancher)
        d_q <- vapply(seq_len(nq), function(j) decale("plat_is", ruq[, j]), numeric(length(ru_i)))
        d_q <- matrix(d_q, length(ru_i), nq)
      }
      list(is = decale("plat_is", ru_i), nj = decale("plat_nj", ru_i), q = d_q, bord = bord)
    })
    n_bord <- 0L
    cel_bord <- integer(0)
    for (q in seq_along(sorties)) {
      o <- sorties[[q]]; nv <- nouveau[[q]]
      ok <- is.finite(nv$is) & is.finite(o$is_plat)
      o$is_topo[ok] <- pmax(0, o$is_topo[ok] + nv$is[ok])   # Istress >= 0 comme nj_topo
      o$is_plat[ok] <- pmax(0, o$is_plat[ok] + nv$is[ok])
      okj <- is.finite(nv$nj) & is.finite(o$nj_plat)
      o$nj_topo[okj] <- pmax(0, o$nj_topo[okj] + nv$nj[okj])
      if (nq) {   # loi de la RU (mission 056) : chaque quantile suit la meme interpolation
        dq <- nv$q
        dq[!is.finite(dq)] <- 0
        o$is_q <- pmax(o$is_q + dq, 0)
      }
      n_bord <- n_bord + sum(nv$bord)
      cel_bord <- c(cel_bord, o$i[nv$bord])
      sorties[[q]] <- o
    }
    param$interp_bord <- n_bord
    param$interp_bord_cellules <- cel_bord   # indices de cellule de la grille (comptes exacts dans le polygone)
  }
  if (par_tables) {
    acc <- matrix(0, nrow(K), 4L, dimnames = list(NULL, c("k_sv", "is_plat", "is_topo", "nj_topo")))
    acc_q <- if (nq) matrix(0, nrow(K), nq) else NULL
    acc_w <- numeric(nrow(K))
  }
  ctl_ids <- integer(0)
  ctl_dir <- ctl_tab <- numeric(0)
  infos_u <- list()
  for (o in sorties) {
    if (inherits(o, "try-error") || is.null(o)) {
      stop("Carte hydrique : \u00e9chec du calcul d'une unit\u00e9 (maille ou n\u0153ud).",
           call. = FALSE)
    }
    if (par_tables) {
      # moyenne ponderee des valeurs des quatre noeuds les plus proches (mission 058)
      for (v in c("k_sv", "is_plat", "is_topo", "nj_topo")) {
        acc[o$i, v] <- acc[o$i, v] + o$wt * o[[v]]
      }
      if (nq) acc_q[o$i, ] <- acc_q[o$i, , drop = FALSE] + o$wt * (-o$is_q)
      acc_w[o$i] <- acc_w[o$i] + o$wt
    } else {
      res[o$i, "k_sv"] <- o$k_sv
      res[o$i, "is_plat"] <- o$is_plat
      res[o$i, "is_topo"] <- o$is_topo
      res[o$i, "nj_topo"] <- o$nj_topo
      if (nq) gq[o$i, ] <- -o$is_q
    }
    if (length(o$ctl)) {
      ctl_ids <- c(ctl_ids, o$ctl)
      ctl_dir <- c(ctl_dir, o$direct)
      ctl_tab <- c(ctl_tab, o$table)
    }
    infos_u[[length(infos_u) + 1L]] <- data.frame(maille = o$maille, n_noeuds_k = o$n_noeuds_k,
                                                  n_noeuds_ru = o$n_noeuds_ru, dT = o$dT)
  }
  if (par_tables) {
    ok <- acc_w > 0
    for (v in colnames(acc)) res[ok, v] <- acc[ok, v] / acc_w[ok]
    if (nq) gq[ok, ] <- acc_q[ok, , drop = FALSE] / acc_w[ok]
  }
  # ecart table / calcul direct, par maille SAFRAN (cellules de controle tirees par maille)
  ecarts <- list()
  for (m in mm) {
    j <- which(ma[ctl_ids] == m)
    if (!length(j)) next
    direct <- ctl_dir[j]
    e <- ctl_tab[j] - direct
    ecarts[[m]] <- data.frame(maille = m, n_controle = length(j),
                              is_direct_moyen = mean(direct),
                              ecart_moyen_abs = mean(abs(e)), ecart_max_abs = max(abs(e)),
                              ecart_relatif = if (mean(abs(direct)) > 0)
                                mean(abs(e)) / mean(abs(direct)) else NA_real_)
  }
  iu <- if (length(infos_u)) do.call(rbind, infos_u) else NULL
  infos <- lapply(mm, function(m) {
    u <- if (is.null(iu)) iu else iu[iu$maille %in% m, , drop = FALSE]
    data.frame(maille = m, latitude = lat_m[mailles$maille == m], altitude = unname(alt_m[m]),
               n_cellules = sum(ma == m & utile),
               n_noeuds_k = if (pts || !NROW(u)) NA_integer_ else as.integer(sum(u$n_noeuds_k)),
               n_noeuds_ru = if (NROW(u)) as.integer(max(u$n_noeuds_ru)) else NA_integer_,
               n_unites = NROW(u),
               dT_moyen = if (corr_t && NROW(u) && any(is.finite(u$dT))) mean(u$dT, na.rm = TRUE) else NA_real_,
               dT_min = if (corr_t && NROW(u) && any(is.finite(u$dT))) min(u$dT, na.rm = TRUE) else NA_real_,
               dT_max = if (corr_t && NROW(u) && any(is.finite(u$dT))) max(u$dT, na.rm = TRUE) else NA_real_)
  })
  res[, "grad_hydrique_carte"] <- -res[, "is_topo"]
  methode <- if (identical(k_methode, "climatique")) "biljou_climatique" else "biljou_topo"
  ecart <- if (length(ecarts)) do.call(rbind, ecarts) else
    data.frame(maille = character(), n_controle = integer(), is_direct_moyen = numeric(),
               ecart_moyen_abs = numeric(), ecart_max_abs = numeric(), ecart_relatif = numeric())
  rownames(ecart) <- NULL
  inf <- if (length(infos)) do.call(rbind, infos) else NULL
  if (!is.null(inf)) rownames(inf) <- NULL
  rendre(res, methode, ecart = ecart, mailles = inf,
         repli = if (methode == "biljou_climatique") "k = 1 (GRASS absent)" else NULL)
}

#' Écrire les couches de la carte hydrique
#'
#' Écrit `hydrique.tif` dans `out_dir/<ser_code>/` (couches `is_topo`, `nj_topo`,
#' `is_plat`, `k_sv`, `ru_maille` de [hydric_stress_grid()]), en **COG** si le pilote
#' GDAL `COG` est disponible, sinon en GeoTIFF tuilé compressé, comme [write_outputs()].
#' Si `synthetic = TRUE`, le fichier est préfixé `synth_` (CLAUDE.md). Les cellules hors
#' de `forest` (couche `foret` de [forest_mask()]) sont mises à `NA`.
#'
#' @param r `SpatRaster` de [hydric_stress_grid()] (EPSG:2154).
#' @param out_dir Dossier racine des sorties.
#' @param ser_code Code SER (sous-dossier).
#' @param forest `NULL` ou `SpatRaster` du masque forestier (couche `foret`).
#' @param synthetic `TRUE` pour préfixer le fichier par `synth_`.
#' @param cog Demander un COG.
#' @return Un `data.frame` (`fichier`, `format`), de façon invisible.
#' @examples
#' r <- terra::rast(xmin = 1015500, xmax = 1015550, ymin = 6793500, ymax = 6793550,
#'                  resolution = 20, crs = "EPSG:2154", nlyrs = 5)
#' terra::values(r) <- matrix(1, 4, 5)
#' names(r) <- c("is_topo", "nj_topo", "is_plat", "k_sv", "ru_maille")
#' w <- write_hydric_grid(r, tempdir(), "D11", synthetic = TRUE)
#' basename(w$fichier)
#' @export
write_hydric_grid <- function(r, out_dir, ser_code, forest = NULL, synthetic = FALSE,
                              cog = TRUE) {
  couches <- c("is_topo", "nj_topo", "is_plat", "k_sv", "ru_maille")
  if (!inherits(r, "SpatRaster") || !all(couches %in% names(r))) {
    stop("`r` doit \u00eatre un SpatRaster de hydric_stress_grid() (couches ",
         paste(couches, collapse = ", "), ").", call. = FALSE)
  }
  assert_crs_2154(r)
  if (!is.character(out_dir) || length(out_dir) != 1L || !nzchar(out_dir)) {
    stop("`out_dir` doit \u00eatre un chemin.", call. = FALSE)
  }
  if (!is.character(ser_code) || length(ser_code) != 1L || !nzchar(ser_code)) {
    stop("`ser_code` doit \u00eatre un code SER.", call. = FALSE)
  }
  h <- r[[couches]]
  if (!is.null(forest)) {
    assert_crs_2154(forest)
    h <- terra::mask(h, forest[["foret"]])
  }
  dir <- file.path(out_dir, ser_code)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  f <- file.path(dir, paste0(if (isTRUE(synthetic)) "synth_" else "", "hydrique.tif"))
  fmt <- .write_raster_cog(h, f, cog)
  invisible(data.frame(fichier = f, format = fmt, stringsAsFactors = FALSE))
}

#' Écrire les couches de la mission 039 (température corrigée, RU de carte, bilan latéral)
#'
#' Écrit chaque `SpatRaster` non `NULL` de `layers` dans `out_dir/<ser_code>/<nom>.tif`, en
#' COG si possible (comme [write_hydric_grid()]), préfixé `synth_` si `synthetic = TRUE`.
#'
#' @param layers Liste nommée de `SpatRaster` (EPSG:2154) ou `NULL`.
#' @param out_dir Dossier racine des sorties.
#' @param ser_code Code SER (sous-dossier).
#' @param synthetic `TRUE` pour préfixer les fichiers par `synth_`.
#' @param cog Demander un COG.
#' @return Un `data.frame` (`fichier`, `format`), de façon invisible.
#' @examples
#' r <- terra::rast(xmin = 1015500, xmax = 1015550, ymin = 6793500, ymax = 6793550,
#'                  resolution = 25, crs = "EPSG:2154", vals = 9)
#' names(r) <- "t_corr"
#' basename(write_layers(list(temperature_corrigee = r, vide = NULL), tempdir(), "D11",
#'                       synthetic = TRUE)$fichier)
#' @export
write_layers <- function(layers, out_dir, ser_code, synthetic = FALSE, cog = TRUE) {
  if (!is.list(layers) || is.null(names(layers)) || any(!nzchar(names(layers)))) {
    stop("`layers` doit \u00eatre une liste nomm\u00e9e de SpatRaster.", call. = FALSE)
  }
  if (!is.character(out_dir) || length(out_dir) != 1L || !nzchar(out_dir)) {
    stop("`out_dir` doit \u00eatre un chemin.", call. = FALSE)
  }
  if (!is.character(ser_code) || length(ser_code) != 1L || !nzchar(ser_code)) {
    stop("`ser_code` doit \u00eatre un code SER.", call. = FALSE)
  }
  layers <- Filter(Negate(is.null), layers)
  dir <- file.path(out_dir, ser_code)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  out <- lapply(names(layers), function(n) {
    r <- layers[[n]]
    if (!inherits(r, "SpatRaster")) stop("`layers$", n, "` n'est pas un SpatRaster.", call. = FALSE)
    assert_crs_2154(r)
    f <- file.path(dir, paste0(if (isTRUE(synthetic)) "synth_" else "", n, ".tif"))
    data.frame(fichier = f, format = .write_raster_cog(r, f, cog), stringsAsFactors = FALSE)
  })
  invisible(if (length(out)) do.call(rbind, out) else
    data.frame(fichier = character(), format = character()))
}

#' Compléter une RU de carte par la RU de la maille SAFRAN
#'
#' Les cellules sans RU apprise (géologie ou SoilGrids absents dans le disque de 700 m)
#' reçoivent la RU uniforme de leur maille ([ru_by_safran_cell()]) : la carte hydrique
#' n'a pas de trou là où elle en avait avant la mission 039. La part complétée est rendue
#' en attribut `part_completee` (perdu dans un store `targets` : la lire aussitôt).
#'
#' @param ru `SpatRaster` de RU (mm), EPSG:2154.
#' @param ru_mailles `data.frame` (`maille`, `ru_mm`) de [ru_by_safran_cell()].
#' @param safran `data.frame` SIM2 (colonnes `LAMBX`, `LAMBY`).
#' @return `SpatRaster` `ru_carte` (mm).
#' @examples
#' s <- read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv",
#'                               package = "sylvostation"))
#' m <- sylvostation:::.mailles_safran(s)[1, ]
#' r <- terra::rast(xmin = m$x - 50, xmax = m$x + 50, ymin = m$y - 50, ymax = m$y + 50,
#'                  resolution = 50, crs = "EPSG:2154", vals = c(NA, 120, 130, NA))
#' terra::values(ru_fill_by_cell(r, data.frame(maille = m$maille, ru_mm = 90), s))[, 1]
#' @export
ru_fill_by_cell <- function(ru, ru_mailles, safran) {
  if (!inherits(ru, "SpatRaster")) stop("`ru` doit \u00eatre un SpatRaster.", call. = FALSE)
  assert_crs_2154(ru)
  if (!is.data.frame(ru_mailles) || !all(c("maille", "ru_mm") %in% names(ru_mailles))) {
    stop("`ru_mailles` doit avoir les colonnes maille et ru_mm.", call. = FALSE)
  }
  v <- terra::values(ru[[1]], mat = FALSE)
  manque <- which(!is.finite(v))
  if (length(manque)) {
    xy <- terra::xyFromCell(ru, manque)            # x = est, y = nord
    ma <- .maille_proche_vec(xy[, 1], xy[, 2], .mailles_safran(.safran_norm(safran)))
    v[manque] <- ru_mailles$ru_mm[match(ma, ru_mailles$maille)]
  }
  out <- terra::rast(ru[[1]])
  terra::values(out) <- v
  names(out) <- "ru_carte"
  attr(out, "part_completee") <- length(manque) / max(1, length(v))
  out
}

#' Loi de la réserve utile apprise : décalages des quantiles des résidus de validation croisée
#'
#' Mission 056 (décision de Pascal du 2026-11-22). La RU apprise ([fit_gradient()]) n'a pas de
#' compétence locale (r = 0,05 aux placettes de l'emprise) : la carte hydrique ne doit pas la
#' présenter comme un nombre. Sa **loi** en chaque cellule est la prédiction plus les
#' résidus de validation croisée spatiale par blocs ([spatial_cv()], résidu = observé - prédit
#' hors bloc). Ces résidus sont ceux de placettes localisées à 700 m près : ils contiennent
#' l'incertitude de la RU à l'échelle de la cellule, sans variable fine.
#'
#' La loi est la même partout (écart constant), choisie contre trois variantes mesurées en
#' validation croisée par blocs sur la GRECO D (calage de l'intervalle à 80 %, sans fuite :
#' les quantiles viennent des résidus des autres plis) : résidus par lithologie, résidus
#' normalisés par l'écart-type de la forêt, forêt de quantiles (`ranger`, `quantreg`).
#' Toutes calent à 78-80 % ; la plus simple, qui ne coûte rien à la carte, est retenue.
#'
#' @param cv Résultat de [spatial_cv()] (éléments `predictions` avec `observe`, `predit`, et
#'   `plis`).
#' @param k Nombre de quantiles (19 par défaut) : niveaux au milieu de `k` tranches de même
#'   probabilité, `(j - 0,5) / k`. Avec `k` impair, le niveau 0,5 en fait partie.
#' @param niveau Niveau de l'intervalle dont on mesure le calage (0,8).
#' @return Une liste : `k`, `probs`, `decalages` (mm, croissants), `n`, `ecart_type_mm`,
#'   `biais_mm`, `niveau`, `calage` (`data.frame` : `pli`, `n`, `couverture`), `couverture`
#'   (part des placettes dans l'intervalle à `niveau`, tous plis), `largeur_moyenne_mm`,
#'   `statut`.
#' @examples
#' set.seed(1)
#' cv <- list(predictions = data.frame(observe = rnorm(200, 100, 50), predit = 100,
#'                                     sd = 1, pli = rep(1:5, 40)),
#'            plis = rep(1:5, 40))
#' ru_residual_law(cv, k = 9)$couverture
#' @export
ru_residual_law <- function(cv, k = 19L, niveau = 0.8) {
  p <- cv$predictions
  if (is.null(p) || !all(c("observe", "predit") %in% names(p))) {
    stop("`cv` doit venir de spatial_cv() (predictions$observe, predictions$predit).", call. = FALSE)
  }
  if (!is.numeric(k) || length(k) != 1L || k < 3 || k != round(k)) {
    stop("`k` doit \u00eatre un entier >= 3.", call. = FALSE)
  }
  if (!is.numeric(niveau) || length(niveau) != 1L || niveau <= 0 || niveau >= 1) {
    stop("`niveau` doit \u00eatre dans ]0 ; 1[.", call. = FALSE)
  }
  plis <- if (!is.null(cv$plis)) cv$plis else p$pli
  res <- p$observe - p$predit
  ok <- is.finite(res)
  if (sum(ok) < 30L) stop("Moins de 30 r\u00e9sidus de validation crois\u00e9e.", call. = FALSE)
  k <- as.integer(k)
  probs <- (seq_len(k) - 0.5) / k
  bornes <- c((1 - niveau) / 2, 1 - (1 - niveau) / 2)
  dans <- rep(NA, length(res))
  larg <- numeric(0)
  for (f in unique(plis[ok])) {
    te <- ok & plis == f
    q <- stats::quantile(res[ok & plis != f], bornes, names = FALSE)
    dans[te] <- res[te] >= q[1] & res[te] <= q[2]
    larg <- c(larg, q[2] - q[1])
  }
  calage <- do.call(rbind, lapply(sort(unique(plis[ok])), function(f) {
    i <- ok & plis == f
    data.frame(pli = f, n = sum(i), couverture = mean(dans[i]))
  }))
  list(k = k, probs = probs, decalages = stats::quantile(res[ok], probs, names = FALSE),
       n = sum(ok), ecart_type_mm = stats::sd(res[ok]), biais_mm = mean(res[ok]),
       niveau = niveau, calage = calage, couverture = mean(dans[ok]),
       largeur_moyenne_mm = mean(larg),
       statut = "provisoire (mission 056) : loi de l'ecart constant, a verifier hors GRECO D")
}

#' Probabilité de chaque classe hydrique par cellule
#'
#' Mission 056. L'indice -Istress croît avec la RU (BILJOU, à climat donné) : l'Istress calculé
#' pour `k` quantiles équiprobables de la RU ([ru_residual_law()], [hydric_stress_grid()]) donne
#' directement la loi du gradient hydrique de la cellule. La probabilité d'une classe est la part
#' des `k` quantiles qui y tombent (bornes GRECO du pipeline ; une valeur égale à une borne tombe
#' dans la classe supérieure, comme [discretise()]). La somme des probabilités vaut 1.
#'
#' @param grad_q `SpatRaster` à `k` couches (ou matrice cellules x `k`) du gradient hydrique
#'   (-Istress, plus haut = plus humide) aux quantiles équiprobables de la RU.
#' @param bornes Bornes croissantes des classes (`thresholds$hydric`) ; `length(bornes) + 1`
#'   classes.
#' @param prefixe Préfixe des classes (`"H"`).
#' @param egalite Règle quand plusieurs classes ont la même probabilité maximale (mission 056) :
#'   `"seche"` (défaut : la plus sèche), `"humide"` (la plus humide) ou `"mediane"` (la classe
#'   ex aequo la plus proche de celle qui contient la RU médiane de la loi, c'est-à-dire du
#'   quantile central ; à distance égale, la plus sèche). Les probabilités ne changent pas.
#' @return Même forme que `grad_q` : `prob_H1`... `prob_Hn`, `classe_h` (classe la plus
#'   probable, selon `egalite`), `fiabilite_h` (probabilité de cette classe, de 1 / n à 1),
#'   `grad_hydrique_classe` (gradient moyen des quantiles qui tombent dans la classe retenue :
#'   toujours dans les bornes de la classe, donc jamais en contradiction avec elle).
#'   `SpatRaster` ou `data.frame` ; `NA` hors des cellules calculées.
#' @examples
#' g <- matrix(c(-40, -35, -30, -5, -4, -3), 2, 3, byrow = TRUE)
#' class_probabilities(g, c(-31.01, -18.29, -9.56))
#' @export
class_probabilities <- function(grad_q, bornes, prefixe = "H",
                                egalite = c("seche", "humide", "mediane")) {
  egalite <- match.arg(egalite)
  if (!is.numeric(bornes) || !length(bornes) || anyNA(bornes) || is.unsorted(bornes, strictly = TRUE)) {
    stop("`bornes` doit \u00eatre num\u00e9rique, croissant, sans NA.", call. = FALSE)
  }
  est_rast <- inherits(grad_q, "SpatRaster")
  G <- if (est_rast) terra::values(grad_q, mat = TRUE) else as.matrix(grad_q)
  if (!is.numeric(G)) stop("`grad_q` doit \u00eatre num\u00e9rique.", call. = FALSE)
  nc <- length(bornes) + 1L
  cl <- matrix(findInterval(G, bornes) + 1L, nrow(G), ncol(G))
  cl[is.na(G)] <- NA_integer_
  n_ok <- rowSums(!is.na(cl))
  P <- matrix(vapply(seq_len(nc), function(c) rowSums(cl == c, na.rm = TRUE) / n_ok,
                     numeric(nrow(G))), nrow(G), nc)
  v <- n_ok > 0L
  P[!v, ] <- NA_real_
  classe <- rep(NA_integer_, nrow(G))
  Pv <- P[v, , drop = FALSE]
  classe[v] <- switch(egalite,
    seche = max.col(Pv, ties.method = "first"),
    humide = nc + 1L - max.col(Pv[, nc:1, drop = FALSE], ties.method = "first"),
    mediane = {
      # classe du quantile central ; parmi les classes ex aequo, la plus proche, puis la plus seche
      cmed <- cl[v, ceiling(ncol(cl) / 2)]
      ex <- Pv >= apply(Pv, 1, max) - 1e-12
      d <- abs(outer(cmed, seq_len(nc), "-"))
      d[!ex] <- Inf
      max.col(-d, ties.method = "first")
    })
  fiab <- rep(NA_real_, nrow(G))
  fiab[v] <- P[cbind(which(v), classe[v])]
  # gradient moyen conditionnel a la classe retenue (au moins un quantile y tombe)
  gcl <- rep(NA_real_, nrow(G))
  dans <- cl[v, , drop = FALSE] == classe[v]
  dans[is.na(dans)] <- FALSE
  gcl[v] <- rowSums(G[v, , drop = FALSE] * dans, na.rm = TRUE) / rowSums(dans)
  out <- cbind(P, classe, fiab, gcl)
  colnames(out) <- c(paste0("prob_", prefixe, seq_len(nc)), paste0("classe_", tolower(prefixe)),
                     paste0("fiabilite_", tolower(prefixe)), "grad_hydrique_classe")
  if (est_rast) {
    r <- terra::rast(grad_q, nlyrs = ncol(out))
    terra::values(r) <- out
    names(r) <- colnames(out)
    return(r)
  }
  as.data.frame(out)
}

#' Fiabilité de la composante hydrique de chaque type
#'
#' Mission 056. Pour chaque type, probabilité moyenne, sur ses cellules, de **la classe H du
#' type** (numéro lu dans le code du type, après fusions de types rares) : c'est la fiabilité de
#' la composante hydrique du type tel qu'il est publié.
#'
#' @param proba `SpatRaster` de [class_probabilities()] (couches `prob_H1`...).
#' @param cells Numéros de cellule de `proba` (une ligne par cellule typée).
#' @param types Type de chaque cellule (`"T2-H1-B3"`, même longueur que `cells`).
#' @return Vecteur nommé par type.
#' @examples
#' p <- class_probabilities(matrix(c(-40, -40, -12, -5), 2, 2), c(-31.01, -18.29, -9.56))
#' r <- terra::rast(nrows = 1, ncols = 2, xmin = 0, xmax = 2, ymin = 0, ymax = 1,
#'                  crs = "EPSG:2154", nlyrs = ncol(p))
#' terra::values(r) <- as.matrix(p)
#' names(r) <- names(p)
#' type_hydric_reliability(r, 1:2, c("T1-H1-B1", "T1-H3-B1"))
#' @export
type_hydric_reliability <- function(proba, cells, types) {
  if (!inherits(proba, "SpatRaster")) stop("`proba` doit \u00eatre un SpatRaster.", call. = FALSE)
  if (length(cells) != length(types)) stop("`cells` et `types` : m\u00eame longueur.", call. = FALSE)
  pn <- grep("^prob_H", names(proba), value = TRUE)
  P <- terra::values(proba[[pn]], mat = TRUE)[cells, , drop = FALSE]
  ch <- suppressWarnings(as.integer(sub(".*H([0-9]+).*", "\\1", types)))
  ok <- is.finite(ch) & ch >= 1L & ch <= length(pn)
  ph <- rep(NA_real_, length(ch))
  ph[ok] <- P[cbind(which(ok), ch[ok])]
  r <- tapply(ph, types, mean)
  stats::setNames(as.numeric(r), names(r))
}

#' Parts de surface des classes hydriques, en probabilités et en classe la plus probable
#'
#' Mission 056. Pour les cellules typées : part de chaque classe H en espérance des probabilités,
#' en classe la plus probable, fiabilité moyenne des cellules de la classe, et parts des placettes
#' (de la GRECO ; de l'emprise) classées avec les mêmes bornes. Les placettes de la GRECO valent
#' 25 % par classe par construction (les bornes en sont les quartiles).
#'
#' @param proba `SpatRaster` de [class_probabilities()].
#' @param cells Numéros de cellule typée de `proba`.
#' @param bornes Bornes hydriques (`thresholds$hydric`).
#' @param plac_greco,plac_emprise Gradient hydrique (-Istress) des placettes de la GRECO, puis de
#'   celles de l'emprise (`NA` écartés).
#' @return `data.frame` : `classe`, `part_esperance`, `part_plus_probable`, `part_placettes_greco`,
#'   `part_placettes_emprise`, `fiabilite_moyenne`, `n_cellules`, `n_placettes_emprise`.
#' @examples
#' p <- class_probabilities(matrix(c(-40, -40, -12, -5), 2, 2), c(-31.01, -18.29, -9.56))
#' r <- terra::rast(nrows = 1, ncols = 2, xmin = 0, xmax = 2, ymin = 0, ymax = 1,
#'                  crs = "EPSG:2154", nlyrs = ncol(p))
#' terra::values(r) <- as.matrix(p)
#' names(r) <- names(p)
#' hydric_class_shares(r, 1:2, c(-31.01, -18.29, -9.56), c(-40, -20, -10, -5), c(-40, -5))
#' @export
hydric_class_shares <- function(proba, cells, bornes, plac_greco, plac_emprise) {
  pn <- grep("^prob_H", names(proba), value = TRUE)
  nc <- length(pn)
  P <- terra::values(proba[[pn]], mat = TRUE)[cells, , drop = FALSE]
  cl <- terra::values(proba[["classe_h"]], mat = FALSE)[cells]
  fi <- terra::values(proba[["fiabilite_h"]], mat = FALSE)[cells]
  part <- function(x) {
    x <- x[is.finite(x)]
    as.numeric(table(factor(findInterval(x, bornes) + 1L, seq_len(nc)))) / max(1, length(x))
  }
  data.frame(classe = sub("prob_", "", pn),
             part_esperance = as.numeric(colMeans(P)),
             part_plus_probable = as.numeric(table(factor(cl, seq_len(nc)))) / length(cl),
             part_placettes_greco = part(plac_greco),
             part_placettes_emprise = part(plac_emprise),
             fiabilite_moyenne = as.numeric(tapply(fi, factor(cl, seq_len(nc)), mean)),
             n_cellules = length(cl), n_placettes_emprise = sum(is.finite(plac_emprise)))
}

#' Nombre de cellules renseignées par maille SAFRAN, dans le polygone
#'
#' Pour chaque maille SAFRAN (la plus proche du centre de la cellule, comme `hydric_stress_grid()`),
#' compte les cellules de `r` qui ont une valeur et sont dans `masque` ([polygon_mask()]).
#'
#' @param r `SpatRaster` (une couche), EPSG:2154.
#' @param masque `SpatRaster` de [polygon_mask()] ou `NULL`.
#' @param mailles Noms de mailles `"LAMBX_LAMBY"` (une par ligne du résultat).
#' @return Un vecteur entier, dans l'ordre de `mailles`.
#' @examples
#' r <- terra::rast(xmin = 1015000, xmax = 1015100, ymin = 6793000, ymax = 6793100,
#'                  resolution = 20, crs = "EPSG:2154", vals = 1)
#' mesh_cell_counts(r, NULL, "9640_23690")
#' @export
mesh_cell_counts <- function(r, masque, mailles) {
  assert_crs_2154(r)
  xy <- do.call(rbind, strsplit(as.character(mailles), "_", fixed = TRUE))
  m <- .mailles_safran(data.frame(LAMBX = as.numeric(xy[, 1]), LAMBY = as.numeric(xy[, 2])))
  v <- terra::values(r[[1]], mat = FALSE)
  ok <- !is.na(v)
  if (!is.null(masque)) ok <- ok & !is.na(terra::values(masque, mat = FALSE))
  cel <- which(ok)
  p <- terra::xyFromCell(r, cel)
  ma <- .maille_proche_vec(p[, 1], p[, 2], m)
  as.integer(table(factor(ma, as.character(mailles))))
}
