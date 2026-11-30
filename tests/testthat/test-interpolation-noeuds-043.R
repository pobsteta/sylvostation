# Mission 043 : interpolation bilineaire de l'Istress du plat entre les noeuds, et MNT elargi.
# Aucun telechargement : extrait SAFRAN de inst/extdata, grille synthetique en memoire.

cas_interp_043 <- function() {
  s <- read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv", package = "sylvostation"))
  cen <- function(lx, ly) { p <- sf::st_as_sf(data.frame(x = lx * 100, y = ly * 100), coords = c("x", "y"), crs = 27572)
    unname(sf::st_coordinates(sf::st_transform(p, 2154))[1, ]) }
  a <- cen(9640, 23610); b <- cen(9720, 23610)
  y0 <- round((a[2] + b[2]) / 2); x0 <- round(a[1]) - 250
  k <- terra::rast(xmin = x0, xmax = x0 + 8000, ymin = y0 - 250, ymax = y0 + 250, resolution = 500,
                   crs = "EPSG:2154", nlyrs = 12)
  kv <- 1 + 0.1 * ((seq_len(16) %% 3) - 1)             # k varie d'une cellule a l'autre
  terra::values(k) <- matrix(rep(kv, 12), ncol = 12)
  names(k) <- sprintf("k_%02d", 1:12)
  list(k = k, ru = data.frame(maille = c("9640_23610", "9720_23610"), ru_mm = 80), s = s)
}

test_that("interp_noeuds = 'aucune' : identique a l'ancien comportement (valeurs figees de origin/main)", {
  z <- cas_interp_043()
  h <- hydric_stress_grid(z$k, z$ru, z$s, n_controle = 0, node_res = 1500, interp_noeuds = "aucune")
  ref <- readRDS(test_path("fixtures", "hydrique_noeuds_aucune.rds"))   # produit par le code d'avant 043
  # tolérance 1e-6 : la fixture vient d'une autre plateforme (PROJ/GDAL), écart observé 1e-7 relatif
  expect_equal(terra::values(h)[, colnames(ref)], ref, tolerance = 1e-6)
  expect_identical(attr(h, "parametres")$interp_noeuds, "aucune")
})

test_that("interp_noeuds = 'bilineaire' : rampe continue de l'Istress du plat, sans saut aux limites de noeud", {
  z <- cas_interp_043()
  ha <- hydric_stress_grid(z$k, z$ru, z$s, n_controle = 0, node_res = 1500, interp_noeuds = "aucune")
  hb <- hydric_stress_grid(z$k, z$ru, z$s, n_controle = 0, node_res = 1500)   # defaut : bilineaire
  expect_identical(attr(hb, "parametres")$interp_noeuds, "bilineaire")
  pa <- terra::values(ha)[, "is_plat"]; pb <- terra::values(hb)[, "is_plat"]
  # avant : 6 valeurs distinctes (6 noeuds), des marches ; apres : une valeur par cellule, sauf aux
  # deux bouts ou la valeur du noeud le plus proche est reprise
  expect_equal(length(unique(round(pa, 8))), 6L)
  expect_gte(length(unique(round(pb, 8))), 12L)
  # croissante comme le climat entre les deux mailles : pas de retour en arriere
  expect_true(all(diff(pb) >= -1e-9))
  # saut entre cellules voisines de part et d'autre d'une limite de noeud (3-4, 6-7, ...) : bien plus
  # petit qu'avant
  lim <- c(3, 6, 9, 12, 15)
  expect_lt(max(abs(diff(pb))[lim]), 0.6 * min(abs(diff(pa))[lim]))
})

test_that("interp_noeuds : au centre d'un noeud la valeur est celle du noeud ; l'effet de k propre a la cellule est garde", {
  z <- cas_interp_043()
  ha <- terra::values(hydric_stress_grid(z$k, z$ru, z$s, n_controle = 0, node_res = 1500, interp_noeuds = "aucune"))
  hb <- terra::values(hydric_stress_grid(z$k, z$ru, z$s, n_controle = 0, node_res = 1500))
  centres <- c(2, 5, 8, 11, 14)          # cellule du milieu de chaque noeud de 3 cellules (x = 750 m du bord)
  expect_equal(hb[centres, "is_plat"], ha[centres, "is_plat"], tolerance = 1e-9)
  # effet de k (is_topo - is_plat) garde cellule par cellule
  expect_equal(hb[, "is_topo"] - hb[, "is_plat"], ha[, "is_topo"] - ha[, "is_plat"], tolerance = 1e-9)
  # le nombre de jours de stress reste un nombre non negatif
  expect_true(all(hb[, "nj_topo"] >= 0, na.rm = TRUE))
})

test_that("interp_noeuds : au bord, le poids d'un coin sans noeud voisin est reparti (poids renormalises), compte rendu", {
  z <- cas_interp_043()
  ha <- terra::values(hydric_stress_grid(z$k, z$ru, z$s, n_controle = 0, node_res = 1500, interp_noeuds = "aucune"))
  h <- hydric_stress_grid(z$k, z$ru, z$s, n_controle = 0, node_res = 1500)
  hb <- terra::values(h)
  # la 1re cellule (x = 250 m) est avant le centre du 1er noeud (750 m) : extrapolation = valeur du noeud
  expect_equal(hb[1, "is_plat"], ha[1, "is_plat"], tolerance = 1e-9)
  expect_equal(hb[16, "is_plat"], ha[16, "is_plat"], tolerance = 1e-9)    # idem a l'autre bout
  expect_gt(attr(h, "parametres")$interp_bord, 0)                       # dit combien de cellules
})

test_that("interp_noeuds ne change ni les points ni l'interpolation 'proche'", {
  z <- cas_interp_043()
  p1 <- hydric_stress_grid(z$k, z$ru, z$s, n_controle = 0, interpolation = "proche")
  p2 <- hydric_stress_grid(z$k, z$ru, z$s, n_controle = 0, interpolation = "proche", interp_noeuds = "aucune")
  expect_equal(terra::values(p1), terra::values(p2))
  expect_error(hydric_stress_grid(z$k, z$ru, z$s, interp_noeuds = "cubique"), "arg")
})

test_that("MNT elargi : une cellule au bord de l'emprise a un k fini, pas avec le MNT de l'emprise seule", {
  skip_if(!nzchar(Sys.which("grass")), "GRASS absent")
  set.seed(7)
  # MNT de 5 m sur 1 200 m, relief doux ; grille de 20 m sur le carre central de 400 m
  d <- terra::rast(xmin = 1000000, xmax = 1001200, ymin = 6800000, ymax = 6801200, resolution = 5,
                   crs = "EPSG:2154")
  xy <- terra::xyFromCell(d, seq_len(terra::ncell(d)))
  terra::values(d) <- 300 + 0.15 * (xy[, 1] - 1e6) + 20 * sin((xy[, 2] - 6.8e6) / 150)
  g <- build_grid(c(xmin = 1000400, ymin = 6800400, xmax = 1000800, ymax = 6800800), 20)
  large <- real_dem_margin(d, g, 100)
  expect_gt(terra::ncell(large), terra::ncell(g))                          # plus large que la grille
  expect_equal(terra::res(large), terra::res(g))
  expect_lt(abs(((terra::xmin(g) - terra::xmin(large)) / 20) %% 1), 1e-8)    # aligne sur la grille
  petit <- suppressWarnings(solar_factor(real_dem_margin(d, g, 0), nprocs = 1))
  petit <- terra::crop(petit, terra::ext(g))
  k <- real_solar_factor(large, g, nprocs = 1)
  expect_equal(as.vector(terra::ext(k)), as.vector(terra::ext(g)))
  bord <- c(1, terra::ncol(g)); coin <- terra::cellFromRowCol(g, 1, 1)
  expect_true(is.na(terra::values(petit[[6]])[coin]))                      # sans marge : NA au coin
  expect_true(is.finite(terra::values(k[[6]])[coin]))                      # avec marge : fini
  expect_false(anyNA(terra::values(k[[6]])))                               # et sur tout le pourtour
  expect_identical(attr(k, "methode"), "r.sun")
  # le MNT sans marge suffisante reste borne par la couverture du MNT
  expect_lte(terra::xmax(real_dem_margin(d, g, 1e5)), terra::xmax(d))
  expect_error(real_dem_margin(d, g, -1), "marge")
})

test_that("interp_noeuds : grille 2D avec un noeud vide et une colonne de bord, pas de saut aux limites de noeud", {
  z <- cas_interp_043()
  s <- z$s
  cen <- function(lx, ly) {
    p <- sf::st_as_sf(data.frame(x = lx * 100, y = ly * 100), coords = c("x", "y"), crs = 27572)
    unname(sf::st_coordinates(sf::st_transform(p, 2154))[1, ])
  }
  a <- cen(9640, 23610)
  x0 <- round(a[1]) + 1000; y0 <- round(a[2]) - 1500
  k <- terra::rast(xmin = x0, xmax = x0 + 6000, ymin = y0, ymax = y0 + 3000, resolution = 250,
                   crs = "EPSG:2154", nlyrs = 12)
  terra::values(k) <- 1
  names(k) <- sprintf("k_%02d", 1:12)
  xy <- terra::xyFromCell(k, seq_len(terra::ncell(k)))
  # noeud (colonne 2, ligne du haut) sans cellule valide : un noeud voisin manquant au milieu du reseau
  vide <- xy[, 1] > x0 + 2000 & xy[, 1] < x0 + 3000 & xy[, 2] > y0 + 2000
  v <- terra::values(k); v[vide, ] <- NA; terra::values(k) <- v
  ru <- data.frame(maille = c("9640_23610", "9720_23610", "9640_23530", "9720_23530", "9640_23690", "9720_23690"),
                   ru_mm = 80)
  hb <- hydric_stress_grid(k, ru, s, n_controle = 0, node_res = 1000)
  ha <- hydric_stress_grid(k, ru, s, n_controle = 0, node_res = 1000, interp_noeuds = "aucune")
  expect_gt(attr(hb, "parametres")$interp_bord, 0)
  Pb <- terra::as.matrix(hb[["is_plat"]], wide = TRUE); Pa <- terra::as.matrix(ha[["is_plat"]], wide = TRUE)
  dxb <- abs(Pb[, -1] - Pb[, -ncol(Pb)]); dyb <- abs(Pb[-1, ] - Pb[-nrow(Pb), ])
  dxa <- abs(Pa[, -1] - Pa[, -ncol(Pa)]); dya <- abs(Pa[-1, ] - Pa[-nrow(Pa), ])
  # limites de noeud : colonnes 4, 8, 12, 16, 20 (1 000 m = 4 cellules) et lignes 4, 8 (hauteur 3 000 m, 12 cellules)
  lim_x <- c(4, 8, 12, 16, 20); lim_y <- c(4, 8)
  # sans interpolation : marches de plusieurs unites ; avec : au plus un tiers de la plus grande marche
  expect_gt(max(dxa, na.rm = TRUE), 3)
  expect_lt(max(dxb[, lim_x], na.rm = TRUE), 0.35 * max(dxa, na.rm = TRUE))
  expect_lt(max(dyb[lim_y, ], na.rm = TRUE), 0.35 * max(dya, na.rm = TRUE))
  # et pas plus grand que le plus grand pas ordinaire de la meme carte
  expect_lt(max(dxb[, lim_x], na.rm = TRUE), 1.2 * max(dxb[, -lim_x], na.rm = TRUE))
  # aucune valeur manquante la ou la carte aucune en a une valeur
  expect_identical(is.na(Pb), is.na(Pa))
})
