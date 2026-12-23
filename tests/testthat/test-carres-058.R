# Mission 058 : plus de marche de 1 km dans la carte hydrique (dt_cellule).
# Extrait reel de 12 mailles SAFRAN (Licence Ouverte 2.0) ; relief fabrique en memoire
# (synthetic = TRUE : jamais presente comme un resultat sur donnees reelles).

grille_058 <- function(uniforme = TRUE) {
  s <- read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv",
                               package = "sylvostation"))
  m <- sylvostation:::.mailles_safran(s)
  p <- sf::st_as_sf(data.frame(x = 9640 * 100, y = 23690 * 100), coords = c("x", "y"),
                    crs = 27572)
  c0 <- unname(sf::st_coordinates(sf::st_transform(p, 2154))[1, ])   # x = est, y = nord
  # deux noeuds de 1 km cote a cote (est-ouest), cellules de 100 m
  k <- terra::rast(xmin = c0[1] - 1000, xmax = c0[1] + 1000, ymin = c0[2] - 300,
                   ymax = c0[2] + 300, resolution = 100, crs = "EPSG:2154", nlyrs = 12, vals = 1)
  names(k) <- sprintf("k_%02d", 1:12)
  # meteo uniforme : la serie d'une maille recopiee sur toutes les mailles (la serie des deux
  # noeuds est alors identique : seul l'effet de l'altitude est teste)
  if (uniforme) {
    un <- s[paste(s$LAMBX, s$LAMBY) == paste(9640, 23690), ]
    s <- do.call(rbind, lapply(seq_len(nrow(m)), function(i) {
      d <- un
      d$LAMBX <- m$LAMBX[i]
      d$LAMBY <- m$LAMBY[i]
      d
    }))
  }
  s$synthetic <- TRUE
  list(s = s, k = k, ru = data.frame(maille = "9640_23690", ru_mm = 80),
       am = data.frame(maille = m$maille, z_moy = 400), synthetic = TRUE)
}

# altitude fabriquee : rampe de 400 a 800 m d'ouest en est (x = est), continue
rampe_058 <- function(k, z0 = 400, z1 = 800) {
  x <- terra::xFromCell(k, seq_len(terra::ncell(k)))
  a <- k[[1]]
  terra::values(a) <- z0 + (z1 - z0) * (x - min(x)) / (max(x) - min(x))
  a
}

# rapport de l'ecart entre voisines de part et d'autre de la limite des deux noeuds
# (colonnes 10 | 11) a l'ecart median des voisines a l'interieur des noeuds
rapport_marche <- function(r, couche = "is_topo") {
  m <- matrix(terra::values(r[[couche]], mat = FALSE), nrow = terra::nrow(r), byrow = TRUE)
  d <- abs(m[, -1] - m[, -ncol(m)])                      # colonne j : entre j et j + 1
  mean(d[, 10]) / mean(d[, -10])
}

test_that("dt_cellule : la marche artificielle au bord d'un noeud disparait (rapport divise)", {
  skip_if_not_installed("biljouR")
  g <- grille_058()
  alt <- rampe_058(g$k)
  args <- list(g$k, g$ru, g$s, altitude = alt, n_controle = 0, t_lapse = -0.0055,
               alt_mailles = g$am, node_res = 1000, interp_noeuds = "aucune")
  h0 <- do.call(hydric_stress_grid, args)
  h1 <- do.call(hydric_stress_grid, c(args, list(dt_cellule = TRUE)))
  r0 <- rapport_marche(h0)
  r1 <- rapport_marche(h1)
  expect_gt(r0, 5)                  # avant : la marche domine les ecarts entre voisines
  expect_lt(r1, 1.5)                # apres : la limite n'est plus reperable
  expect_lt(r1, r0 / 5)
  # le gradient continu et le plat suivent
  expect_lt(rapport_marche(h1, "is_plat"), 1.5)
  expect_true(attr(h1, "parametres")$dt_cellule)
  expect_false(attr(h0, "parametres")$dt_cellule)
  # les cellules de plus haute altitude sont plus fraiches donc moins stressees
  v <- terra::values(h1[["is_topo"]], mat = FALSE)
  x <- terra::xFromCell(h1, seq_len(terra::ncell(h1)))
  expect_lt(mean(v[x > mean(x)]), mean(v[x < mean(x)]))
})

test_that("dt_cellule : relief plat, meteo uniforme : le resultat ne change pas", {
  skip_if_not_installed("biljouR")
  g <- grille_058()
  alt <- g$k[[1]] * 0 + 650
  args <- list(g$k, g$ru, g$s, altitude = alt, n_controle = 0, t_lapse = -0.0055,
               alt_mailles = g$am, ru_decalages = c(-20, 0, 20))
  h0 <- do.call(hydric_stress_grid, args)
  h1 <- do.call(hydric_stress_grid, c(args, list(dt_cellule = TRUE)))
  expect_equal(terra::values(h1), terra::values(h0))
  expect_equal(terra::values(attr(h1, "grad_quantiles")), terra::values(attr(h0, "grad_quantiles")))
})

test_that("dt_cellule : le calcul direct d'une cellule de controle prend sa propre temperature", {
  skip_if_not_installed("biljouR")
  g <- grille_058()
  alt <- rampe_058(g$k)
  h <- hydric_stress_grid(g$k, g$ru, g$s, altitude = alt, n_controle = 30, t_lapse = -0.0055,
                          alt_mailles = g$am, node_res = 1000, dt_cellule = TRUE)
  # table corrigee et calcul direct (T de la cellule) : ecart relatif de quelques %
  expect_lt(attr(h, "ecart")$ecart_relatif, 0.05)
  h0 <- hydric_stress_grid(g$k, g$ru, g$s, altitude = alt, n_controle = 30, t_lapse = -0.0055,
                           alt_mailles = g$am, node_res = 1000)
  # sans correction par cellule, le controle (T du noeud) est celui de la methode d'avant
  expect_lt(attr(h0, "ecart")$ecart_relatif, 0.05)
})

test_that("dt_cellule : arguments refuses", {
  g <- grille_058()
  expect_error(hydric_stress_grid(g$k, g$ru, g$s, dt_cellule = TRUE), "t_lapse")
  expect_error(hydric_stress_grid(g$k, g$ru, g$s, altitude = g$k[[1]] * 0 + 500, t_lapse = 0,
                                  alt_mailles = g$am, dt_cellule = TRUE), "non nul")
  expect_error(hydric_stress_grid(g$k, g$ru, g$s, altitude = g$k[[1]] * 0 + 500, t_lapse = -0.0055,
                                  alt_mailles = g$am, dt_cellule = TRUE, n_k_dt = 1), "n_k_dt")
})

test_that("interp_noeuds : meteo non uniforme, la marche de la meteo du noeud disparait aussi", {
  skip_if_not_installed("biljouR")
  g <- grille_058(uniforme = FALSE)      # les 12 mailles reelles : series differentes
  alt <- rampe_058(g$k)
  args <- list(g$k, g$ru, g$s, altitude = alt, n_controle = 0, t_lapse = -0.0055,
               alt_mailles = g$am, node_res = 1000, dt_cellule = TRUE)
  h1 <- do.call(hydric_stress_grid, c(args, list(interp_noeuds = "aucune")))
  h2 <- do.call(hydric_stress_grid, c(args, list(interp_noeuds = TRUE)))
  expect_gt(rapport_marche(h1), 2)       # la meteo du noeud laisse une marche
  expect_lt(rapport_marche(h2), 1.5)     # interpolee entre noeuds : plus de marche
  expect_identical(attr(h2, "parametres")$interp_noeuds, "tables")
  # un point connu (centre de la grille, x = est, y = nord, Lambert-93) tombe dans la grille
  xy <- cbind(mean(c(terra::xmin(g$k), terra::xmax(g$k))), mean(c(terra::ymin(g$k), terra::ymax(g$k))))
  v <- terra::extract(h2[["is_topo"]], xy)[, 1]
  expect_true(is.finite(v) && v > 0)
})

test_that("interp_noeuds : relief plat et meteo uniforme, ou un seul noeud : le resultat ne change pas", {
  skip_if_not_installed("biljouR")
  g <- grille_058()
  alt <- g$k[[1]] * 0 + 650
  args <- list(g$k, g$ru, g$s, altitude = alt, n_controle = 0, t_lapse = -0.0055,
               alt_mailles = g$am, ru_decalages = c(-20, 0, 20), dt_cellule = TRUE)
  h0 <- do.call(hydric_stress_grid, args)
  h1 <- do.call(hydric_stress_grid, c(args, list(interp_noeuds = TRUE)))
  expect_equal(terra::values(h1), terra::values(h0), tolerance = 1e-6)
  expect_equal(terra::values(attr(h1, "grad_quantiles")), terra::values(attr(h0, "grad_quantiles")),
               tolerance = 1e-6)
  # un seul noeud (node_res plus grand que la grille) : aucune difference non plus
  a2 <- args
  a2$node_res <- 5000
  expect_equal(terra::values(do.call(hydric_stress_grid, c(a2, list(interp_noeuds = TRUE)))),
               terra::values(do.call(hydric_stress_grid, a2)), tolerance = 1e-6)
})

test_that("interp_noeuds : le calcul direct d'une cellule de controle reste proche de la table", {
  skip_if_not_installed("biljouR")
  g <- grille_058(uniforme = FALSE)
  h <- hydric_stress_grid(g$k, g$ru, g$s, altitude = rampe_058(g$k), n_controle = 30,
                          t_lapse = -0.0055, alt_mailles = g$am, node_res = 1000,
                          dt_cellule = TRUE, interp_noeuds = TRUE)
  expect_lt(attr(h, "ecart")$ecart_relatif, 0.05)
})

test_that("interp_noeuds : arguments refuses", {
  g <- grille_058()
  expect_error(hydric_stress_grid(g$k, g$ru, g$s, interpolation = "proche", interp_noeuds = TRUE),
               "interp_noeuds")
  pts <- sf::st_as_sf(data.frame(x = mean(c(terra::xmin(g$k), terra::xmax(g$k))),
                                 y = mean(c(terra::ymin(g$k), terra::ymax(g$k)))),
                      coords = c("x", "y"), crs = 2154)
  expect_error(hydric_stress_grid(g$k, g$ru, g$s, points = pts, interp_noeuds = TRUE),
               "interp_noeuds")
})

# grille de 3 x 3 noeuds (cellules de 250 m, 12 x 12), rampe d'altitude en x et en y
grille3_058 <- function() {
  g <- grille_058(uniforme = FALSE)
  c0 <- c(mean(c(terra::xmin(g$k), terra::xmax(g$k))), mean(c(terra::ymin(g$k), terra::ymax(g$k))))
  k <- terra::rast(xmin = c0[1] - 1500, xmax = c0[1] + 1500, ymin = c0[2] - 1500, ymax = c0[2] + 1500,
                   resolution = 250, crs = "EPSG:2154", nlyrs = 12, vals = 1)
  names(k) <- sprintf("k_%02d", 1:12)
  xy <- terra::xyFromCell(k, seq_len(terra::ncell(k)))
  alt <- k[[1]]
  terra::values(alt) <- 400 + 0.08 * (xy[, 1] - min(xy[, 1])) + 0.08 * (xy[, 2] - min(xy[, 2]))
  g$k <- k
  g$alt <- alt
  g
}

# rapport bord / interieur sur un axe ("x" : colonnes 4|5 et 8|9 ; "y" : lignes 4|5 et 8|9)
rapport_axe <- function(r, axe) {
  m <- matrix(terra::values(r[["is_topo"]], mat = FALSE), terra::nrow(r), byrow = TRUE)
  d <- if (axe == "x") abs(m[, -1] - m[, -ncol(m)]) else t(abs(m[-1, ] - m[-nrow(m), ]))
  b <- c(4, 8)
  mean(d[, b], na.rm = TRUE) / mean(d[, -b], na.rm = TRUE)
}

test_that("grille de 3 x 3 noeuds, rampe en x et en y : plus de marche sur les deux axes", {
  skip_if_not_installed("biljouR")
  g <- grille3_058()
  args <- list(g$k, g$ru, g$s, altitude = g$alt, n_controle = 0, t_lapse = -0.0055,
               alt_mailles = g$am, node_res = 1000)
  h0 <- do.call(hydric_stress_grid, c(args, list(interp_noeuds = "aucune")))
  h1 <- do.call(hydric_stress_grid, c(args, list(dt_cellule = TRUE, interp_noeuds = TRUE)))
  expect_gt(rapport_axe(h0, "x"), 2)
  expect_gt(rapport_axe(h0, "y"), 2)
  expect_lt(rapport_axe(h1, "x"), 1.5)
  expect_lt(rapport_axe(h1, "y"), 1.5)
})

test_that("interp_noeuds : un noeud voisin hors foret (k absent) ne laisse aucun NA hors du trou", {
  skip_if_not_installed("biljouR")
  g <- grille3_058()
  k <- g$k
  # le noeud central (colonnes et lignes 5 a 8) est hors foret : k = NA
  v <- terra::values(k, mat = TRUE)
  col <- rep(1:12, times = 12)
  lig <- rep(1:12, each = 12)
  trou <- col >= 5 & col <= 8 & lig >= 5 & lig <= 8
  v[trou, ] <- NA
  terra::values(k) <- v
  h <- hydric_stress_grid(k, g$ru, g$s, altitude = g$alt, n_controle = 0, t_lapse = -0.0055,
                          alt_mailles = g$am, node_res = 1000, dt_cellule = TRUE,
                          interp_noeuds = TRUE)
  z <- terra::values(h[["is_topo"]], mat = FALSE)
  expect_true(all(is.na(z[trou])))
  expect_false(anyNA(z[!trou]))
})

# fusion 341 : l'interpolation de la mission 043 ("bilineaire") garde la loi de la RU (mission 056)
# et la correction de temperature par cellule (mission 058)
test_that("bilineaire : sans ecart entre noeuds, quantiles et dt_cellule sont gardes", {
  skip_if_not_installed("biljouR")
  g <- grille_058()
  args <- list(g$k, g$ru, g$s, altitude = g$k[[1]] * 0 + 650, n_controle = 0, t_lapse = -0.0055,
               alt_mailles = g$am, ru_decalages = c(-20, 0, 20), dt_cellule = TRUE)
  h0 <- do.call(hydric_stress_grid, c(args, list(interp_noeuds = "aucune")))
  h1 <- do.call(hydric_stress_grid, c(args, list(interp_noeuds = "bilineaire")))
  expect_equal(terra::values(h1), terra::values(h0), tolerance = 1e-6)
  expect_equal(terra::values(attr(h1, "grad_quantiles")), terra::values(attr(h0, "grad_quantiles")),
               tolerance = 1e-6)
})

test_that("bilineaire : le quantile de decalage nul suit la carte interpolee", {
  skip_if_not_installed("biljouR")
  g <- grille_058(uniforme = FALSE)
  h <- hydric_stress_grid(g$k, g$ru, g$s, altitude = rampe_058(g$k), n_controle = 0,
                          t_lapse = -0.0055, alt_mailles = g$am, node_res = 1000,
                          ru_decalages = c(-20, 0, 20), dt_cellule = TRUE,
                          interp_noeuds = "bilineaire")
  q <- terra::values(attr(h, "grad_quantiles"))
  expect_equal(unname(q[, 2]), -unname(terra::values(h[["is_topo"]])[, 1]), tolerance = 1e-6)
})
