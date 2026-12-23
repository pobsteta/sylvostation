# Typologie : discrétisation des gradients, fusion des types rares, contrôle
# par classification non supervisée (mission 009, brief technique § 4 étape 6).
# Aucun réseau, aucun effet de bord : tout est renvoyé en valeur.
# Aucune extraction de variable fine n'a lieu ici (les gradients sont déjà
# prédits) : la règle bloquante n'est donc pas appelée dans ce fichier.

#' Seuils provisoires de discrétisation des gradients
#'
#' Calcule, pour chaque gradient, des seuils par **quantiles** (classes de même
#' effectif). Ces seuils sont **provisoires** : ils ne sont pas écologiquement
#' lisibles et doivent être remplacés par des seuils fixés avec Pascal avant le
#' gel de la phase 1 (SER vosgiennes). L'objet renvoyé porte l'attribut
#' `provisoire = TRUE`.
#'
#' @param gradients Tableau de gradients (colonnes numériques).
#' @param n_classes Vecteur nommé : nombre de classes par gradient. Les noms sont
#'   ceux des colonnes de `gradients`. Défaut : 4 classes par gradient (mission 048,
#'   décision de Pascal du 2026-11-21).
#' @return Une liste nommée de vecteurs de seuils croissants (une classe de plus que
#'   de seuils), avec l'attribut `provisoire = TRUE` et les attributs `source` et `n`
#'   (vecteurs nommés : d'où viennent les seuils, sur combien de lignes), lus par
#'   [thresholds_table()]. Ces seuils sont ceux de la **démonstration** : quantiles des
#'   cellules de l'emprise ; en mode réel, voir [greco_thresholds()].
#' @examples
#' set.seed(1)
#' g <- data.frame(trophic = rnorm(100), hydric = rnorm(100), bioclim = rnorm(100))
#' default_thresholds(g)
#' @export
default_thresholds <- function(gradients,
                               n_classes = c(trophic = 4L, hydric = 4L, bioclim = 4L)) {
  g <- .drop_geom(gradients)
  if (is.null(names(n_classes)) || anyNA(n_classes) || any(n_classes < 1)) {
    stop("`n_classes` doit \u00eatre un vecteur nomm\u00e9 d'entiers >= 1.", call. = FALSE)
  }
  absents <- setdiff(names(n_classes), names(g))
  if (length(absents)) {
    stop("Gradients absents de `gradients` : ", paste(absents, collapse = ", "), ".",
         call. = FALSE)
  }
  th <- lapply(names(n_classes), function(nm) {
    x <- g[[nm]]
    if (!is.numeric(x)) stop("Le gradient `", nm, "` doit \u00eatre num\u00e9rique.", call. = FALSE)
    k <- as.integer(n_classes[[nm]])
    if (k == 1L) return(numeric(0))
    unique(unname(stats::quantile(x, probs = seq_len(k - 1L) / k, na.rm = TRUE,
                                  names = FALSE)))
  })
  names(th) <- names(n_classes)
  attr(th, "provisoire") <- TRUE
  attr(th, "source") <- stats::setNames(
    rep("quantiles des cellules de l'emprise", length(th)), names(th))
  attr(th, "n") <- stats::setNames(
    vapply(names(th), function(nm) sum(!is.na(g[[nm]])), integer(1)), names(th))
  th
}

#' Seuils des gradients calculés sur les placettes IFN d'une GRECO
#'
#' Calcule, pour chaque gradient, des bornes de classes par **quantiles des placettes IFN
#' de toute la GRECO** (quartiles pour 4 classes), et non plus des cellules de l'emprise :
#' un même code de type veut ainsi dire la même chose dans toutes les SER d'une GRECO,
#' y compris pour une forêt à cheval sur deux SER (mission 048). La grille IFN est un
#' échantillon systématique de la forêt : ses quartiles approchent ceux de la surface
#' forestière de la GRECO.
#'
#' Ce que la fonction reçoit est une **valeur par placette** déjà choisie par l'appelant,
#' sur l'échelle de la carte (voir [greco_plot_values()]) ; aucune variable fine n'est lue
#' ici (règle des 700 m). Les NA sont écartés gradient par gradient (le nombre de placettes
#' peut différer d'un gradient à l'autre). Si les quantiles ne sont pas strictement
#' croissants (trop d'ex aequo), la fonction s'arrête plutôt que de réduire en silence le
#' nombre de classes.
#'
#' @param placettes Tableau (une ligne par placette) de colonnes numériques, une par
#'   gradient ; un `sf` est accepté (la géométrie est ignorée).
#' @param n_classes Vecteur nommé : nombre de classes par gradient (défaut : 4 partout).
#' @param source Texte : d'où viennent les valeurs (par exemple « placettes IFN de la
#'   GRECO D, prédiction hors sac du modèle »). Un vecteur nommé par gradient est accepté.
#' @param min_placettes Effectif minimal par gradient (défaut 100, **provisoire** ; le pipeline réel passe 30 seulement en mode hors ligne, `offline: true`, dont l'extrait n'a que quelques dizaines de placettes) :
#'   en dessous, la fonction s'arrête (des bornes sur trop peu de placettes ne tiennent pas).
#' @return Comme [default_thresholds()] : liste nommée de bornes strictement croissantes,
#'   attributs `provisoire = TRUE` (libellés provisoires), `source` et `n` par gradient.
#' @examples
#' set.seed(1)
#' p <- data.frame(trophic = rnorm(300, 4.5), hydric = rnorm(300, -25, 8),
#'                 bioclim = rnorm(300))
#' th <- greco_thresholds(p, source = "placettes d'essai")
#' thresholds_table(th)
#' @export
greco_thresholds <- function(placettes, n_classes = c(trophic = 4L, hydric = 4L, bioclim = 4L),
                             source = "placettes IFN de la GRECO", min_placettes = 100L) {
  g <- .drop_geom(placettes)
  if (is.null(names(n_classes)) || anyNA(n_classes) || any(n_classes < 2)) {
    stop("`n_classes` doit \u00eatre un vecteur nomm\u00e9 d'entiers >= 2.", call. = FALSE)
  }
  absents <- setdiff(names(n_classes), names(g))
  if (length(absents)) {
    stop("Gradients absents de `placettes` : ", paste(absents, collapse = ", "), ".",
         call. = FALSE)
  }
  src <- if (length(source) == 1L) stats::setNames(rep(source, length(n_classes)), names(n_classes)) else
    source[names(n_classes)]
  if (anyNA(src)) stop("`source` doit \u00eatre un texte ou un vecteur nomm\u00e9 par gradient.",
                       call. = FALSE)
  nn <- integer(0)
  th <- lapply(names(n_classes), function(nm) {
    x <- g[[nm]]
    if (!is.numeric(x)) stop("Le gradient `", nm, "` doit \u00eatre num\u00e9rique.", call. = FALSE)
    x <- x[is.finite(x)]
    if (length(x) < min_placettes) {
      stop("Gradient `", nm, "` : ", length(x), " placette(s) seulement (minimum ", min_placettes,
           ") ; bornes de GRECO non calcul\u00e9es.", call. = FALSE)
    }
    k <- as.integer(n_classes[[nm]])
    b <- unname(stats::quantile(x, probs = seq_len(k - 1L) / k, names = FALSE))
    if (is.unsorted(b, strictly = TRUE)) {
      stop("Gradient `", nm, "` : bornes non strictement croissantes (trop de valeurs ",
           "identiques) ; moins de ", k, " classes distinctes.", call. = FALSE)
    }
    nn[[nm]] <<- length(x)
    b
  })
  names(th) <- names(n_classes)
  attr(th, "provisoire") <- TRUE
  attr(th, "source") <- src
  attr(th, "n") <- nn[names(th)]
  th
}

#' Table des seuils de la typologie
#'
#' Met en table les bornes de [default_thresholds()] ou [greco_thresholds()], avec leur
#' source et le nombre de lignes sur lesquelles elles sont calculées : c'est la sortie
#' `seuils_types.csv`, qui dit d'où viennent les bornes.
#'
#' @param thresholds Seuils (liste nommée avec attributs `source` et `n`).
#' @return Un `data.frame` : `gradient`, `n_classes`, `bornes` (valeurs séparées par
#'   `" | "`, 6 chiffres significatifs), `source`, `n_placettes` (nombre de lignes : placettes
#'   ou cellules selon la source, dite dans `source`).
#' @examples
#' thresholds_table(default_thresholds(data.frame(trophic = 1:100, hydric = 1:100,
#'                                                bioclim = 1:100)))
#' @export
thresholds_table <- function(thresholds) {
  if (!is.list(thresholds) || is.null(names(thresholds)) || !length(thresholds)) {
    stop("`thresholds` doit \u00eatre une liste nomm\u00e9e de seuils par gradient.", call. = FALSE)
  }
  nm <- names(thresholds)
  src <- attr(thresholds, "source"); n <- attr(thresholds, "n")
  data.frame(
    gradient = nm,
    n_classes = vapply(thresholds, function(b) length(b) + 1L, integer(1)),
    bornes = vapply(thresholds, function(b) paste(format(signif(b, 6), trim = TRUE),
                                                  collapse = " | "), ""),
    source = if (is.null(src)) NA_character_ else unname(src[nm]),
    n_placettes = if (is.null(n)) NA_integer_ else as.integer(unname(n[nm])),
    row.names = NULL, stringsAsFactors = FALSE)
}

#' Valeur de chaque gradient aux placettes IFN, sur l'échelle de la carte
#'
#' Prépare le tableau que [greco_thresholds()] découpe en quartiles. Choix (mission 048,
#' mesures sur le store de la mission 044) :
#'
#' * **trophique** : prédiction **hors sac** (OOB) du modèle aux placettes, c'est-à-dire la
#'   grandeur cartographiée (sortie d'un modèle, plus resserrée que la valeur observée) ;
#'   chaque placette est prédite sans l'avoir servi à l'ajuster. L'étanchéité n'est pas totale :
#'   l'encodage de la lithologie du modèle trophique est fait avec toute la partie d'apprentissage
#'   (`oof = FALSE`, choix de la mission 035), si bien que la valeur de la placette y entre un peu ;
#'   la prédiction OOB est donc légèrement optimiste ;
#' * **hydrique** : l'indice calculé aux placettes (`-Istress`, BILJOU, sans relief fin :
#'   règle des 700 m). La carte hydrique n'est pas un modèle mais le même calcul avec
#'   le rayonnement de la pente ; la prédiction du modèle hydrique n'est pas la grandeur
#'   cartographiée et n'est pas utilisée. Les deux échelles ne sont **pas identiques**
#'   (relief fin et réserve utile de la maille absents des placettes) ;
#' * **bioclimat** : le score de [apply_bioclim()] aux placettes (même axe que la carte).
#'
#' @param placettes Tableau des placettes (colonnes `id_placette`, `hydric`, `bioclim`) ;
#'   un `sf` est accepté.
#' @param modele_trophique Modèle `sylvo_gradient` de méthode `ranger` ([fit_gradient()]).
#' @param donnees_trophiques Données passées à [fit_gradient()] pour ce modèle (les lignes
#'   ajustées sont `modele_trophique$rows` ; colonne `id_placette`).
#' @return Un `data.frame` `trophic`, `hydric`, `bioclim`, une ligne par placette de
#'   `placettes` (NA là où la valeur manque ou où la placette n'a pas servi au modèle).
#' @examples
#' \dontrun{
#' greco_plot_values(ifn_gradients, models$trophic, train$trophic)
#' }
#' @export
greco_plot_values <- function(placettes, modele_trophique, donnees_trophiques) {
  if (!inherits(modele_trophique, "sylvo_gradient") || !identical(modele_trophique$method, "ranger")) {
    stop("`modele_trophique` doit \u00eatre un mod\u00e8le ranger de fit_gradient().", call. = FALSE)
  }
  p <- .drop_geom(placettes)
  d <- .drop_geom(donnees_trophiques)
  oob <- modele_trophique$fit$predictions
  if (length(oob) != length(modele_trophique$rows)) {
    stop("Pr\u00e9dictions hors sac absentes du mod\u00e8le.", call. = FALSE)
  }
  if (!all(c("id_placette", "hydric", "bioclim") %in% names(p)) || !"id_placette" %in% names(d)) {
    stop("`placettes` doit avoir les colonnes id_placette, hydric, bioclim.", call. = FALSE)
  }
  id <- d$id_placette[modele_trophique$rows]
  data.frame(trophic = as.numeric(oob[match(p$id_placette, id)]),
             hydric = as.numeric(p$hydric), bioclim = as.numeric(p$bioclim))
}

.prefixes_gradients <- function(noms) {
  p <- toupper(substr(noms, 1, 1))
  if (anyDuplicated(p)) p <- paste0("G", seq_along(noms))
  p
}

#' Discrétiser les gradients en classes et former les types
#'
#' Pour chaque gradient, attribue une classe (1 = valeurs les plus basses) selon des
#' seuils, puis croise les classes : la combinaison est le **type** (par exemple
#' `T2-H1-B1`, préfixe = initiale du gradient). Une valeur égale à un seuil tombe
#' dans la classe supérieure. Une valeur manquante donne une classe et un type `NA`.
#'
#' @param gradients Tableau de gradients (colonnes numériques) ; un `sf` est accepté
#'   (la géométrie est ignorée).
#' @param thresholds Liste nommée de seuils par gradient (voir [default_thresholds()]).
#'   Défaut : seuils **provisoires** par quantiles.
#' @param classes `NULL` ou liste nommée de classes imposées (entiers, une par ligne) pour
#'   certains gradients, qui remplacent la classe tirée du seuil (mission 056 : classe hydrique
#'   la plus probable de [class_probabilities()], dont la valeur n'est pas celle du gradient
#'   continu). Le gradient doit aussi figurer dans `thresholds` (nombre de classes).
#' @return Un `data.frame` de même nombre de lignes que `gradients` : une colonne
#'   entière `<gradient>_cl` par gradient seuillé et une colonne `type` (caractère).
#'   Attributs : `thresholds`, `provisoire` (`TRUE` si les seuils le sont) et
#'   `synthetic` (hérité de `gradients`).
#' @examples
#' set.seed(1)
#' g <- data.frame(trophic = rnorm(200), hydric = rnorm(200), bioclim = rnorm(200))
#' head(discretise(g))
#' @export
discretise <- function(gradients, thresholds = default_thresholds(gradients), classes = NULL) {
  g <- .drop_geom(gradients)
  if (!is.null(classes)) {
    if (!is.list(classes) || is.null(names(classes)) || !all(names(classes) %in% names(thresholds))) {
      stop("`classes` doit \u00eatre une liste nomm\u00e9e de gradients pr\u00e9sents dans `thresholds`.",
           call. = FALSE)
    }
    for (nm in names(classes)) {
      cc <- classes[[nm]]
      if (length(cc) != nrow(g) || !is.numeric(cc) ||
          any(cc[!is.na(cc)] < 1 | cc[!is.na(cc)] > length(thresholds[[nm]]) + 1L)) {
        stop("`classes$", nm, "` doit avoir une classe valide par ligne.", call. = FALSE)
      }
    }
  }
  if (!is.list(thresholds) || is.null(names(thresholds)) || !length(thresholds)) {
    stop("`thresholds` doit \u00eatre une liste nomm\u00e9e de seuils par gradient.", call. = FALSE)
  }
  absents <- setdiff(names(thresholds), names(g))
  if (length(absents)) {
    stop("Gradients absents de `gradients` : ", paste(absents, collapse = ", "), ".",
         call. = FALSE)
  }
  for (nm in names(thresholds)) {
    s <- thresholds[[nm]]
    if (!is.numeric(g[[nm]])) stop("Le gradient `", nm, "` doit \u00eatre num\u00e9rique.", call. = FALSE)
    if (!is.numeric(s) || anyNA(s) || is.unsorted(s, strictly = TRUE)) {
      stop("Les seuils de `", nm, "` doivent \u00eatre num\u00e9riques, sans NA, strictement croissants.",
           call. = FALSE)
    }
  }
  cls <- lapply(names(thresholds), function(nm) {
    x <- g[[nm]]
    r <- findInterval(x, as.numeric(thresholds[[nm]])) + 1L
    r[is.na(x)] <- NA_integer_
    if (nm %in% names(classes)) r <- as.integer(classes[[nm]])
    r
  })
  names(cls) <- paste0(names(thresholds), "_cl")
  out <- as.data.frame(cls, stringsAsFactors = FALSE)
  pref <- .prefixes_gradients(names(thresholds))
  parts <- Map(function(p, v) paste0(p, v), pref, cls)
  out$type <- do.call(paste, c(unname(parts), sep = "-"))
  na_ligne <- Reduce(`|`, lapply(cls, is.na))
  out$type[na_ligne] <- NA_character_
  attr(out, "thresholds") <- thresholds
  attr(out, "provisoire") <- isTRUE(attr(thresholds, "provisoire"))
  attr(out, "synthetic") <- isTRUE(attr(gradients, "synthetic")) ||
    ("synthetic" %in% names(g) && all(g$synthetic %in% TRUE))
  out
}

#' Fusionner les types rares avec le type voisin le plus proche
#'
#' Un type est **rare** s'il couvre moins de `area_min` de la surface forestière ou
#' compte moins de `n_min` placettes (1 % et 15 d'après le brief, valeurs
#' **provisoires** à confirmer). Les types rares sont fusionnés un à un, le moins
#' étendu d'abord, avec le type le plus proche (distance euclidienne entre
#' combinaisons de classes, dans l'espace des colonnes `gradients`) ; en cas
#' d'égalité de distance, le plus étendu. Les surfaces et effectifs sont recalculés
#' après chaque fusion. Les stations azonales (alluviales, tourbeuses, éboulis) sont retirées
#' des types ensuite, hors de cette fonction ([apply_azonal()], mission 055).
#'
#' @param types Tableau issu de [discretise()] : lignes = unités de surface (par
#'   exemple cellules du raster), colonne `type` et colonnes de classes.
#' @param area_min Part minimale de surface forestière (0,01 par défaut).
#' @param n_min Nombre minimal de placettes (15 par défaut).
#' @param gradients Noms des colonnes de classes définissant l'espace des distances
#'   (défaut : toutes les colonnes se terminant par `_cl`).
#' @param area Surface de chaque ligne de `types` (défaut : 1 par ligne, cellules de
#'   même taille).
#' @param plots Vecteur des types des **placettes** (un élément par placette, par
#'   exemple le `type` issu de [discretise()] appliqué aux gradients des placettes).
#'   Si `NULL`, les lignes de `types` sont comptées comme placettes.
#' @return `types` avec `type` mis à jour, la colonne `type_initial` et les
#'   attributs `merges` (table de traçabilité : `etape`, `de`, `vers`, `distance`,
#'   `motif`, `part_surface`, `n_placettes`), `plots` (types des placettes après
#'   fusion, si fournis) et `provisoire = TRUE`.
#' @examples
#' set.seed(1)
#' g <- data.frame(trophic = rnorm(500), hydric = rnorm(500), bioclim = rnorm(500))
#' t <- discretise(g)
#' attr(merge_rare(t, n_min = 30), "merges")
#' @export
merge_rare <- function(types, area_min = 0.01, n_min = 15, gradients = NULL,
                       area = NULL, plots = NULL) {
  if (!is.data.frame(types) || !"type" %in% names(types)) {
    stop("`types` doit \u00eatre un tableau avec une colonne `type` (voir discretise()).",
         call. = FALSE)
  }
  if (is.null(gradients)) gradients <- grep("_cl$", names(types), value = TRUE)
  if (!length(gradients) || !all(gradients %in% names(types))) {
    stop("`gradients` : colonnes de classes introuvables dans `types`.", call. = FALSE)
  }
  if (!is.numeric(area_min) || length(area_min) != 1L || area_min < 0 || area_min >= 1) {
    stop("`area_min` doit \u00eatre une part dans [0 ; 1[.", call. = FALSE)
  }
  if (!is.numeric(n_min) || length(n_min) != 1L || n_min < 0) {
    stop("`n_min` doit \u00eatre un nombre >= 0.", call. = FALSE)
  }
  n <- nrow(types)
  if (is.null(area)) area <- rep(1, n)
  if (length(area) != n || !is.numeric(area) || anyNA(area) || any(area < 0)) {
    stop("`area` doit \u00eatre num\u00e9rique, sans NA, de la longueur de `types`.", call. = FALSE)
  }
  lab <- as.character(types$type)
  plt <- if (is.null(plots)) NULL else as.character(plots)
  coord <- unique(types[!is.na(types$type), c("type", gradients), drop = FALSE])
  coord$type <- as.character(coord$type)
  if (anyDuplicated(coord$type)) {
    stop("Un m\u00eame `type` correspond \u00e0 plusieurs combinaisons de classes.", call. = FALSE)
  }
  xy <- as.matrix(coord[, gradients, drop = FALSE])
  rownames(xy) <- coord$type
  if (!is.null(plt) && !all(plt[!is.na(plt)] %in% coord$type)) {
    stop("`plots` contient des types absents de `types`.", call. = FALSE)
  }

  stats_types <- function() {
    ok <- !is.na(lab)
    a <- tapply(area[ok], lab[ok], sum)
    cnt <- if (is.null(plt)) table(lab[ok]) else table(plt[!is.na(plt)])
    cnt <- as.integer(cnt[names(a)])
    cnt[is.na(cnt)] <- 0L
    data.frame(type = names(a), part = as.numeric(a) / sum(a), n = cnt,
               stringsAsFactors = FALSE)
  }
  journal <- list()
  etape <- 0L
  repeat {
    st <- stats_types()
    rare <- st$part < area_min | st$n < n_min
    if (!any(rare) || nrow(st) < 2L) break
    r <- st[rare, , drop = FALSE]
    r <- r[order(r$part, r$n), , drop = FALSE][1L, ]
    autres <- st[st$type != r$type, , drop = FALSE]
    ref <- matrix(xy[r$type, ], nrow(autres), length(gradients), byrow = TRUE)
    d <- sqrt(rowSums((xy[autres$type, , drop = FALSE] - ref)^2))
    j <- order(d, -autres$part)[1L]
    dest <- autres$type[j]
    motif <- paste(c(if (r$part < area_min) "surface", if (r$n < n_min) "placettes"),
                   collapse = "+")
    etape <- etape + 1L
    journal[[etape]] <- data.frame(etape = etape, de = r$type, vers = dest,
                                   distance = unname(d[j]), motif = motif,
                                   part_surface = r$part, n_placettes = r$n,
                                   stringsAsFactors = FALSE)
    lab[!is.na(lab) & lab == r$type] <- dest
    if (!is.null(plt)) plt[!is.na(plt) & plt == r$type] <- dest
  }
  out <- types
  out$type_initial <- as.character(types$type)
  out$type <- lab
  attr(out, "merges") <- if (length(journal)) do.call(rbind, journal) else
    data.frame(etape = integer(), de = character(), vers = character(),
               distance = numeric(), motif = character(),
               part_surface = numeric(), n_placettes = integer(),
               stringsAsFactors = FALSE)
  attr(out, "plots") <- plt
  attr(out, "provisoire") <- TRUE
  out
}

# Indice de Rand ajusté entre deux partitions (Hubert et Arabie, 1985).
.adjusted_rand <- function(a, b) {
  ok <- !is.na(a) & !is.na(b)
  tab <- table(a[ok], b[ok])
  n <- sum(tab)
  if (n < 2) return(NA_real_)
  c2 <- function(x) x * (x - 1) / 2
  somme <- sum(c2(tab))
  sa <- sum(c2(rowSums(tab)))
  sb <- sum(c2(colSums(tab)))
  attendu <- sa * sb / c2(n)
  maxi <- (sa + sb) / 2
  if (maxi == attendu) return(1)
  (somme - attendu) / (maxi - attendu)
}

#' Contrôle de la typologie par classification non supervisée (PAM)
#'
#' Variante de contrôle du brief : classification PAM sur les gradients centrés
#' réduits pour chaque nombre de groupes `k`, choix de `k` par la largeur moyenne de
#' silhouette, et comparaison avec la typologie par seuils par l'**indice de Rand
#' ajusté** (1 = partitions identiques, ~0 = accord dû au hasard). Au-delà de
#' `max_n` lignes, un sous-échantillon aléatoire (graine `seed`) est utilisé, le
#' PAM étant quadratique. Les lignes incomplètes sont écartées.
#'
#' @param gradients Tableau de gradients numériques.
#' @param k Nombres de groupes à essayer (2 à 20 par défaut).
#' @param types Typologie par seuils (vecteur de la longueur de `gradients`, ou
#'   tableau avec colonne `type`) ; `NULL` : pas de comparaison.
#' @param max_n Taille maximale du sous-échantillon (1500 par défaut).
#' @param seed Graine du sous-échantillonnage.
#' @return Une liste : `silhouette` (tableau `k`, `largeur`), `k_best`, `clusters`
#'   (groupes du meilleur `k`), `rows` (indices des lignes utilisées), `ari` (Rand
#'   ajusté pour `k_best`, ou `NA`), `ari_par_k` (idem pour chaque `k`).
#' @examples
#' set.seed(1)
#' g <- data.frame(a = c(rnorm(40), rnorm(40, 5)), b = c(rnorm(40), rnorm(40, 5)))
#' cluster_check(g, k = 2:4)$k_best
#' @export
cluster_check <- function(gradients, k = 2:20, types = NULL, max_n = 1500L, seed = 1L) {
  if (!requireNamespace("cluster", quietly = TRUE)) {
    stop("Le paquet 'cluster' est requis.", call. = FALSE)
  }
  g <- .drop_geom(gradients)
  g <- g[, vapply(g, is.numeric, logical(1)), drop = FALSE]
  if (!ncol(g)) stop("`gradients` ne contient aucune colonne num\u00e9rique.", call. = FALSE)
  if (!is.null(types)) {
    if (is.data.frame(types)) types <- types$type
    if (length(types) != nrow(g)) {
      stop("`types` doit avoir la longueur de `gradients`.", call. = FALSE)
    }
  }
  rows <- which(stats::complete.cases(g))
  if (length(rows) > max_n) {
    if (exists(".Random.seed", envir = globalenv())) {
      old <- get(".Random.seed", envir = globalenv())
      on.exit(assign(".Random.seed", old, envir = globalenv()), add = TRUE)
    }
    set.seed(seed)
    rows <- sort(sample(rows, max_n))
  }
  k <- sort(unique(as.integer(k)))
  k <- k[k >= 2L & k < length(rows)]
  if (!length(k)) stop("Pas assez de lignes pour les `k` demand\u00e9s.", call. = FALSE)
  x <- scale(as.matrix(g[rows, , drop = FALSE]))
  x[is.nan(x)] <- 0
  d <- stats::dist(x)
  fits <- lapply(k, function(kk) cluster::pam(d, k = kk, diss = TRUE))
  larg <- vapply(fits, function(f) f$silinfo$avg.width, numeric(1))
  best <- which.max(larg)
  t_rows <- if (is.null(types)) NULL else as.character(types[rows])
  ari_k <- if (is.null(t_rows)) rep(NA_real_, length(k)) else
    vapply(fits, function(f) .adjusted_rand(f$clustering, t_rows), numeric(1))
  list(silhouette = data.frame(k = k, largeur = larg), k_best = k[best],
       clusters = fits[[best]]$clustering, rows = rows,
       ari = ari_k[best], ari_par_k = stats::setNames(ari_k, k))
}

#' Vocabulaire des libellés de types
#'
#' Lit la table des mots qui servent à libeller les types ([type_labels()]) : un nom de
#' gradient pour le forestier et un mot par rang de classe selon le nombre de classes. Les
#' mots sont **provisoires** (version neutre, à régler avec Pascal) ; ils vivent dans un
#' fichier, pas dans le code : on les change sans toucher aux fonctions.
#'
#' @param path Fichier CSV (séparateur `;`, UTF-8) de colonnes `gradient`, `nom`, `n`
#'   (nombre de classes), `rang` (1 = classe la plus basse du gradient) et `mot`. Défaut :
#'   `inst/extdata/vocabulaire_types.csv`. Les clés de `gradient` sont `trophic`, `hydric`,
#'   `bioclim` (sens « plus haut = plus chaud ») et `bioclim_sec` (sens « plus haut = plus
#'   sec »).
#' @return Un `data.frame` (`gradient`, `nom`, `n`, `rang`, `mot`).
#' @examples
#' head(read_type_vocabulary())
#' @export
read_type_vocabulary <- function(path = system.file("extdata", "vocabulaire_types.csv",
                                                    package = "sylvostation")) {
  if (!nzchar(path) || !file.exists(path)) {
    stop("Vocabulaire des types introuvable : ", path, call. = FALSE)
  }
  v <- utils::read.csv2(path, stringsAsFactors = FALSE, encoding = "UTF-8")
  if (!all(c("gradient", "nom", "n", "rang", "mot") %in% names(v))) {
    stop("Le vocabulaire doit avoir les colonnes gradient, nom, n, rang, mot.", call. = FALSE)
  }
  v
}

#' Sens et unité des gradients, pour libeller les types
#'
#' Dit, pour chaque gradient de la typologie, ce que le code **établit** : quelle liste de
#' mots du vocabulaire ([read_type_vocabulary()]) convient au sens du gradient, et comment
#' dire sa valeur moyenne. Ce qui n'est pas établi n'est pas écrit : [type_labels()] dit
#' alors seulement « classe k sur n ».
#'
#' * `trophic` : moyenne des valeurs indicatrices `ph` et `azote` (type Ellenberg, Tichý
#'   et al.) des espèces de la placette ([compute_gradients()]) ; plus haut = plus riche ;
#'   indice sans unité.
#' * `hydric` : `-Istress` (BILJOU, ADR 0006), « plus haut = plus humide » ([hydric_stress()]) ;
#'   la moyenne est dite en `Istress` (signe renversé, unités d'Istress, plus grand = plus
#'   de contrainte). Si la carte hydrique est en repli (`methode_hydrique = "repli_ru"`), le
#'   gradient est la réserve utile en mm, plus haut = plus humide.
#' * `bioclim` : axe 1 de P - ETP et de la température ([bioclim_axis()]) ; le sens est
#'   lu dans `bioclim_axis$sens` (« plus haut = plus chaud », ou « plus haut = plus sec »
#'   sans température) ; score centré-réduit, sans unité. Sans `bioclim_axis`, le sens n'est
#'   pas établi.
#'
#' @param methode_hydrique Méthode de la carte hydrique (`hydric_grid$methode`). `NULL` ou
#'   toute valeur autre que `"repli_ru"` : `-Istress`.
#' @param bioclim_axis Résultat de [bioclim_axis()] (ou `NULL` : sens non établi).
#' @return Une liste nommée (`trophic`, `hydric`, `bioclim`) de listes : `cle` (clé du
#'   vocabulaire, `NA` si le sens n'est pas établi), `mesure` (texte de la valeur moyenne),
#'   `signe` (+1 ou -1 : valeur dite = `signe` x valeur du gradient).
#' @examples
#' gradient_info()$hydric$mesure
#' @export
gradient_info <- function(methode_hydrique = NULL, bioclim_axis = NULL) {
  sens <- if (is.null(bioclim_axis$sens)) "" else as.character(bioclim_axis$sens)[1]
  cle_bio <- if (grepl("plus haut = plus chaud", sens, fixed = TRUE)) "bioclim" else
    if (grepl("plus haut = plus sec", sens, fixed = TRUE)) "bioclim_sec" else NA_character_
  ru <- identical(methode_hydrique, "repli_ru")
  list(
    trophic = list(cle = "trophic", mesure = "indice moyen", signe = 1),
    hydric = list(cle = "hydric", mesure = if (ru) "RU moyenne (mm)" else "Istress moyen",
                  signe = if (ru) 1 else -1),
    bioclim = list(cle = cle_bio, mesure = "score moyen", signe = 1))
}

#' Libellés lisibles des types de stations
#'
#' Donne à chaque type (`T2-H1-B2`) un libellé qui parle au forestier, affiché à côté du
#' code : pour chaque gradient, un **mot** du vocabulaire ([read_type_vocabulary()]), le rang
#' de la classe (`k/n`) et, si `gradients` est donné, la **valeur moyenne** de la classe
#' dans l'unité du gradient quand elle est établie ([gradient_info()]). Cette moyenne est
#' celle de la **classe du gradient** sur toutes les lignes de `gradients` (toutes les
#' cellules), **avant fusion** des types rares : ce n'est pas la moyenne du type.
#' Exemple : `Richesse du sol : pauvre (2/4, indice moyen 4,6)`. Les classes étant des
#' quantiles provisoires ([default_thresholds()]) ou de quartiles de placettes
#' ([greco_thresholds()], le libellé de statut le dit), les mots sont **provisoires** (version
#' neutre) et ne sont pas des noms écologiques ; un gradient dont le sens n'est pas établi est
#' dit seulement « classe k sur n ». Un type qui a absorbé des types rares ([merge_rare()])
#' le dit dans le libellé long.
#'
#' @param types Codes de types (caractère), par exemple `legende$type`.
#' @param thresholds Seuils de [default_thresholds()] (ceux qui ont servi à [discretise()]).
#' @param info Sens et unités ([gradient_info()]). `NULL` : aucun mot ni unité (« classe k
#'   sur n »), pour des gradients dont le sens n'est pas établi (démonstration synthétique).
#' @param merges Table de traçabilité `attr(<merge_rare()>, "merges")` (`de`, `vers`), ou
#'   `NULL`.
#' @param gradients Valeurs des gradients (tableau, une ligne par cellule), pour la moyenne
#'   de chaque classe ; `NULL` : pas de moyenne.
#' @param vocabulary Vocabulaire ([read_type_vocabulary()]).
#' @return Un `data.frame` : `type`, `libelle_court` (légendes de carte : `T2-H1-B2 ·
#'   pauvre (2/4) · faible (1/3) · chaud et sec (2/2)`, mots dans l'ordre du code), `libelle_long`
#'   (tables, fiches), `libelle_statut` (« provisoire, seuils par quantiles » ; « provisoire,
#'   quartiles des placettes IFN de la GRECO » pour les seuils de [greco_thresholds()]). Un code qui
#'   ne se lit pas garde le code seul.
#' @examples
#' set.seed(1)
#' g <- data.frame(trophic = rnorm(200, 4.5), hydric = rnorm(200, -25, 8), bioclim = rnorm(200))
#' th <- default_thresholds(g)
#' type_labels(c("T1-H1-B1", "T4-H3-B2"), th, gradient_info(), gradients = g)
#' @export
type_labels <- function(types, thresholds, info = NULL, merges = NULL, gradients = NULL,
                        vocabulary = read_type_vocabulary()) {
  if (!is.list(thresholds) || is.null(names(thresholds)) || !length(thresholds)) {
    stop("`thresholds` doit \u00eatre une liste nomm\u00e9e de seuils par gradient.", call. = FALSE)
  }
  types <- as.character(types)
  pref <- .prefixes_gradients(names(thresholds))
  absorbes <- list()
  if (!is.null(merges) && NROW(merges)) {
    absorbes <- split(merges$de, apply_merges(merges$de, merges))
  }
  g <- if (is.null(gradients)) NULL else .drop_geom(gradients)
  f <- function(x) format(signif(x, 3), decimal.mark = ",", trim = TRUE)
  # moyenne de chaque classe de chaque gradient (valeur dite, signe applique)
  moy <- function(nm, k, signe) {
    if (is.null(g) || !is.numeric(g[[nm]])) return(NA_real_)
    cl <- findInterval(g[[nm]], as.numeric(thresholds[[nm]])) + 1L
    m <- mean(g[[nm]][cl == k], na.rm = TRUE)
    if (is.nan(m)) NA_real_ else signe * m
  }
  un <- function(tp) {
    if (is.na(tp)) return(c(NA_character_, NA_character_))
    p <- strsplit(tp, "-", fixed = TRUE)[[1]]
    cl <- suppressWarnings(as.integer(substring(p, 2L)))
    idx <- match(substr(p, 1L, 1L), pref)
    if (length(p) != length(pref) || anyNA(cl) || anyNA(idx) || anyDuplicated(idx)) {
      return(c(tp, tp))
    }
    court <- character(); long <- character()
    for (i in seq_along(p)) {
      nm <- names(thresholds)[idx[i]]
      n <- length(thresholds[[nm]]) + 1L
      k <- cl[i]
      if (k < 1L || k > n) return(c(tp, tp))
      gi <- if (is.null(info)) NULL else info[[nm]]
      cle <- if (is.null(gi)) NA_character_ else gi$cle
      v <- vocabulary[vocabulary$gradient %in% cle & vocabulary$n == n, , drop = FALSE]
      mot <- v$mot[match(k, v$rang)]
      if (is.na(cle) || is.na(mot)) {
        court <- c(court, paste0(k, "/", n))
        long <- c(long, paste0(if (is.na(cle)) paste("gradient", nm) else v$nom[1],
                               " : classe ", k, " sur ", n))
        next
      }
      m <- moy(nm, k, gi$signe)
      court <- c(court, paste0(mot, " (", k, "/", n, ")"))
      long <- c(long, paste0(vocabulary$nom[match(cle, vocabulary$gradient)], " : ", mot, " (", k, "/", n,
                             if (!is.na(m)) paste0(", ", gi$mesure, " ", f(m)), ")"))
    }
    ab <- absorbes[[tp]]
    l <- paste(long, collapse = " \u00b7 ")
    if (length(ab)) l <- paste0(l, " \u00b7 r\u00e9unit aussi ", paste(sort(ab), collapse = ", "),
                                " (fusion de type rare)")
    c(paste0(tp, " \u00b7 ", paste(court, collapse = " \u00b7 ")), paste0(tp, " \u00b7 ", l))
  }
  r <- vapply(types, un, character(2))
  src <- attr(thresholds, "source")
  statut <- if (!is.null(src) && all(grepl("placettes IFN", src, fixed = TRUE))) {
    "provisoire, quartiles des placettes IFN de la GRECO"
  } else "provisoire, seuils par quantiles"
  data.frame(type = types, libelle_court = unname(r[1, ]), libelle_long = unname(r[2, ]),
             libelle_statut = statut, stringsAsFactors = FALSE)
}

#' Couleurs des types de stations
#'
#' Une couleur par type, partagée par toutes les cartes qui dessinent les types (rapport).
#' Pour un code `Tn-Hn-Bn` : la classe trophique (T) donne la **teinte de base** et un chroma
#' (T1 bleu-violet, T2 du saumon au rose, T3 vert, T4 magenta) ; la classe hydrique (H) donne la
#' **clarté** de base (la plus sèche la plus sombre) ; le bioclimat (B) décale la teinte, le
#' chroma et la clarté (de +14 à -9 points de clarté selon la classe B). En vision normale,
#' la lecture « teinte = trophique, clarté = hydrique » s'en trouve affaiblie : c'est le prix
#' de la lisibilité pour les daltoniens. Parmi les 64 couleurs, 32 sont hors du gamut sRGB et
#' recalées par `fixup = TRUE` : le chroma réellement affiché n'est pas celui du code.
#' Les 24 paramètres ont été cherchés par une recherche locale qui maximise l'écart de
#' couleur (ΔE, CIELAB) entre types voisins (un seul gradient change d'un cran), en vision
#' normale **et** simulée deutéranope, protanope et tritanope (`colorspace`, sévérité 1)
#' (mission 050). Sur les 25 types du run 048 : ΔE >= 10 entre types voisins dans les quatre
#' visions, et >= 7 entre deux types quelconques. Sur les 64 codes possibles, ΔE >= 9,5 entre
#' types voisins. Avec 25 couleurs, deux types **non voisins** restent proches pour un daltonien
#' (le minimum était inférieur à 2 avant la mission 050) : la couleur seule ne suffit donc pas
#' toujours, et le rapport écrit aussi le numéro du type sur les plages (repère qui ne
#' dépend pas de la couleur). Si un code n'a pas la forme `Tn-Hn-Bn` (`n` de 1
#' à 4), tous les types reçoivent la palette qualitative `"Dark 3"` de
#' [grDevices::hcl.colors()] (repli).
#'
#' Les classes azonales `alluviale` et `tourbeuse` (mission 055) ont une couleur fixe, sombre
#' (violet vif et brun), à ΔE >= 14 de tout code `Tn-Hn-Bn` et entre elles dans les quatre visions.
#'
#' @param types Vecteur de codes de types (`"T1-H2-B3"`) et, au besoin, `"alluviale"` ou
#'   `"tourbeuse"`, par exemple `legende$type`.
#' @return Un vecteur de couleurs hexadécimales, de même longueur et dans le même ordre que
#'   `types` ; deux codes identiques reçoivent la même couleur.
#' @examples
#' type_colours(c("T1-H1-B1", "T4-H3-B2"))
#' @export
type_colours <- function(types) {
  types <- as.character(types)
  if (!length(types)) return(character(0))
  # classes azonales (mission 055) : couleurs fixes, hors de la palette des types
  fixes <- c(alluviale = "#8B00FF", tourbeuse = "#4A2C0A")
  if (any(types %in% names(fixes))) {
    out <- rep(NA_character_, length(types))
    a <- types %in% names(fixes)
    out[a] <- unname(fixes[types[a]])
    if (any(!a)) out[!a] <- type_colours(types[!a])
    return(out)
  }
  m <- regmatches(types, regexec("^T([1-4])-H([1-4])-B([1-4])$", types))
  if (!all(lengths(m) == 4L)) {
    u <- unique(types)
    return(unname(stats::setNames(grDevices::hcl.colors(length(u), "Dark 3"), u)[types]))
  }
  k <- matrix(as.integer(vapply(m, function(z) z[2:4], character(3))), nrow = 3)
  # valeurs retenues par une recherche locale (mission 050) : maximiser le plus petit ecart de
  # couleur (CIELAB) entre types voisins, en vision normale et simulee deutan/protan/tritan
  teinte <- c(260, 19, 130, 329)[k[1, ]] + c(-15, 10, -12, 37)[k[3, ]]
  clarte <- pmin(c(46, 58, 71, 85)[k[2, ]] + c(14, -9, 5, -9)[k[3, ]], 97)
  chroma <- c(61, 69, 69, 89)[k[1, ]] + c(19, 3, 6, -5)[k[3, ]]
  grDevices::hcl(h = teinte %% 360, c = chroma, l = clarte, fixup = TRUE)
}

#' Cellules du masque d'apprentissage
#'
#' Retient, parmi les cellules du masque d'application (`cells`, colonne `cell` = numéro de
#' cellule du raster), celles que le masque d'apprentissage (MHC > 5 m) couvre : elles seules
#' définissent le domaine d'apprentissage (mission 201, ADR 0009). Depuis la fusion 341, les seuils
#' viennent des placettes de la GRECO ([greco_thresholds()]). Le domaine est le
#' **recouvrement** du MHC > 5 m et du masque d'application ; les cellules au MHC > 5 m hors du
#' masque d'application (haies, parcs, jardins : arbres hors forêt) sont écartées
#' volontairement (décision de Pascal, 2026-12-07). Sans masque d'apprentissage (`NULL`), toutes.
#'
#' @param cells Tableau des cellules du masque d'application (colonne `cell`).
#' @param masque `SpatRaster` du masque d'apprentissage (couche `foret`, `NA` hors forêt) ou `NULL`.
#' @return Le sous-tableau de `cells`.
#' @examples
#' m <- terra::rast(nrows = 2, ncols = 2, vals = c(1, NA, 1, NA))
#' names(m) <- "foret"
#' learning_cells(data.frame(cell = 1:4, trophic = 1:4), m)
#' @export
learning_cells <- function(cells, masque) {
  if (is.null(masque)) return(cells)
  dans <- which(!is.na(terra::values(masque[["foret"]], mat = FALSE)))
  cells[cells$cell %in% dans, , drop = FALSE]
}

#' Étendue apprise des gradients (domaine d'apprentissage)
#'
#' Minimum et maximum de chaque gradient sur les cellules du **masque d'apprentissage**
#' (mission 201, ADR 0009). Sert à reconnaître les cellules du masque d'application dont un
#' gradient sort de ce qui a servi à fixer les seuils.
#'
#' @param gradients Tableau de gradients des cellules du masque d'apprentissage.
#' @param grad Noms des gradients (défaut : tous les gradients numériques).
#' @return Une matrice `2 x n` (lignes `min`, `max`), colonnes nommées par gradient.
#' @examples
#' learned_range(data.frame(trophic = c(1, 3), hydric = c(-1, 2)))
#' @export
learned_range <- function(gradients, grad = NULL) {
  g <- .drop_geom(gradients)
  if (is.null(grad)) grad <- names(g)[vapply(g, is.numeric, NA)]
  absents <- setdiff(grad, names(g))
  if (length(absents)) stop("Gradients absents : ", paste(absents, collapse = ", "), ".", call. = FALSE)
  if (!nrow(g)) stop("Aucune cellule dans le masque d'apprentissage.", call. = FALSE)
  m <- vapply(grad, function(n) range(g[[n]], na.rm = TRUE), numeric(2))
  dimnames(m) <- list(c("min", "max"), grad)
  m
}

#' Signaler les cellules hors du domaine d'apprentissage
#'
#' Une cellule est **extrapolée** si au moins un de ses gradients est hors de l'étendue
#' apprise ([learned_range()]). Elle reçoit quand même son type par les seuils : elle est
#' seulement signalée, jamais comblée ni retirée.
#'
#' @param gradients Tableau de gradients des cellules à qualifier.
#' @param domaine Étendue apprise (sortie de [learned_range()]).
#' @return Un `data.frame` : une colonne logique `hors_<gradient>` par gradient du domaine et
#'   `extrapole` (au moins un gradient hors de l'étendue). Une valeur manquante donne `NA`
#'   pour son gradient et ne compte pas dans `extrapole`.
#' @examples
#' d <- learned_range(data.frame(trophic = c(1, 3)))
#' flag_out_of_domain(data.frame(trophic = c(0, 2, 4)), d)
#' @export
flag_out_of_domain <- function(gradients, domaine) {
  g <- .drop_geom(gradients)
  absents <- setdiff(colnames(domaine), names(g))
  if (length(absents)) stop("Gradients absents : ", paste(absents, collapse = ", "), ".", call. = FALSE)
  h <- lapply(colnames(domaine), function(n) g[[n]] < domaine["min", n] | g[[n]] > domaine["max", n])
  names(h) <- paste0("hors_", colnames(domaine))
  out <- as.data.frame(h)
  out$extrapole <- Reduce(`|`, lapply(out, function(x) x %in% TRUE))
  out
}
