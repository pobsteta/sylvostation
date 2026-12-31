# Pipeline sylvostation (missions 010 et 016), parametre par config.yml.
#
# Mode `demo: true` (config.yml) : tourne SANS RESEAU sur inst/extdata (jeux synth_*,
# synthetic = TRUE). Les resultats ne valent rien sur donnees reelles ; le rapport le
# dit (tableau « etat de preuve » et section « Limites »). Sorties : out_dir/<ser_code>/
# (sous data/, ignore par git).
# Mode reel (`demo: false`, mission 016) : a partir du seul code SER, telecharge (cache
# sous data/), calcule et ecrit le catalogue sans prefixe synth_. Avec `offline: true`,
# AUCUN appel reseau : les sources sont les extraits reels de inst/extdata (une dalle
# LiDAR, BD Charm-50, IFN, TOPAGE, TAXREF, Tichy, SAFRAN 12 mailles). Les entrees
# absentes (GNSS, reference AgroParisTech, sols) sont declarees dans l'etat de preuve,
# jamais remplacees. Voir docs/pipeline.md.
#
# Les fonctions sont appelees avec le prefixe `sylvostation::` (paquet installe ou
# charge par devtools::load_all()).

library(targets)

# Fichier de configuration : config.yml, ou celui de SYLVOSTATION_CONFIG (mission 043, par
# exemple config-couchey.yml pour l'emprise d'une commune ; config.yml reste le defaut).
cfg <- sylvostation::read_config(Sys.getenv("SYLVOSTATION_CONFIG", "config.yml"))

# Les SpatRaster ne se serialisent pas tels quels (pointeur externe) : tout objet cible
# est enregistre avec ses rasters « emballes » (terra::wrap), y compris dans les listes.
# Les fonctions du format sont autonomes (targets les execute hors de cet environnement).
tar_option_set(format = tar_format(
  read = function(path) {
    deb <- function(x) {
      if (inherits(x, "sylvo_emballe")) return(terra::unwrap(x$w))
      if (is.list(x) && !is.data.frame(x) && !inherits(x, "sf")) x[] <- lapply(x, deb)
      x
    }
    deb(readRDS(path))
  },
  write = function(object, path) {
    emb <- function(x) {
      # (suppressWarnings : une grille vide donne « raster has no values »)
      if (inherits(x, c("SpatRaster", "SpatVector"))) {
        return(structure(list(w = suppressWarnings(terra::wrap(x))), class = "sylvo_emballe"))
      }
      if (is.list(x) && !is.data.frame(x) && !inherits(x, "sf")) x[] <- lapply(x, emb)
      x
    }
    saveRDS(emb(object), path)
  },
  marshal = function(object) {
    emb <- function(x) {
      # (suppressWarnings : une grille vide donne « raster has no values »)
      if (inherits(x, c("SpatRaster", "SpatVector"))) {
        return(structure(list(w = suppressWarnings(terra::wrap(x))), class = "sylvo_emballe"))
      }
      if (is.list(x) && !is.data.frame(x) && !inherits(x, "sf")) x[] <- lapply(x, emb)
      x
    }
    emb(object)
  },
  unmarshal = function(object) {
    deb <- function(x) {
      if (inherits(x, "sylvo_emballe")) return(terra::unwrap(x$w))
      if (is.list(x) && !is.data.frame(x) && !inherits(x, "sf")) x[] <- lapply(x, deb)
      x
    }
    deb(object)
  }
))

extdata <- function(...) system.file("extdata", ..., package = "sylvostation")
# Maille de comparaison a la reference (50 m) : plus petit multiple commun (20 m -> 100 m ; ADR 0007).
res_comparaison <- sylvostation::comparison_res(cfg$resolution_m)
rapport_modele <- function() system.file("rapport", "rapport.qmd", package = "sylvostation")
# Fichiers du modele du rapport, suivis par la cible `rapport_modele_fichiers` (mission 051) ;
# system.file() marche avec le paquet installe comme charge par pkgload::load_all().
fichiers_modele_rapport <- function() {
  f <- system.file("rapport", c("rapport.qmd", "rendre_rapport.R"), package = "sylvostation")
  if (length(f) != 2L || !all(nzchar(f)) || !all(file.exists(f))) {
    stop("Modele du rapport introuvable : inst/rapport/rapport.qmd et rendre_rapport.R ",
         "doivent exister dans le paquet sylvostation.", call. = FALSE)
  }
  f
}

# Emprise de demonstration : carre de 2 500 m au sud-ouest de l'emprise test
# (x = est, y = nord, Lambert-93) ; environ 125 x 125 cellules de `resolution_m`.
demo_emprise <- c(xmin = cfg$emprise_test$xmin, ymin = cfg$emprise_test$ymin,
                  xmax = cfg$emprise_test$xmin + 2500, ymax = cfg$emprise_test$ymin + 2500)
emprise_test <- c(cfg$emprise_test$xmin, cfg$emprise_test$ymin,
                  cfg$emprise_test$xmax, cfg$emprise_test$ymax)

# Prédicteurs de chaque gradient (fabriques : les gradients vrais synthetiques en dependent).
specs <- list(
  trophic = c("coarse_p_etp_sv", "pente", "tpi_300"),
  hydric  = c("twi", "pente", "tpi_300"),
  bioclim = c("mnt", "coarse_t_moy")
)
grad <- names(specs)

pipeline <- list(
  # --- emprise, terrain, climat (synthetiques sauf le contour SER) -------------------
  tar_target(ser, sylvostation::get_ser(cfg$ser_code, buffer_m = cfg$buffer_m,
                                        source = "file", path = extdata("ser_extrait.gpkg"))),
  # controle d'emprise : l'emprise test doit intersecter la SER du config
  tar_target(ser_check, {
    box <- sf::st_as_sfc(sf::st_bbox(c(xmin = emprise_test[1], ymin = emprise_test[2],
                                       xmax = emprise_test[3], ymax = emprise_test[4]),
                                     crs = sf::st_crs(2154)))
    if (!any(sf::st_intersects(box, ser, sparse = FALSE))) {
      stop("L'emprise test n'intersecte pas la SER ", cfg$ser_code, ".", call. = FALSE)
    }
    TRUE
  }),
  tar_target(grid, {
    ser_check
    sylvostation::build_grid(demo_emprise, cfg$resolution_m)
  }),
  tar_target(dtm, sylvostation::synth_demo_dtm(grid)),
  tar_target(terrain, suppressWarnings(sylvostation::derive_terrain(dtm, tpi_radii = c(100, 300)))),
  tar_target(climat, sylvostation::synth_demo_climat(emprise_test)),
  tar_target(predictors, sylvostation::demo_predictors(terrain, dtm, climat)),
  tar_target(truth, sylvostation::synth_demo_truth(predictors)),

  # --- geologie (extrait reel BD Charm-50 ; recodage provisoire non valide) ----------
  tar_target(geol_sf, sf::st_read(extdata("bdcharm50_emprise_test.gpkg"), quiet = TRUE)),
  tar_target(geol_classes, suppressWarnings(
    sylvostation::recode_lithology(sylvostation::list_formations(geol_sf)))),
  tar_target(geol_rast, sylvostation::rasterize_geol(geol_sf, grid, "classe", table = geol_classes)),
  # rayon = precision de localisation des placettes IFN (config.yml)
  tar_target(geol_dom, sylvostation::dominant_lithology(geol_rast, radius = cfg$ifn_precision_m)),

  # --- placettes IFN (100 placettes reelles) : maille large seulement ----------------
  tar_target(ifn, sylvostation::filter_releves(
    sylvostation::load_ifn(extdata(), precision_m = cfg$ifn_precision_m))),
  tar_target(indicateurs, utils::read.delim(extdata("synth_indicateurs.csv"), sep = ";")),
  tar_target(ifn_gradients, {
    g <- sylvostation::compute_gradients(ifn, indicateurs, climat)
    g <- g[!is.na(g$grad_trophique), ]  # placettes retenues avec flore
    g$synthetic <- TRUE  # valeurs indicatrices et climat synthetiques
    g
  }),
  tar_target(model_regional, sylvostation::fit_gradient(
    ifn_gradients, "grad_trophique", c("coarse_p_etp_sv", "coarse_t_moy"),
    points_source = "ifn", ifn_precision_m = cfg$ifn_precision_m, num_trees = 200, seed = 1)),
  tar_target(cv_regional, sylvostation::spatial_cv(
    ifn_gradients, "grad_trophique", c("coarse_p_etp_sv", "coarse_t_moy"),
    block_size = 3000, k = 5, points_source = "ifn", ifn_precision_m = cfg$ifn_precision_m,
    num_trees = 200, seed = 1)),

  # --- points d'ancrage et releves de terrain (synthetiques) -------------------------
  # ancrage : mission 007 (get_gbif, clean_occ, grid_bioindication, load_gnss) integrees au paquet, non branchees au pipeline demo.
  tar_target(anchors, sylvostation::synth_demo_points(predictors, truth, n = 300, seed = 11)),
  tar_target(field, sylvostation::synth_demo_points(predictors, truth, n = 40, noise_sd = 0.3,
                                                    seed = 12)),

  # --- modeles par gradient, validation croisee spatiale, prediction -----------------
  tar_target(models, stats::setNames(lapply(grad, function(g) {
    sylvostation::fit_gradient(anchors, g, specs[[g]], num_trees = 200, seed = 1)
  }), grad)),
  tar_target(cvs, stats::setNames(lapply(grad, function(g) {
    sylvostation::spatial_cv(anchors, g, specs[[g]], block_size = 500, k = 5,
                             num_trees = 200, seed = 1)
  }), grad)),
  tar_target(maps, stats::setNames(lapply(grad, function(g) {
    sylvostation::predict_raster(models[[g]], predictors, cv = cvs[[g]])
  }), grad)),
  tar_target(gradient_map, {
    r <- do.call(c, lapply(grad, function(g) maps[[g]][["pred"]]))
    names(r) <- grad
    r
  }),
  tar_target(uncertainty, {
    r <- do.call(c, lapply(grad, function(g) {
      nm <- intersect(c("sd_cv", "aoa"), names(maps[[g]]))
      x <- maps[[g]][[nm]]
      names(x) <- paste0(nm, "_", g)
      x
    }))
    r
  }),

  # --- typologie, caracterisation, cle -----------------------------------------------
  tar_target(cells, terra::as.data.frame(gradient_map, cells = TRUE, na.rm = TRUE)),
  tar_target(thresholds, sylvostation::default_thresholds(cells[, grad])),
  tar_target(cell_types, sylvostation::discretise(cells[, grad], thresholds)),
  tar_target(anchor_types, sylvostation::discretise(sf::st_drop_geometry(anchors)[, grad],
                                                    thresholds)),
  tar_target(merged, sylvostation::merge_rare(cell_types, plots = anchor_types$type)),
  tar_target(type_map, sylvostation::type_raster(gradient_map[[1]], cells$cell, merged$type)),
  # libelles (mission 047) : gradients synthetiques, sens non etabli -> info = NULL (classe k sur n)
  tar_target(type_legend, cbind(type_map$legend, sylvostation::type_labels(
    type_map$legend$type, thresholds, merges = attr(merged, "merges"))[, -1])),
  tar_target(type_table, {
    leg <- type_legend
    id <- type_map$raster
    area_ha <- as.numeric(terra::freq(id)[, "count"])[match(leg$id, terra::freq(id)[, "value"])] *
      prod(terra::res(id)) / 1e4
    moy <- stats::aggregate(cells[, grad], list(type = merged$type), mean)
    out <- cbind(leg, area_ha = area_ha)
    out$part_surface <- out$area_ha / sum(out$area_ha)
    out <- merge(out, moy, by = "type", sort = FALSE)
    out$n_ancrages <- as.integer(table(factor(attr(merged, "plots"), out$type)))
    out$synthetic <- TRUE
    out[order(out$id), ]
  }),
  tar_target(anchor_types_final, sylvostation::apply_merges(anchor_types$type,
                                                            attr(merged, "merges"))),
  tar_target(biotic, sylvostation::synth_demo_biotic(anchor_types_final)),
  tar_target(indicator, sylvostation::indicator_species(biotic$flore, anchor_types_final,
                                                        nperm = 99)),
  tar_target(fertility, sylvostation::fertility_by_type(biotic$arbres, biotic$plot_types)),
  tar_target(key, {
    d <- sf::st_drop_geometry(anchors)[, c("pente_obs", "humus", "position")]
    d$type <- anchor_types_final
    sylvostation::build_key(d, c("pente_obs", "humus", "position"), maxdepth = 5)
  }),
  tar_target(key_lines, data.frame(ligne = c(utils::capture.output(print(key)),
                                              sylvostation::key_type_lines(key, type_legend)))),
  tar_target(key_summary, data.frame(
    accord_ajuste = key$accuracy, accord_validation_croisee = key$accuracy_cv,
    seuil = key$min_accuracy, atteint = key$meets_target, profondeur = key$depth,
    synthetic = TRUE)),

  # --- validation (jeux synthetiques) ------------------------------------------------
  tar_target(val_stats, sylvostation::validate_stats(cvs, synthetic = TRUE)),
  tar_target(val_regional, sylvostation::validate_stats(list(trophic = cv_regional),
                                                        synthetic = TRUE)),
  tar_target(val_maps, {
    fg <- sf::st_drop_geometry(field)[, grad]
    ft <- sylvostation::apply_merges(sylvostation::discretise(fg, thresholds)$type,
                                     attr(merged, "merges"))
    xy <- sf::st_coordinates(field)  # x = est, y = nord
    id <- terra::extract(type_map$raster, xy)[, 1]
    pt <- type_map$legend$type[match(id, type_map$legend$id)]
    v <- sylvostation::validate_maps(pt, ft)
    list(accord = data.frame(n = v$n, kappa = v$kappa, accord_exact = v$accord_exact,
                             accord_une_classe = v$accord_une_classe, synthetic = TRUE),
         confusion = as.data.frame(v$confusion), par_axe = v$par_axe)
  }),

  # --- comparaison a la reference (synthetique) --------------------------------------
  tar_target(reference, sylvostation::load_reference(extdata("synth_reference.tif"))),
  tar_target(comparison, sylvostation::compare_gradients(gradient_map, reference, res = res_comparaison)),
  tar_target(comparison_types, {
    refv <- terra::as.data.frame(comparison$ref, cells = TRUE, na.rm = TRUE)
    ov <- terra::as.data.frame(comparison$ours, cells = TRUE, na.rm = TRUE)
    commun <- intersect(ov$cell, refv$cell)
    ov <- ov[match(commun, ov$cell), grad, drop = FALSE]
    refv <- refv[match(commun, refv$cell), grad, drop = FALSE]
    # seuils de la reference : synthetiques ici (a obtenir de l'article, a verifier)
    th_ref <- sylvostation::default_thresholds(
      refv, n_classes = c(trophic = 6L, bioclim = 5L, hydric = 4L))
    v <- sylvostation::validate_maps(sylvostation::recode_3digits(ov, th_ref)$code3,
                                     sylvostation::recode_3digits(refv, th_ref)$code3)
    data.frame(n = v$n, kappa = v$kappa, accord_exact = v$accord_exact,
               accord_une_classe = v$accord_une_classe, synthetic = TRUE)
  }),
  tar_target(comparison_table, {
    out <- comparison$correlation
    out$synthetic <- TRUE
    out
  }),

  # --- sorties -----------------------------------------------------------------------
  tar_target(evidence, sylvostation::evidence_table(n_ifn = nrow(ifn$placettes),
                                                                 resolution_m = cfg$resolution_m)),
  tar_target(outputs, {
    w <- sylvostation::write_outputs(
      out_dir = cfg$out_dir, ser_code = cfg$ser_code,
      types = type_map$raster, type_legend = type_legend,
      gradients = gradient_map, uncertainty = uncertainty,
      tables = list(types = type_table,
                    seuils_types = transform(sylvostation::thresholds_table(thresholds),
                                             synthetic = TRUE),
                    especes_indicatrices = indicator,
                    fertilite = fertility, cle_terrain = key_lines,
                    cle_resume = key_summary, validation_stats = val_stats,
                    validation_regional_ifn = val_regional,
                    validation_cartes = val_maps$accord,
                    validation_confusion = val_maps$confusion,
                    validation_par_axe = if (is.null(val_maps$par_axe)) data.frame() else val_maps$par_axe,
                    comparaison_gradients = comparison_table,
                    comparaison_types_3chiffres = comparison_types,
                    geologie_dominante = {
                      f <- terra::freq(geol_dom)
                      f$synthetic <- FALSE
                      f
                    }),
      evidence = evidence, synthetic = TRUE)
    w$fichier
  }, format = "file")
)

# =====================================================================================
# Mode reel (mission 016)
# =====================================================================================
if (!isTRUE(cfg$demo)) {
  src <- sylvostation::real_sources(cfg)
  # Emprise par commune (mission 043) : la SER est DEDUITE du contour, jamais saisie ; elle
  # remplace cfg$ser_code partout (sorties sous out_dir/<ser>/, GRECO du modele regional).
  # Le contour et la couche des SER sont mis en cache sous data/cache : appel peu couteux.
  commune_ctx <- NULL
  if (identical(cfg$emprise, "commune")) {
    if (is.null(src$commune)) {
      stop("emprise: commune n'est pas disponible hors ligne (contour par WFS).", call. = FALSE)
    }
    commune_ctx <- sylvostation::commune_context(
      cfg, commune_source = src$commune$source, commune_path = src$commune$path,
      ser_source = src$ser$source,
      ser_path = src$ser$path, data_dir = cfg$cache_dir)
    message("Commune ", commune_ctx$nom, " (", commune_ctx$insee, ") : SER deduite ",
            commune_ctx$ser_code, " (", commune_ctx$ser_nom, ")",
            if (commune_ctx$multiple) " ; contour sur plusieurs SER, voir l'avertissement" else "")
    cfg$ser_code <- commune_ctx$ser_code
  }
  p_commune_insee <- if (is.null(commune_ctx)) NULL else commune_ctx$insee
  out_dir_ser <- file.path(cfg$out_dir, cfg$ser_code)
  options(sylvostation.download_retries = cfg$download_retries)  # reprise reseau (026)
  hors_ligne <- isTRUE(src$offline)
  cache <- cfg$cache_dir
  lidar_dir <- file.path(cfg$data_dir, "lidar")
  annees <- seq(cfg$safran_annees[1], cfg$safran_annees[2])
  mois_sv <- seq(cfg$saison_vegetation[1], cfg$saison_vegetation[2])
  greco <- substr(cfg$ser_code, 1, 1)
  grad_reg <- c("trophic", "hydric")  # modeles regionaux ; bioclim est calcule
  # Mission 032 : targets suit les objets globaux lus par une cible. Lire `cfg` ou `src`
  # en entier rendrait ser, emprise, tiles et lidar_files perimes a chaque cle ajoutee
  # a config.yml (10 a 16 h de LiDAR). Ces cibles ne lisent donc que les scalaires
  # ci-dessous : seule la modification d'une de ces valeurs les periment.
  p_ser_code <- cfg$ser_code
  p_ser_buffer_m <- cfg$buffer_m
  p_max_tiles <- cfg$max_tiles
  # marge de MNT autour de l'emprise pour le relief (m) : PROVISOIRE, sans source (mission 043)
  # lue dans config.yml (dem_marge_m), valeur par defaut unique dans le paquet ; la cle est ensuite RETIREE de
  # `cfg` : un cfg modifie invaliderait presque toutes les cibles deja calculees (mission 032)
  p_dem_marge <- as.numeric(sylvostation::dem_margin_value(cfg$dem_marge_m))   # double comme avant (le digest compte)
  cfg$dem_marge_m <- NULL
  # masque forestier fourni en fichier (mission 195) : cle RETIREE de cfg (comme dem_marge_m) pour ne
  # pas invalider les cibles deja calculees ; seule la cible `forest` en depend.
  p_forest_fichier <- cfg$forest_mask_fichier
  p_forest_couche <- cfg$forest_mask_couche
  cfg$forest_mask_fichier <- NULL
  cfg$forest_mask_couche <- NULL
  p_block_size <- cfg$lidar_block_size
  p_lidar_buffer_m <- cfg$lidar_buffer_m   # change le calcul des dalles
  p_lidar_ncores <- cfg$lidar_ncores       # ne change pas le resultat (voir run_tile_block)
  p_lidar_res_m <- 1                         # maille LiDAR (m) = defaut de run_tile_block
  p_lidar_engine <- "auto"                   # moteur = defaut de run_tile_block
  cfg_emprise <- cfg[intersect(c("emprise", "emprise_test", "ser_code", "commune"), names(cfg))]
  src_ser <- src$ser
  src_commune <- if (is.null(src$commune)) list(source = "wfs") else src$commune
  src_laz <- src$laz
  p_azonal <- isTRUE(cfg$azonal)   # mission 055 : stations azonales (scalaire, comme p_ser_code)
  src_zdh <- src$zdh
  gbif_ok <- function() all(nzchar(Sys.getenv(c("GBIF_USER", "GBIF_PWD", "GBIF_EMAIL"))))

  pipeline <- list(
    # --- emprise, dalles LiDAR (branchement dynamique par blocs), terrain --------------
    tar_target(ser, sylvostation::get_ser(p_ser_code, buffer_m = p_ser_buffer_m,
                                          source = src_ser$source, path = src_ser$path,
                                          data_dir = cache)),
    # emprise fournie en fichier, suivie par son contenu (mission 195) ; vide sinon
    tar_target(commune_fichier, if (is.null(src_commune$path)) character(0) else src_commune$path,
               format = "file"),
    tar_target(commune, if (is.null(p_commune_insee)) NULL else
      sylvostation::get_commune(p_commune_insee, source = src_commune$source,
                                path = if (length(commune_fichier)) commune_fichier else NULL, layer = cfg_emprise$commune$couche,
                                data_dir = cache)),
    tar_target(emprise, sylvostation::real_extent(ser, cfg_emprise, commune = commune)),
    # resume de la commune (SER deduite, parts du contour) ecrit a cote des sorties (mission 043)
    tar_target(commune_resume, if (is.null(commune_ctx)) NULL else
      sylvostation::write_commune_summary(commune_ctx, file.path(out_dir_ser)), format = "file"),
    # dalles de l'emprise ELARGIE de la marge de MNT (relief au bord, mission 043)
    tar_target(tiles, {
      t <- if (hors_ligne) sylvostation::local_tiles(src_laz) else
        sylvostation::list_tiles(sf::st_buffer(emprise, p_dem_marge))
      sylvostation::select_tiles(t, p_max_tiles)
    }),
    tar_target(tile_blocks, sylvostation::tile_blocks(tiles, p_block_size),
               iteration = "list"),
    # une branche par bloc de 3 x 3 dalles. Cache par dalle (mission 032) : run_tile_block()
    # reutilise une dalle dont mnt_/mhc_ existent, se lisent, sont en EPSG:2154 a la maille
    # voulue et ont ete calcules avec les memes parametres ; sinon il la recalcule.
    # Recalcul force : SYLVOSTATION_LIDAR_FORCE=1 puis tar_invalidate(lidar_files) (docs/pipeline.md).
    tar_target(lidar_files, sylvostation::run_tile_block(
      tile_blocks, lidar_dir, res = p_lidar_res_m, buffer = p_lidar_buffer_m,
      ncores = p_lidar_ncores, engine = p_lidar_engine,
      force = identical(Sys.getenv("SYLVOSTATION_LIDAR_FORCE"), "1")),
      pattern = map(tile_blocks), format = "file"),
    tar_target(dtm, sylvostation::mosaic_tiles(lidar_files, "mnt", fact = 5,
                                               tile_ids = tiles$tile_id)),
    tar_target(grid, sylvostation::real_grid(emprise, dtm, cfg$resolution_m)),
    tar_target(hydro, {
      b <- sf::st_bbox(terra::ext(grid) + 1000, crs = sf::st_crs(2154))
      sylvostation::get_hydro_network(b, source = src$hydro$source, path = src$hydro$path)
    }),
    tar_target(terrain, sylvostation::real_terrain(dtm, grid, streams = hydro, mrvbf = TRUE,
                                                     mrvbf_res = cfg$mrvbf_res_m)),
    # fichier du masque fourni, suivi par son contenu (mission 195) ; vide si le MHC sert
    tar_target(forest_fichier, if (is.null(p_forest_fichier)) character(0) else p_forest_fichier,
               format = "file"),
    # DEUX MASQUES (mission 201, ADR 0009). Masque d'APPRENTISSAGE : MHC > 5 m, toujours ; il fixe
    # les seuils. Masque d'APPLICATION (`forest`) : le fichier fourni s'il y en a un, sinon le MHC ;
    # il sert a la carte des types, aux gradients masques et a l'incertitude.
    tar_target(forest_apprentissage, if (isTRUE(cfg$forest_mask)) {
      sylvostation::forest_mask(lidar_files, grid, height = cfg$forest_height_m)
    } else NULL),
    tar_target(forest, if (isTRUE(cfg$forest_mask)) {
      if (is.null(p_forest_fichier)) forest_apprentissage else
        sylvostation::forest_mask_file(forest_fichier, grid, layer = p_forest_couche)
    } else NULL),

    # --- geologie BD Charm-50 ----------------------------------------------------------
    tar_target(geol_sf, sylvostation::read_geology(
      if (hors_ligne) src$geol$paths else
        vapply(src$geol$urls, sylvostation::fetch_cached, "", dir = file.path(cache, "bdcharm")),
      emprise = sf::st_bbox(terra::ext(grid) + 1000, crs = sf::st_crs(2154)))),
    # emprise: ser : la SER peut deborder des departements BD Charm-50 lus (avertissement)
    tar_target(geol_coverage, if (identical(cfg$emprise, "ser")) {
      sylvostation::geology_coverage(geol_sf, emprise, cfg$bdcharm_departements)
    } else NA_real_),
    tar_target(geol_classes, suppressWarnings(
      sylvostation::recode_lithology(sylvostation::list_formations(geol_sf)))),
    tar_target(geol_rast, sylvostation::rasterize_geol(geol_sf, grid, "classe", table = geol_classes)),
    tar_target(geol_dom, sylvostation::dominant_lithology(geol_rast, radius = cfg$ifn_precision_m)),

    # --- placettes IFN de la GRECO, valeurs indicatrices, climat SAFRAN ---------------
    tar_target(ifn, sylvostation::filter_releves(sylvostation::filter_greco(
      sylvostation::load_ifn(if (hors_ligne) src$ifn_dir else
        sylvostation::fetch_ifn(src$ifn_url, cache), precision_m = cfg$ifn_precision_m),
      greco))),
    tar_target(taxref, sylvostation::read_taxref(
      if (hors_ligne) src$taxref else sylvostation::fetch_cached(src$taxref, cache))),
    tar_target(indicateurs, sylvostation::load_indicator_values(
      "tichy", src$tichy, taxref, taxa = unique(ifn$flore$CD_REF))),
    tar_target(indicateurs_noms, sylvostation::load_indicator_values("tichy", src$tichy, taxref)),
    tar_target(safran, sylvostation::read_safran(
      if (hors_ligne) src$safran else {
        b <- sf::st_bbox(sf::st_union(c(sf::st_as_sfc(sf::st_bbox(ifn$placettes)),
                                       sf::st_as_sfc(sf::st_bbox(emprise)))))
        sylvostation::fetch_safran(annees, b, file.path(cache, "safran"))
      })),
    # climat kilometrique : interpolation bilineaire entre centres de mailles (mission 033)
    tar_target(climat, sylvostation::safran_climate(safran, months = mois_sv,
                                                    interpolation = cfg$safran_interpolation)),
    # --- temperature corrigee du relief (mission 039) -------------------------------------
    # MNT BD ALTI de 250 m (IGN, Licence Ouverte) sur les placettes et l'emprise ; altitude
    # moyenne des mailles SAFRAN ; gradient lu entre les mailles (T ~ z + x + y) ; T corrigee
    # moyennee dans 700 m (couche large, apprentissage) et a la cellule (t_corr, fine, carte).
    # Hors ligne sans mnt_large_path, ou climat_temperature: bilineaire : NULL (avertissement).
    tar_target(mnt_large_file, {
      if (!identical(cfg$climat_temperature, "corrigee")) return(NULL)
      if (!is.null(src$mnt_large)) return(src$mnt_large)
      if (hors_ligne) {
        warning("climat_temperature: corrigee, mais aucun MNT de 250 m hors ligne ",
                "(mnt_large_path absent) : temp\u00e9rature bilin\u00e9aire gard\u00e9e.", call. = FALSE)
        return(NULL)
      }
      sylvostation::fetch_mnt_large(
        sf::st_bbox(sf::st_union(c(sf::st_as_sfc(sf::st_bbox(ifn$placettes)),
                                   sf::st_as_sfc(sf::st_bbox(emprise))))),
        file.path(cache, "bdalti"), res = cfg$mnt_large_res_m, margin_m = 12000)
    }),
    tar_target(alt_mailles, if (is.null(mnt_large_file)) NULL else
      sylvostation::safran_cell_altitude(safran, terra::rast(mnt_large_file))),
    # mailles SAFRAN de 8 km qui touchent l'emprise (contour rouge des cartes du rapport, mission 044)
    tar_target(safran_mailles, sylvostation::safran_cells_touching(
      sylvostation::safran_cell_polygons(safran), terra::ext(grid))),
    tar_target(t_lapse, if (is.null(alt_mailles)) NULL else
      sylvostation::safran_lapse_rate(safran, alt_mailles)),
    tar_target(t_validation, if (is.null(alt_mailles)) NULL else
      sylvostation::t_correction_validation(safran, alt_mailles)),
    tar_target(t_coarse, if (is.null(t_lapse)) NULL else
      sylvostation::coarse_t_corr_layer(terra::rast(mnt_large_file), safran, alt_mailles,
                                        t_lapse, radius = cfg$ifn_precision_m)),
    # gradients des placettes : maille large seulement (regle des 700 m)
    tar_target(ifn_gradients, sylvostation::ifn_real_gradients(
      ifn, indicateurs, climat, safran, ru_source = cfg$ru_source, annees = annees,
      interpolation = cfg$safran_interpolation, t_layer = t_coarse)),

    # --- carte hydrique (mission 021) : k r.sun, RU par maille, BILJOU --------
    # k = rayonnement r.sun (ciel clair) de la pente / plat ; variable fine, grille seule
    tar_target(dem_large, sylvostation::real_dem_margin(dtm, grid, p_dem_marge)),
    tar_target(solar_k, {
      k <- sylvostation::real_solar_factor(dem_large, grid, linke = cfg$solar_linke,
                                      albedo = cfg$solar_albedo, step = cfg$solar_step_h,
                                      nprocs = cfg$lidar_ncores)
      list(k = k, methode = attr(k, "methode"), repli = attr(k, "repli"))
    }),
    # RU uniforme par maille SAFRAN (provisoire) : mediane euptf2 des placettes IFN ;
    # mediane de l'emprise sous ru_min_placettes placettes (mission 033)
    tar_target(ru_mailles, sylvostation::ru_by_safran_cell(
      ifn_gradients, safran, emprise = sf::st_bbox(terra::ext(grid), crs = sf::st_crs(2154)),
      min_placettes = cfg$ru_min_placettes)),
    # RU de la carte (mission 039) : RU apprise (geologie et SoilGrids dans 700 m) si
    # disponible, sinon RU uniforme par maille ; T corrigee du relief dans BILJOU si disponible
    tar_target(hydric_grid, {
      ru <- if (is.null(ru_map)) ru_mailles else sylvostation::ru_fill_by_cell(
        terra::resample(ru_map, solar_k$k[[1]], method = "bilinear"), ru_mailles, safran)
      corr <- !is.null(t_lapse) && identical(cfg$safran_interpolation, "bilineaire")
      h <- sylvostation::hydric_stress_grid(
        solar_k$k, ru, safran, altitude = terrain[["altitude"]], annees = annees,
        pas_k = cfg$hydric_pas_k, n_controle = cfg$hydric_n_controle, k_methode = solar_k$methode,
        interpolation = cfg$safran_interpolation, node_res = cfg$hydric_node_res_m,
        t_lapse = if (corr) t_lapse, alt_mailles = if (corr) alt_mailles,
        etp_carte = cfg$etp_carte, dt_cellule = corr && isTRUE(cfg$hydric_dt_cellule),
        interp_noeuds = if (identical(cfg$safran_interpolation, "bilineaire")) cfg$hydric_interp_noeuds else "aucune",
        # mission 056 : Istress aux k quantiles de la RU (loi des residus de la validation croisee)
        ru_decalages = if (!is.null(ru_loi) && !is.null(ru_map)) ru_loi$decalages)
      gq <- attr(h, "grad_quantiles")
      # gradient continu de la carte : -Istress de la RU mediane de la loi (monotone en RU : la
      # mediane de l'Istress est l'Istress de la RU mediane) ; sinon, RU ponctuelle (avant 056)
      gmed <- if (is.null(gq)) h[["grad_hydrique_carte"]] else
        gq[[which.min(abs(ru_loi$probs - 0.5))]]
      names(gmed) <- "grad_hydrique_carte"
      list(r = h, methode = attr(h, "methode"), ecart = attr(h, "ecart"),
           param = attr(h, "parametres"),
           mailles = attr(h, "mailles"), repli = attr(h, "repli"), gq = gq, grad = gmed,
           loi = attr(h, "ru_decalages"),
           mode = if (is.null(gq)) "ponctuelle" else "probabiliste")
    }),
    # loi de la RU apprise (mission 056) : decalages des quantiles des residus de la validation
    # croisee spatiale par blocs ; absente si la classe est ponctuelle ou si la RU n'est pas apprise
    tar_target(ru_loi, {
      cv1 <- if (is.null(ru_cv)) NULL else
        (if (!is.null(ru_cv$principal)) ru_cv$principal else ru_cv$sensibilite)
      # sans RU apprise ni validation croisee (hors ligne), pas de loi : classe ponctuelle, dite par
      # l'etat de preuve (hydrique_classe_demandee contre hydrique_classe)
      if (!identical(cfg$hydrique_classe, "probabiliste") || is.null(ru_map) || is.null(cv1)) NULL else
        sylvostation::ru_residual_law(cv1, k = cfg$hydrique_k)
    }),
    # probabilite de chaque classe H par cellule (bornes GRECO), classe la plus probable, fiabilite
    tar_target(hydric_proba, if (is.null(hydric_grid$gq)) NULL else
      sylvostation::class_probabilities(hydric_grid$gq, thresholds$hydric,
                                        egalite = cfg$hydrique_egalite)),

    # --- predicteurs, ancrages GBIF (en ligne), modeles ---------------------------------
    tar_target(soils, if (is.null(src$soils)) NULL else
      sylvostation::stack_soil_layers(src$soils, grid)),
    # predicteurs a maille large : climat (SAFRAN) ; coarse_vars ne depend pas de la
    # lithologie encodee (qui depend de l'apprentissage) : pas de cycle (mission 035)
    tar_target(predictors_climat, {
      p <- sylvostation::coarse_predictors(climat, grid)
      if (!is.null(t_coarse)) {
        p <- c(p, terra::resample(terra::crop(t_coarse, terra::ext(grid) + 2000, snap = "out"),
                                  grid, method = "bilinear"))
      }
      p
    }),
    # variables climatiques des modeles (mission 039) : climat_temperature et trophique_climat
    # de config.yml ; sans T corrigee disponible, la T bilineaire (avertissement si demandee)
    tar_target(clim_vars, {
      tro <- cfg$trophique_climat
      if (identical(tro, "corrige") && is.null(t_coarse)) {
        warning("trophique_climat: corrige sans temp\u00e9rature corrig\u00e9e disponible : ",
                "climat actuel gard\u00e9.", call. = FALSE)
        tro <- "actuel"
      }
      v <- sylvostation::model_climate_vars(
        if (is.null(t_coarse)) "bilineaire" else cfg$climat_temperature, tro)
      for (k in c("trophic", "hydric", "toutes")) v[[k]] <- intersect(v[[k]], names(predictors_climat))
      v
    }),
    tar_target(coarse_vars, clim_vars$toutes),
    # t_corr a la cellule (MNT fin) : variable fine, carte seulement (bioclimat)
    tar_target(t_corr_grid, if (is.null(t_lapse)) NULL else
      sylvostation::t_corrected(terrain[["altitude"]], safran, alt_mailles, t_lapse)),
    # --- RU apprise (mission 039) : SoilGrids (texture, cailloux) + euptf2, dans 700 m ---
    # hors ligne : soilgrids_texture_path (GeoTIFF a 24 couches, mission 039b), sinon absent
    tar_target(soilgrids_texture_files, if (!identical(cfg$ru_carte, "apprise")) NULL else
      if (!is.null(src$soilgrids_texture)) src$soilgrids_texture else if (hors_ligne) NULL else
      sylvostation::fetch_soilgrids_texture(
        sf::st_bbox(sf::st_union(c(sf::st_as_sfc(sf::st_bbox(ifn$placettes)),
                                   sf::st_as_sfc(sf::st_bbox(emprise))))),
        file.path(cache, "soilgrids"))),
    tar_target(cu700, if (is.null(soilgrids_texture_files)) NULL else
      sylvostation::coarse_cu_layers(sylvostation::soilgrids_cu(soilgrids_texture_files),
                                     radius = cfg$ifn_precision_m)),
    tar_target(ru_learn, if (is.null(cu700)) NULL else
      sylvostation::ru_learned_data(trophic_enc$data, cu700)),
    tar_target(ru_model, if (is.null(ru_learn)) NULL else
      sylvostation::fit_gradient(ru_learn$data, "ru_mm", ru_learn$vars, points_source = "ifn",
                                 ifn_precision_m = cfg$ifn_precision_m, num_trees = 500, seed = 1)),
    tar_target(ru_cv, if (is.null(ru_learn)) NULL else stats::setNames(lapply(
      list(cfg$cv_block_m, cfg$cv_block_sensibilite_m), function(b) tryCatch(
        sylvostation::spatial_cv(ru_learn$data, "ru_mm", ru_learn$vars, k = 5, points_source = "ifn",
                                 block_size = b, ifn_precision_m = cfg$ifn_precision_m,
                                 num_trees = 500, seed = 1),
        error = function(e) {
          warning("ru_cv : ", conditionMessage(e), call. = FALSE)
          NULL
        })), c("principal", "sensibilite"))),
    tar_target(ru_map, if (is.null(ru_model)) NULL else {
      lay <- c(litho_layer, formation_layer,
               terra::resample(terra::crop(cu700, terra::ext(grid) + 2000, snap = "out"), grid,
                               method = "bilinear"))
      r <- sylvostation::predict_raster(ru_model, lay, aoa = FALSE)[["pred"]]
      names(r) <- "ru_apprise"
      r
    }),
    tar_target(ru_sg_diagnostic, if (is.null(cu700)) NULL else
      sylvostation::ru_soilgrids_diagnostic(
        ifn_gradients[is.finite(ifn_gradients$ru_mm), c("id_placette", "source", "loc_precision_m", "ru_mm")],
        cu700)),
    # bilan lateral (Piedallu et al. 2006, tableau 20) : carte de controle, desactive par defaut
    tar_target(lateral, if (!isTRUE(cfg$bilan_lateral)) NULL else {
      b <- sylvostation::lateral_balance(dtm, coef = cfg$bilan_lateral_coef,
                                         offsets = cfg$bilan_lateral_ru_mm)
      list(r = b[[c("bilan_lateral", "ru_bilan_lateral")]], parts = attr(b, "parts"))
    }),
    # pH SoilGrids 0-5 cm (250 m, CC BY 4.0) moyenne dans 700 m : maille large. Hors ligne
    # ou soilgrids_ph: false : absent (jamais remplace). Exactitude sur la France non evaluee.
    tar_target(soilgrids_file, if (hors_ligne || !isTRUE(cfg$soilgrids_ph)) NULL else
      sylvostation::fetch_soilgrids_ph(
        sf::st_bbox(sf::st_union(c(sf::st_as_sfc(sf::st_bbox(ifn$placettes)),
                                   sf::st_as_sfc(sf::st_bbox(emprise))))),
        file.path(cache, "soilgrids"))),
    tar_target(ph_layer, if (is.null(soilgrids_file)) NULL else
      sylvostation::soilgrids_disk_mean(terra::rast(soilgrids_file), cfg$ifn_precision_m)),
    tar_target(predictors, {
      out <- c(predictors_climat, litho_layer, formation_layer)
      if (!is.null(ph_layer)) {
        out <- c(out, terra::resample(terra::crop(ph_layer, terra::ext(grid) + 2000, snap = "out"),
                                      grid, method = "bilinear"))
      }
      fines <- setdiff(names(terrain), sylvostation::empty_layers(terrain))
      out <- c(out, terrain[[fines]])
      if (!is.null(soils)) out <- c(out, soils)
      out
    }),
    # --- pH et azote a part (mission 425) : memes predicteurs larges et meme methode que le
    # trophique regional, sans le peuplement (ADR 0008). Rien ne les lit dans les bandes, les types
    # ou la cle. Le pH SoilGrids est un predicteur : il ne peut pas servir de controle.
    tar_target(ph_azote_modeles, sylvostation::fit_ph_azote(
      train$trophic, vars_modele$trophic, block_size = cvs$trophic$block_size,
      block_sensibilite = cfg$cv_block_sensibilite_m, k = cfg$litho_encoding_k,
      ifn_precision_m = cfg$ifn_precision_m)),
    tar_target(ph_azote_reference, sylvostation::ph_reference(ph_azote_modeles, ifn_gradients)),
    tar_target(ph_azote_cartes, {
      m <- sylvostation::predict_ph_azote(ph_azote_modeles, predictors, geol_dom, geol_sf, grid,
                                          radius = cfg$ifn_precision_m)
      lapply(m, function(r) terra::wrap(if (is.null(forest)) r else terra::mask(r, forest[["foret"]])))
    }),
    tar_target(ph_azote_sorties, sylvostation::write_ph_azote(
      lapply(ph_azote_cartes, function(r) sylvostation::clip_raster(terra::unwrap(r), emprise_masque)),
      ph_azote_modeles$validation,
      file.path(cfg$out_dir, cfg$ser_code)), format = "file"),
    # controle par la carte des sols (mission 425) : refait a chaque calcul ; rien n'est cale dessus
    tar_target(controle_sols, {
      couches <- gradient_sortie[["hydric"]]
      names(couches) <- "eau"
      f_ph <- grep("ph_azote[.]tif$", ph_azote_sorties, value = TRUE)
      if (length(f_ph)) couches <- c(couches, terra::rast(f_ph))
      ru <- sylvostation::clip_raster(if (is.null(ru_map)) hydric_grid$r[["ru_maille"]] else
        ru_map, emprise_masque)
      ru <- terra::resample(ru, couches[[1]], method = "bilinear")
      if (!is.null(forest)) ru <- terra::mask(ru, couches[["eau"]])
      names(ru) <- "ru_mm"
      sylvostation::write_soil_control(c(couches, ru), sf::st_bbox(emprise),
                                       file.path(cfg$out_dir, cfg$ser_code), offline = hors_ligne,
                                       actif = isTRUE(cfg$controle_sols))
    }, format = "file", cue = targets::tar_cue(mode = "always")),
    tar_target(anchors, if (hors_ligne) NULL else {
      occ <- sylvostation::get_gbif(emprise, method = if (cfg$gbif_method == "download" && gbif_ok())
        "download" else "search", path = file.path(cache, "gbif"))
      chm <- sylvostation::mosaic_tiles(lidar_files, "mhc", fact = 5)
      cl <- sylvostation::clean_occ(occ, canopy = chm)
      sylvostation::gbif_anchors(sylvostation::grid_bioindication(cl, indicateurs_noms), cl,
                                 predictors)
    }),
    # lithologie dominante dans 700 m aux placettes (mission 035) : BD Charm-50 de tous les
    # departements de la GRECO lus ; disque a moins de litho_min_cover couvert = pas de
    # lithologie (placette retiree et comptee, jamais completee)
    tar_target(geol_placettes, sylvostation::read_geology(
      if (hors_ligne) src$geol$paths else
        vapply(src$geol$urls, sylvostation::fetch_cached, "", dir = file.path(cache, "bdcharm")),
      emprise = sf::st_bbox(sf::st_buffer(sf::st_as_sfc(sf::st_bbox(ifn_gradients)),
                                          cfg$ifn_precision_m + 1000)))),
    tar_target(geol_classes_placettes, suppressWarnings(
      sylvostation::recode_lithology(sylvostation::list_formations(geol_placettes)))),
    tar_target(litho_placettes, sylvostation::lithology_at_points(
      ifn_gradients[, c("id_placette", "source", "loc_precision_m")], geol_placettes,
      geol_classes_placettes,
      radius = cfg$ifn_precision_m, min_cover = cfg$litho_min_cover)),
    tar_target(train_climat, stats::setNames(lapply(grad_reg, function(g) {
      d <- ifn_gradients[!is.na(ifn_gradients[[g]]), ]
      d[stats::complete.cases(sf::st_drop_geometry(d)[, coarse_vars, drop = FALSE]), ]
    }), grad_reg)),
    # trophique : lithologie (classe) et formation dominantes dans 700 m, encodees par le
    # trophique moyen retreci, hors pli pour l'apprentissage ; les encodages complets servent
    # a la carte (couches litho_layer et formation_layer)
    tar_target(trophic_enc, {
      d <- train_climat$trophic
      i <- match(d$id_placette, litho_placettes$id_placette)
      d$coarse_litho_700m <- litho_placettes$coarse_litho_700m[i]
      d$coarse_formation_700m <- litho_placettes$coarse_formation_700m[i]
      if (!is.null(ph_layer)) {
        ph <- sylvostation::raster_at_points(d[, c("id_placette", "source", "loc_precision_m")], ph_layer)
        d$coarse_ph_soilgrids_700m <- ph$coarse_ph_soilgrids_700m[match(d$id_placette, ph$id_placette)]
        d <- d[!is.na(d$coarse_ph_soilgrids_700m), ]
      }
      # classe (12 niveaux, des centaines de placettes par niveau) : encodage avec toute la partie
      # d'apprentissage (R2 par blocs 0,15 contre 0,09 hors pli) ; formation (centaines de
      # niveaux, certains rares) : hors pli, qui limite le surapprentissage (mission 035)
      e1 <- sylvostation::encode_by_blocks(d, "trophic", "coarse_litho_700m", "coarse_litho_enc",
                                           k = cfg$litho_encoding_k, oof = FALSE,
                                           block_size = cfg$cv_block_m)
      e2 <- sylvostation::encode_by_blocks(e1$data, "trophic", "coarse_formation_700m",
                                           "coarse_formation_enc", k = cfg$litho_encoding_k,
                                           block_size = cfg$cv_block_m)
      list(data = e2$data, encoding = e1$encoding, encoding_formation = e2$encoding,
           retirees = e1$retirees)
    }),
    tar_target(litho_layer, sylvostation::lithology_encoded_layer(geol_dom, trophic_enc$encoding)),
    tar_target(formation_layer, sylvostation::formation_encoded_layer(
      geol_sf, grid, trophic_enc$encoding_formation, radius = cfg$ifn_precision_m)),
    tar_target(train, list(trophic = trophic_enc$data, hydric = train_climat$hydric)),
    tar_target(vars_modele, list(
      trophic = c(clim_vars$trophic, "coarse_litho_enc", "coarse_formation_enc",
                  if (!is.null(ph_layer)) "coarse_ph_soilgrids_700m"),
      hydric = clim_vars$hydric)),
    tar_target(calibration_effectifs, sylvostation::calibration_counts(
      ifn, ifn_gradients, train_climat, litho_placettes, trophic_enc$data)),
    tar_target(models, stats::setNames(lapply(grad_reg, function(g) {
      sylvostation::fit_gradient(train[[g]], g, vars_modele[[g]], points_source = "ifn",
                                 ifn_precision_m = cfg$ifn_precision_m, num_trees = 500, seed = 1)
    }), grad_reg)),
    # CV : l'encodage est refait dans chaque pli (reponse du pli de test jamais utilisee)
    tar_target(cvs, stats::setNames(lapply(grad_reg, function(g) {
      sylvostation::spatial_cv(train[[g]], g, vars_modele[[g]], k = 5, points_source = "ifn",
                               block_size = cfg$cv_block_m,
                               ifn_precision_m = cfg$ifn_precision_m, num_trees = 500, seed = 1,
                               encode = if (g == "trophic") list(
                                 list(var = "coarse_litho_700m", name = "coarse_litho_enc",
                                      k = cfg$litho_encoding_k, oof = FALSE),
                                 list(var = "coarse_formation_700m", name = "coarse_formation_enc",
                                      k = cfg$litho_encoding_k, oof = TRUE)))
    }), grad_reg)),
    # sensibilite : meme validation croisee de CHAQUE gradient modelise avec des blocs de
    # cv_block_sensibilite_m (8 358 m par defaut), publiee a cote du chiffre principal (blocs de
    # cv_block_m). Un echec (jeu trop petit pour 5 plis de cette taille, par exemple hors ligne)
    # donne un avertissement avec sa raison et un element NULL : la ligne est omise, pas muette.
    tar_target(cv_sensibilite, stats::setNames(lapply(grad_reg, function(g) {
      tryCatch(sylvostation::spatial_cv(
        train[[g]], g, vars_modele[[g]], k = 5, points_source = "ifn",
        block_size = cfg$cv_block_sensibilite_m, ifn_precision_m = cfg$ifn_precision_m,
        num_trees = 500, seed = 1,
        encode = if (g == "trophic") list(
          list(var = "coarse_litho_700m", name = "coarse_litho_enc", k = cfg$litho_encoding_k,
               oof = FALSE),
          list(var = "coarse_formation_700m", name = "coarse_formation_enc",
               k = cfg$litho_encoding_k, oof = TRUE))),
        error = function(e) {
          warning("cv_sensibilite (", g, ") : ", conditionMessage(e),
                  " ; ligne de sensibilit\u00e9 omise.", call. = FALSE)
          NULL
        })
    }), grad_reg)),
    # --- controle par essence et sensibilite (mission 037, ADR 0008) --------------------------
    # L'essence n'entre JAMAIS dans train, vars_modele, models, cvs, maps ni dans les types : ces
    # cibles ne servent qu'a des sorties publiees a part (controle_essence*.csv,
    # sensibilite_essence.csv). Seuils : valeur provisoire, sans source, a verifier (config.yml).
    tar_target(espar_codes, sylvostation::read_espar_codes()),
    # table essence -> CD_REF de l'IFN (espar-cdref13.csv, extraite avec l'archive) : retrait des
    # essences de l'indice par jointure sur CD_REF, optimums de Tichy par CD_REF
    tar_target(ifn_dir, if (hors_ligne) src$ifn_dir else sylvostation::fetch_ifn(src$ifn_url, cache)),
    tar_target(espar_cdref, sylvostation::read_espar_cdref(ifn_dir)),
    tar_target(arbres_cd_ref, sylvostation::read_tree_cd_ref(ifn_dir)),
    tar_target(essence_dominante, sylvostation::dominant_species(
      ifn$arbre, train$trophic$id_placette, min_share = cfg$essence_part_pure)),
    # un echec donne un avertissement avec sa raison et NULL (sortie omise), jamais un silence
    tar_target(controle_essence, tryCatch({
      sylvostation::essence_control(
        train$trophic, list(cvs$trophic, cv_sensibilite$trophic), essence_dominante,
        sylvostation::species_optima(essence_dominante$espar[essence_dominante$pure %in% TRUE],
                                     indicateurs, espar_cdref, espar_codes),
        sylvostation::trophic_without_trees(ifn$flore, indicateurs, arbres_cd_ref,
                                            train$trophic$id_placette),
        part_pure = cfg$essence_part_pure, min_placettes = cfg$essence_min_placettes,
        alerte_ecart = cfg$essence_alerte_ecart, alerte_ratio = cfg$essence_alerte_ratio,
        alerte_pente = cfg$essence_alerte_pente)
    }, error = function(e) {
      warning("controle_essence : ", conditionMessage(e), " ; controle omis.", call. = FALSE)
      NULL
    })),
    tar_target(cv_essence, tryCatch(sylvostation::essence_sensitivity(
      train$trophic, vars_modele$trophic,
      # memes encodages que cvs (lithologie, formation) : copie volontaire, cvs reste inchange
      encode = list(
        list(var = "coarse_litho_700m", name = "coarse_litho_enc", k = cfg$litho_encoding_k, oof = FALSE),
        list(var = "coarse_formation_700m", name = "coarse_formation_enc", k = cfg$litho_encoding_k,
             oof = TRUE)),
      dominant = essence_dominante,
      block_sizes = unique(c(cvs$trophic$block_size, cfg$cv_block_sensibilite_m)),
      part_pure = cfg$essence_part_pure, min_placettes = cfg$essence_min_placettes,
      k = cfg$litho_encoding_k, ifn_precision_m = cfg$ifn_precision_m, num_trees = 500, seed = 1),
      error = function(e) {
        warning("cv_essence : ", conditionMessage(e), " ; sensibilit\u00e9 omise.", call. = FALSE)
        NULL
      })),
    # option (desactivee par defaut, licence contradictoire) : moyennes par classe seulement
    tar_target(controle_bdforet, if (!isTRUE(cfg$bdforet_controle)) NULL else {
      m <- sylvostation::bdforet_class_means(
        sylvostation::fetch_bdforet(emprise, file.path(cache, "bdforet")), gradient_map$trophic,
        buffer_m = cfg$bdforet_tampon_m, min_polygones = cfg$bdforet_min_polygones)
      g <- sylvostation::espar_group_tfv(essence_dominante$espar)
      p <- essence_dominante$pure %in% TRUE
      m$moyenne_placettes_ifn <- as.numeric(tapply(train$trophic$trophic[p], g[p], mean)[m$classe])
      m
    }),
    # composante locale (en ligne seulement) : trophique sur les ancrages GBIF
    # Variables du local : les MEMES variables larges que le regional (vars_modele$trophic : il suit
    # trophique_climat de lui-meme, coarse_t_corr_700m n'y entre que si le regional l'a) plus des
    # variables FINES nommees (terrain fin non vide, sols) ; jamais names(predictors).
    # une couche coarse_ (maille >= 90 m, stack_soil_layers) est LARGE : elle n'entre dans le local que
    # si le regional l'a (vars_modele$trophic) ; vars_fines ne garde que le terrain fin non coarse_
    tar_target(vars_fines, {
      v <- c(setdiff(names(terrain), sylvostation::empty_layers(terrain)),
             if (!is.null(soils)) names(soils))
      v[!startsWith(v, "coarse_")]
    }),
    # Toujours une liste quand des ancrages ont ete cherches : `model`/`cv`/`data`, ou `n_complets`
    # (effectif insuffisant) ou `erreur` (echec de l'ajustement, message d'origine).
    tar_target(local_trophic, {
      if (is.null(anchors)) return(NULL)
      v <- sylvostation::local_trophic_vars(vars_modele$trophic, vars_fines)
      d <- anchors[stats::complete.cases(sf::st_drop_geometry(anchors)[, c("trophic", v)]), ]
      if (nrow(d) < cfg$local_min_ancrages) return(list(n_complets = nrow(d)))
      # un echec (trop peu de blocs pour 5 plis, par exemple) : avertissement avec sa raison, pas de
      # modele local, carte regionale gardee (jamais un arret ni un silence)
      tryCatch(list(model = sylvostation::fit_gradient(d, "trophic", v, num_trees = 500, seed = 1),
                    cv = sylvostation::spatial_cv(d, "trophic", v, k = 5, num_trees = 500, seed = 1),
                    data = d, n_complets = nrow(d), variables = v),
               error = function(e) {
                 warning("local_trophic : ", conditionMessage(e), " ; mod\u00e8le local omis.", call. = FALSE)
                 list(n_complets = nrow(d), erreur = conditionMessage(e))
               })
    }),
    # cartes du modele REGIONAL (IFN) : jamais remplacees ici ; le local n'entre que par maps
    tar_target(maps_regional, stats::setNames(lapply(grad_reg, function(g) {
      sylvostation::predict_raster(models[[g]], predictors, cv = cvs[[g]])
    }), grad_reg)),
    tar_target(local_map, if (is.null(local_trophic$model)) NULL else
      sylvostation::predict_raster(local_trophic$model, predictors, cv = local_trophic$cv)),
    # le local ne remplace le regional que s'il fait mieux en validation croisee sur les memes
    # ancrages et les memes plis (borne basse de l'IC du gain > local_gain_min). Hors ligne (pas
    # d'ancrage cherche) : pas de comparaison, carte regionale.
    tar_target(comparaison_locale, if (is.null(anchors)) NULL else
      sylvostation::compare_local_regional(
        local_trophic, maps_regional$trophic[["pred"]], n_anchors = nrow(anchors),
        gain_min = cfg$local_gain_min, min_anchors = cfg$local_min_ancrages,
        min_blocks = cfg$local_min_blocs, level = cfg$local_ic_niveau,
        n_boot = cfg$local_bootstrap,
        aoa_part = if (is.null(local_map) || !"aoa" %in% names(local_map)) NA_real_ else
          as.numeric(terra::global(local_map[["aoa"]], "mean", na.rm = TRUE)[1, 1]))),
    tar_target(maps, sylvostation::select_trophic_map(maps_regional, local_map,
                                                      comparaison_locale)$maps),
    tar_target(gradient_map, {
      ax <- attr(ifn_gradients, "bioclim_axis")
      # mission 039 : axe appris sur la T moyennee dans 700 m, applique a la T de la cellule
      b <- if (!is.null(t_corr_grid) && "coarse_t_corr_700m" %in% ax$vars) {
        sylvostation::apply_bioclim(c(predictors, t_corr_grid), ax,
                                    layers = c(coarse_t_corr_700m = "t_corr"))
      } else sylvostation::apply_bioclim(predictors, ax)
      # hydrique : -Istress calcule (mission 021) ; le modele regional hydrique
      # (placettes IFN) ne sert qu'a la validation croisee
      r <- c(maps$trophic[["pred"]], hydric_grid$grad, b)
      names(r) <- c("trophic", "hydric", "bioclim")
      if (!is.null(forest)) r <- terra::mask(r, forest[["foret"]])
      r
    }),
    # incertitude des cartes modelisees : trophique seul (la carte hydrique est calculee,
    # l'incertitude du modele regional hydrique ne la decrit pas)
    tar_target(uncertainty, {
      r <- do.call(c, lapply("trophic", function(g) {
        nm <- intersect(c("sd_cv", "aoa"), names(maps[[g]]))
        x <- maps[[g]][[nm]]
        names(x) <- paste0(nm, "_", g)
        x
      }))
      if (!is.null(forest)) r <- terra::mask(r, forest[["foret"]])
      r
    }),

    # --- typologie, caracterisation, cle ------------------------------------------------
    # mission 056 : avec la loi de la RU, le gradient hydrique des cellules (moyennes par type, libelles)
    # est la moyenne des quantiles de la classe retenue, jamais en contradiction avec la classe H
    tar_target(cells, {
      d <- terra::as.data.frame(gradient_map, cells = TRUE, na.rm = TRUE)
      if (!is.null(hydric_proba)) {
        d$hydric <- terra::values(hydric_proba[["grad_hydrique_classe"]], mat = FALSE)[d$cell]
      }
      d
    }),
    # mission 048 : bornes = quartiles des placettes IFN de toute la GRECO (pas des cellules de
    # l'emprise), pour qu'un code de type ait le meme sens dans toutes les SER de la GRECO.
    # Valeur aux placettes sur l'echelle de la carte, sans variable fine (regle des 700 m).
    tar_target(placettes_greco, sylvostation::greco_plot_values(
      ifn_gradients, models$trophic, train$trophic)),
    tar_target(thresholds, sylvostation::greco_thresholds(placettes_greco, source = c(
      trophic = paste0("placettes IFN de la GRECO ", greco, " : prediction hors sac du modele"),
      hydric = paste0("placettes IFN de la GRECO ", greco, " : -Istress calcule, sans relief fin"),
      bioclim = paste0("placettes IFN de la GRECO ", greco, " : score de apply_bioclim")),
      # 100 placettes minimum ; 30 seulement hors ligne (extrait d'une centaine de placettes)
      min_placettes = if (hors_ligne) 30L else 100L)),
    # cellules du masque d'APPRENTISSAGE (MHC > 5 m, mission 201) : elles definissent le domaine
    # d'apprentissage. Les seuils viennent des placettes de la GRECO (mission 048).
    tar_target(cells_apprentissage, sylvostation::learning_cells(cells, forest_apprentissage)),
    # cellules du masque d'application hors du domaine d'apprentissage : signalees, jamais comblees
    tar_target(domaine_apprentissage, sylvostation::learned_range(cells_apprentissage, grad)),
    tar_target(domaine_cellules, {
      f <- sylvostation::flag_out_of_domain(cells, domaine_apprentissage)
      f$hors_masque_apprentissage <- !cells$cell %in% cells_apprentissage$cell
      f$cell <- cells$cell
      f
    }),
    tar_target(domaine_raster, {
      r <- terra::rast(gradient_map[[1]], nlyrs = 2)
      names(r) <- c("extrapole", "hors_masque_apprentissage")
      terra::values(r) <- NA_real_
      r[["extrapole"]][domaine_cellules$cell] <- as.numeric(domaine_cellules$extrapole)
      r[["hors_masque_apprentissage"]][domaine_cellules$cell] <- as.numeric(domaine_cellules$hors_masque_apprentissage)
      r
    }),
    # mission 056 : avec la loi de la RU, la classe H d'une cellule est la plus probable ; les
    # classes trophique et bioclimatique restent celles de leur gradient
    tar_target(cell_types, sylvostation::discretise(
      cells[, grad], thresholds,
      classes = if (is.null(hydric_proba)) NULL else
        list(hydric = terra::values(hydric_proba[["classe_h"]], mat = FALSE)[cells$cell]))),
    tar_target(plot_types, {
      d <- sf::st_drop_geometry(ifn_gradients)
      t <- sylvostation::discretise(d[, grad], thresholds)
      data.frame(id_placette = d$id_placette, type = t$type, stringsAsFactors = FALSE)
    }),
    tar_target(merged, {
      p <- plot_types$type
      p[!p %in% cell_types$type] <- NA  # placettes d'un type absent de la carte
      sylvostation::merge_rare(cell_types, plots = p)
    }),
    tar_target(type_map, sylvostation::type_raster(gradient_map[[1]], cells$cell, merged$type)),
    # libelles (mission 047) : sens et unite lus dans le code (gradient_info), jamais inventes
    tar_target(type_libelles, sylvostation::type_labels(
      type_map$legend$type, thresholds,
      info = sylvostation::gradient_info(hydric_grid$methode, attr(ifn_gradients, "bioclim_axis")),
      merges = attr(merged, "merges"), gradients = cells[, grad])),
    tar_target(type_legend, sylvostation::real_type_legend(type_map$legend, type_libelles)),
    # --- stations azonales (mission 055 ; regle de Pascal du 2026-11-22, referentiels par. 43) ---
    # Alluviale et tourbeuse prennent le pas sur le type ; terrasse ou cone, foret humide et eboulis
    # annotent le type. Modeles, gradients, seuils et fusions des types zonaux inchanges : les
    # cellules azonales sont retirees du type, pas les seuils. Polygones, pas des placettes IFN.
    tar_target(zdh_sf, if (!p_azonal) NULL else sylvostation::get_zdh(
      sf::st_bbox(terra::ext(grid) + 1000, crs = sf::st_crs(2154)),
      source = src_zdh$source, path = src_zdh$path,
      cache_dir = if (hors_ligne) NULL else file.path(cache, "zdh"))),
    tar_target(azonal_masks, if (!p_azonal) NULL else
      sylvostation::azonal_layers(geol_sf, zdh_sf, gradient_map[[1]])),
    tar_target(carte_azonale, if (is.null(azonal_masks)) NULL else
      sylvostation::apply_azonal(type_map, azonal_masks, type_legend)),
    tar_target(types_finaux, if (is.null(carte_azonale)) list(raster = type_map$raster,
                                                              legend = type_legend) else
      carte_azonale[c("raster", "legend")]),
    tar_target(plot_types_final, {
      t <- sylvostation::apply_merges(plot_types$type, attr(merged, "merges"))
      t[!t %in% type_legend$type] <- NA
      data.frame(id_placette = plot_types$id_placette, type = t, stringsAsFactors = FALSE)
    }),
    # classe de chaque placette retenue de la GRECO, ecrite dans placettes_types.csv (mission 337)
    tar_target(placettes_types, sylvostation::plot_types_table(
      ifn$placettes, ifn_gradients, thresholds, plot_types, plot_types_final,
      oob = placettes_greco)),
    # parts de surface des classes H (mission 056) : en esperance des probabilites, en classe la
    # plus probable, et aux placettes IFN de la GRECO (bornes GRECO appliquees a l'Istress sans k)
    tar_target(hydric_parts, if (is.null(hydric_proba)) NULL else {
      xy <- sf::st_coordinates(ifn_gradients)     # x = est, y = nord (EPSG:2154)
      e <- terra::ext(grid)
      dans <- xy[, 1] >= e$xmin & xy[, 1] <= e$xmax & xy[, 2] >= e$ymin & xy[, 2] <= e$ymax
      sylvostation::hydric_class_shares(hydric_proba, cells$cell, thresholds$hydric,
                                        placettes_greco$hydric, ifn_gradients$hydric[dans])
    }),
    tar_target(type_table, {
      id <- types_finaux$raster
      cell_ha <- prod(terra::res(id)) / 1e4
      f <- terra::freq(id)
      out <- types_finaux$legend
      out$area_ha <- as.numeric(f[, "count"])[match(out$id, f[, "value"])] * cell_ha
      out$area_ha[is.na(out$area_ha)] <- 0
      out$part_surface <- out$area_ha / sum(out$area_ha)
      # avant le retrait des cellules azonales (mission 055) : de quoi recalculer le critere 1 %
      f0 <- terra::freq(type_map$raster)
      avant <- as.numeric(f0[, "count"])[match(out$id, f0[, "value"])] * cell_ha
      avant[is.na(avant)] <- 0
      out$area_ha_avant_retrait <- avant
      out$part_surface_avant_retrait <- avant / sum(avant)
      moy <- stats::aggregate(cells[, grad], list(type = merged$type), mean)
      out <- merge(out, moy, by = "type", sort = FALSE, all.x = TRUE)
      # fiabilite de la composante H (mission 056) : probabilite moyenne, sur les cellules du type,
      # de la classe H du type (apres fusions) ; NA sans loi de la RU ou pour la classe azonale
      if (!is.null(hydric_proba)) {
        out$fiabilite_h <- as.numeric(sylvostation::type_hydric_reliability(
          hydric_proba, cells$cell, merged$type)[out$type])
      }
      out$n_placettes <- as.integer(table(factor(plot_types_final$type, out$type)))
      out$n_placettes[out$azonal] <- NA_integer_  # classe azonale : aucune placette typee
      out[order(out$id), ]
    }),
    # --- livrables decoupes sur le polygone de l'emprise (mission 043, decision de Pascal 2026-11-30) ---
    # Les cellules hors du polygone servent au calcul (voisinage, interpolation, relief) mais sortent des
    # livrables. Mode SER (sans commune) : emprise_masque = NULL, rien n'est decoupe.
    tar_target(emprise_masque, if (is.null(p_commune_insee)) NULL else
      sylvostation::polygon_mask(grid, emprise)),
    tar_target(type_raster_sortie, sylvostation::clip_raster(types_finaux$raster, emprise_masque)),
    tar_target(gradient_sortie, sylvostation::clip_raster(gradient_map, emprise_masque)),
    # masque fourni : l'incertitude porte les couches `extrapole` et `hors_masque_apprentissage`
    # (mission 201) ; sans fichier fourni, elle est inchangee
    tar_target(uncertainty_sortie, sylvostation::clip_raster(
      if (is.null(p_forest_fichier)) uncertainty else c(uncertainty, domaine_raster), emprise_masque)),
    tar_target(forest_sortie, sylvostation::clip_raster(forest, emprise_masque)),
    tar_target(type_table_sortie, sylvostation::clip_type_table(type_table, types_finaux$raster, cells,
                                                               merged$type, grad, emprise_masque,
                                                               raster_avant = type_map$raster)),
    tar_target(type_legend_sortie,
               types_finaux$legend[types_finaux$legend$id %in% type_table_sortie$id, , drop = FALSE]),
    # surfaces azonales recomptees dans le polygone (seules les surfaces sont reprises)
    tar_target(azonal_surfaces_sortie, if (is.null(carte_azonale)) NULL else if (is.null(emprise_masque))
      carte_azonale$surfaces else sylvostation::apply_azonal(
        list(raster = sylvostation::clip_raster(type_map$raster, emprise_masque), legend = type_map$legend),
        sylvostation::clip_raster(azonal_masks, emprise_masque), type_legend)$surfaces),
    tar_target(typed_plots, plot_types_final[!is.na(plot_types_final$type), ]),
    tar_target(indicator, if (length(unique(typed_plots$type)) < 2) {
      data.frame(species = character(), type = character(), A = numeric(), B = numeric(),
                 indval = numeric(), p_value = numeric())
    } else
      sylvostation::indicator_species(
        sylvostation::ifn_flora_matrix(ifn$flore, typed_plots$id_placette),
        typed_plots$type, nperm = 99)),
    tar_target(fertility, sylvostation::real_fertility(
      sylvostation::ifn_trees(ifn$arbre),
      data.frame(plot = typed_plots$id_placette, type = typed_plots$type))),
    tar_target(key, {
      d <- sylvostation::ifn_observables(ifn$placettes)
      d$type <- typed_plots$type[match(d$id_placette, typed_plots$id_placette)]
      d <- d[!is.na(d$type), ]
      if (length(unique(d$type)) < 2) NULL else
        sylvostation::build_key(d, c("obs_pente", "obs_topo", "obs_humus"), maxdepth = 5)
    }),
    tar_target(key_lines, data.frame(ligne = c(
      character(),
      if (!is.null(key)) c(utils::capture.output(print(key)),
                           sylvostation::key_type_lines(key, type_legend)),
      if (!is.null(carte_azonale)) sylvostation::azonal_key_lines(azonal_surfaces_sortie)))),
    tar_target(key_summary, if (is.null(key)) data.frame(
      accord_ajuste = NA_real_, accord_validation_croisee = NA_real_, seuil = 0.7,
      atteint = NA, profondeur = NA_integer_,
      motif = "moins de deux types parmi les placettes : cl\u00e9 non construite") else data.frame(
      accord_ajuste = key$accuracy, accord_validation_croisee = key$accuracy_cv,
      seuil = key$min_accuracy, atteint = key$meets_target, profondeur = key$depth)),

    # --- validation ---------------------------------------------------------------------
    tar_target(val_stats, sylvostation::validation_table(
      cvs, sensibilite = cv_sensibilite, local = local_trophic$cv,
      min_blocs_par_pli = cfg$cv_min_blocs_par_pli,
      # IC du R2 par bootstrap de blocs (points Lambert-93 de chaque validation)
      donnees = train[grad_reg], donnees_local = local_trophic$data)),
    tar_target(gnss_validation, if (is.null(src$gnss)) NULL else {
      g <- sylvostation::gnss_field_gradients(sylvostation::load_gnss(src$gnss), indicateurs_noms,
                                              predictors, attr(ifn_gradients, "bioclim_axis"))
      xy <- sf::st_coordinates(g)  # x = est, y = nord
      pm <- terra::extract(gradient_map[[c("trophic", "bioclim")]], xy)
      th <- thresholds[c("trophic", "bioclim")]
      v <- sylvostation::validate_maps(
        sylvostation::discretise(pm, th)$type,
        sylvostation::discretise(sf::st_drop_geometry(g)[, c("trophic", "bioclim")], th)$type)
      data.frame(n = v$n, kappa = v$kappa, accord_exact = v$accord_exact,
                 accord_une_classe = v$accord_une_classe,
                 axes = "trophique et bioclimatique (hydrique : \u00e9chelles non raccord\u00e9es)")
    }),

    # --- sorties ------------------------------------------------------------------------
    tar_target(evidence, sylvostation::evidence_table_real(list(
      offline = hors_ligne, ser_code = cfg$ser_code, resolution_m = cfg$resolution_m, n_tiles = nrow(tiles),
      n_ifn = nrow(ifn$placettes), greco = greco, n_dep = length(cfg$bdcharm_departements),
      mrvbf = !"mrvbf" %in% sylvostation::empty_layers(terrain), hydro_n = nrow(hydro),
      empty_layers = sylvostation::empty_layers(terrain),
      methode_hydrique = attr(ifn_gradients, "methode_hydrique"),
      n_gbif = if (is.null(anchors)) NA else nrow(anchors), soils = !is.null(soils),
      forest_mask = !is.null(forest),
      forest_fichier = if (is.null(p_forest_fichier)) NULL else basename(p_forest_fichier),
      forest_couche = p_forest_couche,
      n_cells = if (is.null(emprise_masque)) nrow(cells) else
        sum(!is.na(terra::values(emprise_masque, mat = FALSE)[cells$cell])),
      n_foret = if (is.null(forest)) NA else sum(terra::values(forest_sortie[["foret"]], mat = FALSE) > 0, na.rm = TRUE),
      n_foret_boite = if (is.null(forest)) NA else sum(terra::values(forest[["foret"]], mat = FALSE) > 0, na.rm = TRUE),
      # deux masques (mission 201) : cellules du polygone hors du masque d'apprentissage, extrapolees
      n_hors_apprentissage = {
        dp <- if (is.null(emprise_masque)) rep(TRUE, nrow(cells)) else
          !is.na(terra::values(emprise_masque, mat = FALSE)[cells$cell])
        sum(dp & domaine_cellules$hors_masque_apprentissage)
      },
      n_extrapolees = {
        dp <- if (is.null(emprise_masque)) rep(TRUE, nrow(cells)) else
          !is.na(terra::values(emprise_masque, mat = FALSE)[cells$cell])
        sum(dp & domaine_cellules$extrapole)
      },
      n_apprentissage = nrow(cells_apprentissage),
      # cellules au MHC > 5 m hors du masque d'application : ecartees des seuils (decision de Pascal, 2026-12-07)
      n_mhc_hors_masque = if (is.null(forest_apprentissage) || is.null(p_forest_fichier)) NULL else
        sum(!is.na(terra::values(forest_apprentissage[["foret"]], mat = FALSE)) &
              is.na(terra::values(forest[["foret"]], mat = FALSE))),
      n_cells_boite = nrow(cells), contrat_ecrit = !is.null(contrat_station$contrat), contrat_raison = contrat_station$raison, decoupe_polygone = !is.null(emprise_masque),
      n_types = sum(!type_legend_sortie$azonal),
      azonal = !is.null(carte_azonale), zdh_hors_couverture = isTRUE(attr(zdh_sf, "hors_couverture")),
      azonal_resume = if (is.null(carte_azonale)) NULL else paste(sprintf(
        "%s : %s ha sous for\u00eat", azonal_surfaces_sortie$code,
        format(round(azonal_surfaces_sortie$surface_appliquee_ha, 1), decimal.mark = ",", trim = TRUE)),
        collapse = " ; "),
      key = !is.null(key), gnss = !is.null(gnss_validation), reference = !is.null(src$reference),
      taxref_version = cfg$taxref_version,
      safran_annees = paste(range(as.integer(substr(safran$DATE, 1, 4))), collapse = "-"),
      methode_hydrique_carte = hydric_grid$methode, k_methode = solar_k$methode,
      etp_carte = cfg$etp_carte,                        # mission 054
      hydrique_classe = hydric_grid$mode,               # mission 056 : mode reellement applique
      hydrique_classe_demandee = cfg$hydrique_classe,
      hydrique_k = if (is.null(ru_loi)) NA else ru_loi$k,
      ru_loi_couverture = if (is.null(ru_loi)) NA else ru_loi$couverture,
      ru_carte = if (is.null(ru_map)) "maille" else "apprise",  # RU reellement utilisee (mission 049)
      interp_noeuds = hydric_grid$param$interp_noeuds,
      interp_bord = if (is.null(emprise_masque)) hydric_grid$param$interp_bord else
        sum(!is.na(terra::values(emprise_masque, mat = FALSE)[hydric_grid$param$interp_bord_cellules])),
      interp_bord_foret = if (is.null(forest)) NULL else
        sum(!is.na(terra::values(forest_sortie[["foret"]], mat = FALSE)[hydric_grid$param$interp_bord_cellules]), na.rm = TRUE),
      departements = cfg$bdcharm_departements, dem_marge_m = p_dem_marge,
      node_res = hydric_grid$param$node_res,
      ru_origine = paste(sprintf("%s : %s mm, %s", ru_mailles$maille, round(ru_mailles$ru_mm),
                                 ru_mailles$origine), collapse = " ; "),
      n_controle = if (NROW(hydric_grid$ecart)) sum(hydric_grid$ecart$n_controle) else NA,
      ecart_moyen_abs = if (NROW(hydric_grid$ecart)) {
        stats::weighted.mean(hydric_grid$ecart$ecart_moyen_abs, hydric_grid$ecart$n_controle)
      } else NA,
      ecart_max_abs = if (NROW(hydric_grid$ecart)) max(hydric_grid$ecart$ecart_max_abs) else NA))),
    # contrat station-gradients-v1 (mission 311, ADR 0007) : valeurs lues dans ce pipeline ;
    # NULL (avertissement) si l'une manque : jamais inventee. Accord de cle = validation
    # croisee de la cle (0,7 = key$min_accuracy) ; part extrapolee (choix prudent, mission 311) = cellules du polygone
    # hors du masque d'apprentissage OU avec un gradient hors de l'etendue apprise / cellules du polygone ; masque = fichier fourni,
    # sinon couche `foret` du masque d'application.
    tar_target(contrat_station, {
      masque <- if (!is.null(p_forest_fichier)) p_forest_fichier else
        if (is.null(forest)) NULL else forest[["foret"]]
      dp <- if (is.null(emprise_masque)) rep(TRUE, nrow(cells)) else
        !is.na(terra::values(emprise_masque, mat = FALSE)[cells$cell])
      c_ <- list(masque = masque,
                 accord_cle = if (is.null(key)) NA_real_ else key$accuracy_cv,
                 critere = if (is.null(key)) NA_real_ else key$min_accuracy,
                 part_extrapolee = sum(dp & (domaine_cellules$extrapole | domaine_cellules$hors_masque_apprentissage)) / sum(dp),
                 axe_bioclim = attr(ifn_gradients, "bioclim_axis"),
                 methode_hydrique = hydric_grid$methode)
      manque <- c(masque = is.null(c_$masque), "cl\u00e9 (accord ou crit\u00e8re)" = anyNA(c(c_$accord_cle, c_$critere)),
                  "part extrapol\u00e9e" = anyNA(c_$part_extrapolee), "axe bioclim" = is.null(c_$axe_bioclim),
                  "m\u00e9thode hydrique" = is.null(c_$methode_hydrique))
      # jamais une erreur : un long calcul ne casse pas ; la raison va dans l'etat de preuve
      if (any(manque)) list(contrat = NULL, raison = paste("valeur absente du pipeline :",
                                                          paste(names(manque)[manque], collapse = ", "))) else
        list(contrat = c_, raison = NULL)
    }),
    tar_target(outputs, {
      tabs <- list(types = type_table_sortie, seuils_types = sylvostation::thresholds_table(thresholds),
                   placettes_types = placettes_types,
                   especes_indicatrices = indicator, fertilite = fertility,
                   cle_terrain = key_lines, cle_resume = key_summary,
                   validation_stats = val_stats,
                   fusions_types = attr(merged, "merges"),
                   taxons_non_apparies = attr(indicateurs, "non_apparies"),
                   geologie_dominante = terra::freq(sylvostation::clip_raster(geol_dom, emprise_masque)),
                   effectifs_calibration = calibration_effectifs,
                   encodage_lithologie = trophic_enc$encoding,
                   encodage_formations = trophic_enc$encoding_formation,
                   formations_non_classees = attr(litho_placettes, "formations_non_classees"))
      # controle par essence et sensibilite (mission 037) : a part, jamais la carte
      # chaque table est publiee si son resultat existe (un NULL est deja signale par un avertissement)
      tabs <- c(tabs, sylvostation::essence_tables(controle_essence, cv_essence))
      if (!is.null(controle_bdforet)) tabs$controle_bdforet_classes <- controle_bdforet
      # comparaison local / regional (ancrages GBIF) : quelle carte trophique est publiee, et pourquoi
      if (!is.null(comparaison_locale)) {
        tabs$comparaison_trophique_locale <- comparaison_locale$resume
        if (NROW(comparaison_locale$par_pli)) {
          tabs$comparaison_trophique_locale_par_pli <- comparaison_locale$par_pli
        }
      }
      if (!is.null(gnss_validation)) tabs$validation_gnss <- gnss_validation
      # stations azonales (mission 055) : surfaces par famille et annotations
      if (!is.null(carte_azonale)) {
        tabs$azonal_surfaces <- azonal_surfaces_sortie
        tabs$annotations_azonales <- sylvostation::azonal_annotations_table(azonal_surfaces_sortie)
      }
      if (!is.null(comparison_table)) {
        tabs$comparaison_gradients <- comparison_table
      }
      # carte hydrique (mission 021) : ecart table / calcul direct, RU par maille
      if (NROW(hydric_grid$ecart)) tabs$hydrique_ecart_table <- hydric_grid$ecart
      # parametres reellement appliques a la carte (mission 058), lus par le rapport
      pr_h <- attr(hydric_grid$r, "parametres")
      tabs$hydrique_parametres <- data.frame(
        dt_cellule = isTRUE(pr_h$dt_cellule), interp_noeuds = if (is.null(pr_h$interp_noeuds)) "aucune" else pr_h$interp_noeuds)
      tabs$hydrique_mailles <- if (is.null(hydric_grid$mailles)) ru_mailles else
        merge(ru_mailles, hydric_grid$mailles, by = "maille", all.x = TRUE)
      # B1 (mission 043) : n_cellules compte la BOITE DE CALCUL ; n_cellules_polygone compte le polygone
      if ("n_cellules" %in% names(tabs$hydrique_mailles)) {
        names(tabs$hydrique_mailles)[names(tabs$hydrique_mailles) == "n_cellules"] <- "n_cellules_boite_calcul"
        tabs$hydrique_mailles$n_cellules_polygone <- if (is.null(emprise_masque)) NA_integer_ else
          sylvostation::mesh_cell_counts(hydric_grid$r[["is_topo"]], emprise_masque, tabs$hydrique_mailles$maille)
      }
      # mission 039 : variables des modeles regionaux (climat du trophique : trophique_climat),
      # temperature corrigee, RU apprise, RU SoilGrids (diagnostic), bilan lateral
      tabs$variables_modeles <- data.frame(
        gradient = names(vars_modele),
        variables = vapply(vars_modele, paste, "", collapse = ", "),
        climat = c(trophic = cfg$trophique_climat, hydric = cfg$climat_temperature)[names(vars_modele)])
      if (!is.null(t_lapse)) tabs$temperature_gradient <- data.frame(
        gradient_100m = t_lapse$gradient_100m, erreur_type_100m = t_lapse$erreur_type_100m,
        r2 = t_lapse$r2, sigma = t_lapse$sigma, n_mailles = t_lapse$n, formule = t_lapse$formule,
        repere = "-0,55 degC/100 m (Rolland 2003, a verifier)")
      if (!is.null(t_validation)) tabs$temperature_validation <- t_validation
      if (!is.null(ru_cv)) tabs$ru_apprise_validation <- do.call(rbind, lapply(names(ru_cv), function(n) {
        cv <- ru_cv[[n]]
        if (is.null(cv)) return(NULL)
        data.frame(validation = n, bloc_m = cv$block_size, r2 = cv$global[["r2"]],
                   rmse = cv$global[["rmse"]], n = length(cv$plis),
                   variables = paste(ru_learn$vars, collapse = ", "))
      }))
      if (!is.null(ru_sg_diagnostic)) tabs$ru_soilgrids_diagnostic <- ru_sg_diagnostic
      # classe hydrique probabiliste (mission 056) : loi de la RU, calage, parts de surface
      if (!is.null(ru_loi)) {
        tabs$hydrique_loi_ru <- data.frame(niveau = ru_loi$probs, decalage_mm = ru_loi$decalages,
                                           plancher_mm = hydric_grid$loi$plancher)
        tabs$hydrique_loi_calage <- data.frame(
          ru_loi$calage, niveau_intervalle = ru_loi$niveau,
          largeur_moyenne_mm = ru_loi$largeur_moyenne_mm, ecart_type_residus_mm = ru_loi$ecart_type_mm,
          statut = ru_loi$statut)
      }
      if (!is.null(hydric_parts)) tabs$hydrique_parts <- hydric_parts
      if (!is.null(lateral)) tabs$bilan_lateral_parts <- data.frame(
        classe = names(lateral$parts), part = as.numeric(lateral$parts),
        statut = "carte de contr\u00f4le, coefficients \u00e0 v\u00e9rifier")
      w <- sylvostation::write_outputs(
        out_dir = cfg$out_dir, ser_code = cfg$ser_code,
        types = type_raster_sortie, type_legend = type_legend_sortie,
        gradients = gradient_sortie, uncertainty = uncertainty_sortie,
        tables = tabs, evidence = evidence, synthetic = FALSE,
        contrat = contrat_station$contrat)
      # table attributaire jointe aux polygones (EPSG:2154), sans couche sans geometrie
      sylvostation::write_types_gpkg_real(w$fichier[basename(w$fichier) == "types.gpkg"], type_table_sortie)
      # annotations azonales : couche `annotations` du GeoPackage et GeoTIFF des codes (mission 055),
      # decoupees comme les autres livrables
      annotation <- if (!is.null(carte_azonale))
        sylvostation::clip_raster(carte_azonale$annotation, emprise_masque)
      if (!is.null(annotation)) {
        sylvostation::write_azonal_annotations(w$fichier[basename(w$fichier) == "types.gpkg"],
                                               annotation)
      }
      wa <- sylvostation::write_layers(list(types_annotations = annotation),
        cfg$out_dir, cfg$ser_code, synthetic = FALSE)
      # couches de la carte hydrique (Istress de la pente et du plat, k_sv, RU de la maille)
      wh <- sylvostation::write_hydric_grid(hydric_grid$r, cfg$out_dir, cfg$ser_code,
                                            forest = forest_sortie, synthetic = FALSE)
      wl <- sylvostation::write_layers(list(
        temperature_corrigee = sylvostation::clip_raster(t_corr_grid, emprise_masque),
        ru_apprise = sylvostation::clip_raster(ru_map, emprise_masque),
        types_proba_hydrique = if (!is.null(hydric_proba)) {
          r <- hydric_proba
          if (!is.null(forest)) r <- terra::mask(r, forest[["foret"]])
          sylvostation::clip_raster(r, emprise_masque)
        },
        bilan_lateral = if (!is.null(lateral)) sylvostation::clip_raster(lateral$r, emprise_masque)),
        cfg$out_dir, cfg$ser_code, synthetic = FALSE)
      # contour des mailles SAFRAN de 8 km (EPSG:2154), lu par le rapport
      f_sm <- sylvostation::write_safran_mailles(safran_mailles, cfg$out_dir, cfg$ser_code)
      c(w$fichier, wh$fichier, wl$fichier, wa$fichier, f_sm)
    }, format = "file"),
    # comparaison a la reference : seulement si reference_path est fourni
    tar_target(comparison_table, if (is.null(src$reference)) NULL else {
      cmp <- sylvostation::compare_gradients(gradient_map,
                                             sylvostation::load_reference(src$reference), res = res_comparaison)
      cmp$correlation
    })
  )
}

# Rapport Quarto : seulement si le CLI Quarto est disponible. HTML toujours ; PDF (mission
# 022) en plus si un moteur LaTeX est disponible, sinon HTML seul avec un avertissement.
if (requireNamespace("quarto", quietly = TRUE) && !is.null(quarto::quarto_path())) {
  pipeline <- c(pipeline, list(
    # Modele du rapport (mission 051) : suivi comme fichiers par `targets`, pour que `rapport`
    # soit recalcule quand rapport.qmd ou rendre_rapport.R change (system.file() n'est pas suivi).
    tar_target(rapport_modele_fichiers, fichiers_modele_rapport(), format = "file"),
    tar_target(rapport, {
      outputs  # dependance : les fichiers doivent exister
      if (!isTRUE(cfg$demo)) c(controle_sols, ph_azote_sorties)  # lus par le rapport
      rapport_modele_fichiers  # dependance : le modele et le script de rendu
      rendu <- new.env()
      sys.source(system.file("rapport", "rendre_rapport.R", package = "sylvostation"), rendu)
      rendu$rendre_rapport(
        dossier = file.path(cfg$out_dir, cfg$ser_code),
        prefixe = if (isTRUE(cfg$demo)) "synth_" else "",
        ser_code = cfg$ser_code, hors_ligne = isTRUE(cfg$offline),
        modele = rapport_modele())
    }, format = "file")
  ))
}

pipeline
