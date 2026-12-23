#' Classe de station de chaque placette IFN retenue
#'
#' Une ligne par placette **retenue** (`retenu` de [filter_releves()] : relevé en saison,
#' sans incident récent) de la GRECO entière. La classe d'une placette vient de ses
#' propres relevés (flore, climat de maille, réserve utile) : aucune variable fine n'est
#' lue et aucune coordonnée n'est écrite. Une placette retenue sans valeur de gradient
#' reste dans la table, avec des `NA`.
#'
#' La classe trophique d'une placette est tirée de sa valeur **observée** (flore),
#' `source_trophic = "flore_observee"` (`"aucune"` sans espèce à valeur indicatrice), comme
#' dans `plot_types` du pipeline. La prédiction **hors sac** du modèle trophique ne sert
#' qu'à fixer les bornes ([greco_thresholds()]) ; elle est donnée à part dans `trophic_oob`
#' (`NA` si la placette n'a pas servi au modèle, qui exige en plus la lithologie), sans
#' entrer dans la classe ni dans `type` (`trophic_cl_oob` en donne la classe, à titre d'information). `apprentissage_trophique` dit si `trophic_oob` existe.
#'
#' @param placettes `ifn$placettes` après [filter_releves()].
#' @param gradients Résultat de [ifn_real_gradients()] (`id_placette`, un gradient par
#'   seuil).
#' @param thresholds Seuils de la typologie (voir [discretise()]).
#' @param plot_types,plot_types_final Tables `id_placette`, `type` avant et après les
#'   fusions ([apply_merges()]).
#' @param oob Résultat de [greco_plot_values()] (une ligne par placette de `gradients`,
#'   colonne `trophic` : prédiction hors sac), ou `NULL`.
#' @param version Version de sylvostation écrite dans la table.
#' @return Un `data.frame` : `id_placette`, `campagne`, `idp`, `ser`, `greco`, les
#'   gradients, `trophic_oob`, leurs classes (`<gradient>_cl`), `trophic_cl_oob`, `type_avant_fusion`, `type`, `retenu`,
#'   `source_trophic`, `apprentissage_trophique`, `sylvostation_version`.
#' @examples
#' p <- data.frame(id_placette = "2020_1", CAMPAGNE = 2020, IDP = 1, SER = "C20",
#'                 GRECO = "C", retenu = TRUE)
#' g <- data.frame(id_placette = "2020_1", trophic = 5)
#' t <- data.frame(id_placette = "2020_1", type = "T2")
#' plot_types_table(p, g, list(trophic = 4), t, t, oob = data.frame(trophic = 5.2))
#' @export
plot_types_table <- function(placettes, gradients, thresholds, plot_types, plot_types_final,
                             oob = NULL,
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
  out$trophic_oob <- if (is.null(oob)) NA_real_ else
    as.numeric(oob$trophic[match(p$id_placette, g$id_placette)])
  out[paste0(grad, "_cl")] <- cl[paste0(grad, "_cl")]
  # classe de la prediction hors sac, a titre d'information : n'entre pas dans `type`
  out$trophic_cl_oob <- if ("trophic" %in% grad) {
    k <- findInterval(out$trophic_oob, as.numeric(thresholds$trophic)) + 1L
    k[is.na(out$trophic_oob)] <- NA_integer_
    k
  } else rep(NA_integer_, nrow(out))
  out$type_avant_fusion <- type_de(plot_types)
  out$type <- type_de(plot_types_final)
  out$retenu <- rep(TRUE, nrow(out))
  out$source_trophic <- ifelse(is.na(out$trophic), "aucune", "flore_observee")
  out$apprentissage_trophique <- !is.na(out$trophic_oob)
  out$sylvostation_version <- rep(version, nrow(out))
  rownames(out) <- NULL
  out
}
