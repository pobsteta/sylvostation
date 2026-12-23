#' Classe de station de chaque placette IFN retenue
#'
#' Une ligne par placette **retenue** (`retenu` de [filter_releves()] : relevé en saison,
#' sans incident récent) de la GRECO entière. La classe d'une placette vient de ses
#' propres relevés (flore, climat de maille, réserve utile) : aucune variable fine n'est
#' lue et aucune coordonnée n'est écrite. Une placette retenue sans valeur de gradient
#' reste dans la table, avec des `NA`.
#'
#' Le niveau trophique classé est la valeur **observée** (flore) de la placette,
#' `source_trophic = "flore_observee"` (`"aucune"` sans espèce à valeur indicatrice) :
#' aucune placette n'est classée sur une prédiction du modèle.
#' `apprentissage_trophique` dit si la placette a aussi servi à ajuster le modèle
#' trophique, qui exige en plus la lithologie.
#'
#' @param placettes `ifn$placettes` après [filter_releves()].
#' @param gradients Résultat de [ifn_real_gradients()] (`id_placette`, un gradient par
#'   seuil).
#' @param thresholds Seuils de la typologie (voir [discretise()]).
#' @param plot_types,plot_types_final Tables `id_placette`, `type` avant et après les
#'   fusions ([apply_merges()]).
#' @param training_ids Identifiants des placettes d'apprentissage du modèle trophique.
#' @param version Version de sylvostation écrite dans la table.
#' @return Un `data.frame` : `id_placette`, `campagne`, `idp`, `ser`, `greco`, les
#'   gradients, leurs classes (`<gradient>_cl`), `type_avant_fusion`, `type`, `retenu`,
#'   `source_trophic`, `apprentissage_trophique`, `sylvostation_version`.
#' @examples
#' p <- data.frame(id_placette = "2020_1", CAMPAGNE = 2020, IDP = 1, SER = "C20",
#'                 GRECO = "C", retenu = TRUE)
#' g <- data.frame(id_placette = "2020_1", trophic = 5)
#' t <- data.frame(id_placette = "2020_1", type = "T2")
#' plot_types_table(p, g, list(trophic = 4), t, t, training_ids = "2020_1")
#' @export
plot_types_table <- function(placettes, gradients, thresholds, plot_types, plot_types_final,
                             training_ids,
                             version = as.character(utils::packageVersion("sylvostation"))) {
  p <- .drop_geom(placettes)
  g <- .drop_geom(gradients)
  manque <- setdiff(c("id_placette", "CAMPAGNE", "IDP", "SER", "GRECO", "retenu"), names(p))
  if (length(manque)) {
    stop("`placettes` : colonnes manquantes : ", paste(manque, collapse = ", "), ".",
         call. = FALSE)
  }
  p <- p[p$retenu %in% TRUE, , drop = FALSE]
  grad <- names(thresholds)
  v <- g[match(p$id_placette, g$id_placette), grad, drop = FALSE]
  cl <- discretise(v, thresholds)
  type_de <- function(t) as.character(t$type[match(p$id_placette, t$id_placette)])
  out <- data.frame(id_placette = p$id_placette, campagne = p$CAMPAGNE, idp = p$IDP,
                    ser = p$SER, greco = p$GRECO, stringsAsFactors = FALSE)
  out[grad] <- v
  out[paste0(grad, "_cl")] <- cl[paste0(grad, "_cl")]
  out$type_avant_fusion <- type_de(plot_types)
  out$type <- type_de(plot_types_final)
  out$retenu <- rep(TRUE, nrow(out))
  out$source_trophic <- ifelse(is.na(out$trophic), "aucune", "flore_observee")
  out$apprentissage_trophique <- out$id_placette %in% training_ids
  out$sylvostation_version <- rep(version, nrow(out))
  rownames(out) <- NULL
  out
}

#' Table des seuils de la typologie
#'
#' @param thresholds Liste nommée de seuils par gradient.
#' @param source Texte disant d'où viennent les bornes.
#' @return Un `data.frame` : `gradient`, `n_classes`, `bornes` (séparées par ` | `, en
#'   pleine précision), `source`.
#' @examples
#' thresholds_table(list(trophic = c(4, 5)), source = "essai")
#' @export
thresholds_table <- function(thresholds, source) {
  if (!is.list(thresholds) || is.null(names(thresholds)) || !length(thresholds)) {
    stop("`thresholds` doit \u00eatre une liste nomm\u00e9e de seuils par gradient.", call. = FALSE)
  }
  data.frame(
    gradient = names(thresholds),
    n_classes = unname(vapply(thresholds, function(b) length(b) + 1L, integer(1))),
    bornes = unname(vapply(thresholds, function(b)
      paste(sprintf("%.17g", b), collapse = " | "), "")),
    source = source, stringsAsFactors = FALSE)
}
