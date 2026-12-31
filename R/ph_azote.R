# pH et azote prédits à part (mission 425), comme le trophique et à côté de lui : les bandes
# trophic, hydric et bioclim, les types et la clé ne les lisent pas.

# Seuil de livraison d'une carte, écrit avant tout résultat (docs/ph-azote-controle-sols.md) :
# R² de la validation croisée par blocs d'au moins 0,20 ET borne basse de son IC à 95 % positive.
.SEUIL_R2_PH_AZOTE <- 0.20
.AXES_PH_AZOTE <- c(ph = "grad_ph", azote = "grad_azote")

#' Modèles du pH et de l'azote
#'
#' `ph` désigne partout un **indice de pH donné par les plantes, pas un pH mesuré** : la moyenne des
#' valeurs indicatrices des espèces (`grad_ph`), sans unité ; `azote` de même (`grad_azote`).
#'
#' Ajuste et valide un modèle par axe ; `data` = placettes d'apprentissage du trophique
#' (avec `coarse_litho_700m` et `coarse_formation_700m`), maille large seulement.
#'
#' @param data Placettes d'apprentissage.
#' @param vars Prédicteurs.
#' @param block_size,block_sensibilite Blocs (m).
#' @param k Rétrécissement de l'encodage.
#' @param ifn_precision_m,num_trees,seed Réglages du modèle.
#' @return Liste : `fits` et `validation`.
#' @keywords internal
#' @export
fit_ph_azote <- function(data, vars, block_size, block_sensibilite = NULL, k = 10,
                         ifn_precision_m = 700, num_trees = 500, seed = 1) {
  encodages <- list(
    list(var = "coarse_litho_700m", name = "coarse_litho_enc", k = k, oof = FALSE),
    list(var = "coarse_formation_700m", name = "coarse_formation_enc", k = k, oof = TRUE))
  fits <- lapply(.AXES_PH_AZOTE, function(reponse) {
    d <- data[is.finite(data[[reponse]]), ]
    e1 <- encode_by_blocks(d, reponse, "coarse_litho_700m", "coarse_litho_enc", k = k,
                           oof = FALSE, block_size = block_size)
    e2 <- encode_by_blocks(e1$data, reponse, "coarse_formation_700m", "coarse_formation_enc",
                           k = k, block_size = block_size)
    model <- fit_gradient(e2$data, reponse, vars, points_source = "ifn",
                          ifn_precision_m = ifn_precision_m, num_trees = num_trees, seed = seed)
    cv <- function(bloc) spatial_cv(e2$data, reponse, vars, k = 5, points_source = "ifn",
                                    block_size = bloc, ifn_precision_m = ifn_precision_m,
                                    num_trees = num_trees, seed = seed, encode = encodages)
    principale <- cv(block_size)
    p <- principale$predictions
    ic <- r2_block_ci(p$observe, p$predit, .coords_xy(e2$data), block_m = principale$block_size)
    sensible <- if (!is.null(block_sensibilite)) {
      tryCatch(cv(block_sensibilite)$global[["r2"]], error = function(e) NA_real_)
    } else NA_real_
    list(model = model, data = e2$data, encoding = e1$encoding, encoding_formation = e2$encoding,
         ligne = data.frame(n = nrow(p), r2 = principale$global[["r2"]], r2_ic_bas = ic[["bas"]],
                            r2_ic_haut = ic[["haut"]], rmse = principale$global[["rmse"]],
                            bloc_m = principale$block_size, r2_bloc_sensibilite = sensible))
  })
  validation <- do.call(rbind, lapply(names(fits), function(a) {
    l <- fits[[a]]$ligne
    cbind(axe = a, l, seuil_r2 = .SEUIL_R2_PH_AZOTE,
          livre = isTRUE(l$r2 >= .SEUIL_R2_PH_AZOTE && l$r2_ic_bas > 0),
          predicteurs = paste(vars, collapse = ", "))
  }))
  rownames(validation) <- NULL
  list(fits = fits, validation = validation)
}

#' Cartes du pH et de l'azote
#'
#' Bande `ph` : indice de pH donné par les plantes, pas un pH mesuré (sans unité).
#'
#' Cartes des seuls axes livrables, sur les prédicteurs du trophique (lithologie et formation
#' réencodées par la réponse de l'axe).
#'
#' @param modeles Résultat de [fit_ph_azote()].
#' @param predictors,geol_dom,geol_sf,grid,radius Couches de la chaîne.
#' @return Liste nommée de `SpatRaster` (axes livrés).
#' @keywords internal
#' @export
predict_ph_azote <- function(modeles, predictors, geol_dom, geol_sf, grid, radius = 700) {
  v <- modeles$validation
  axes <- v$axe[v$livre]
  stats::setNames(lapply(axes, function(a) {
    f <- modeles$fits[[a]]
    pile <- predictors[[setdiff(names(predictors), c("coarse_litho_enc", "coarse_formation_enc"))]]
    pile <- c(pile, lithology_encoded_layer(geol_dom, f$encoding),
              formation_encoded_layer(geol_sf, grid, f$encoding_formation, radius = radius))
    r <- predict_raster(f$model, pile, aoa = FALSE)[["pred"]]
    names(r) <- a
    r
  }), axes)
}

#' pH et azote hors sac aux placettes
#'
#' pH et azote hors sac aux placettes de la région (bornes de la comparaison, comme
#' greco_plot_values()) ; NA hors apprentissage ou axe non livré.
#'
#' @param modeles Résultat de [fit_ph_azote()].
#' @param placettes Placettes de la région.
#' @return `data.frame` `ph`, `azote`.
#' @keywords internal
#' @export
ph_reference <- function(modeles, placettes) {
  p <- .drop_geom(placettes)
  un <- function(a) {
    f <- modeles$fits[[a]]
    if (!isTRUE(modeles$validation$livre[modeles$validation$axe == a])) {
      return(rep(NA_real_, nrow(p)))
    }
    id <- .drop_geom(f$data)$id_placette[f$model$rows]
    as.numeric(f$model$fit$predictions[match(p$id_placette, id)])
  }
  data.frame(ph = un("ph"), azote = un("azote"))
}

#' Écrire ph_azote.tif et sa validation
#'
#' Bande `ph` : indice de pH donné par les plantes, pas un pH mesuré ; bande `azote` : indice des
#' plantes. Sans unité.
#'
#' Écrit ph_azote.tif (axes livrés seulement ; l'ancien est retiré s'il n'y en a plus) et la
#' validation de chaque axe. `maps` : liste nommée de SpatRaster.
#'
#' @param maps Liste nommée de `SpatRaster`.
#' @param validation Table de [fit_ph_azote()].
#' @param dossier Dossier de sortie.
#' @return Chemins écrits.
#' @keywords internal
#' @export
write_ph_azote <- function(maps, validation, dossier) {
  dir.create(dossier, recursive = TRUE, showWarnings = FALSE)
  tif <- file.path(dossier, "ph_azote.tif")
  unlink(tif)
  csv <- file.path(dossier, "ph_azote_validation.csv")
  utils::write.table(validation, csv, sep = ";", row.names = FALSE, qmethod = "double",
                     fileEncoding = "UTF-8")
  if (!length(maps)) return(csv)
  r <- do.call(c, unname(maps))
  names(r) <- names(maps)
  terra::writeRaster(r, tif, overwrite = TRUE)
  c(tif, csv)
}
