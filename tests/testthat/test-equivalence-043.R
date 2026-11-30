# Mission 043 : verrous de non-regression. Les fonctions reecrites pour tenir la memoire de la
# GRECO C doivent rendre les MEMES valeurs que les versions d'avant (copiees dans
# helper-ancien-043.R, origine origin/main). Petits jeux de inst/extdata, aucun telechargement.

s12 <- function() read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv", package = "sylvostation"))
s_trous <- function() {
  s <- s12()
  s$T[c(3, 50)] <- NA; s$PRELIQ[c(7, 90)] <- NA; s$ETP[200] <- NA
  s
}

test_that(".climat_mailles : memes moyennes que l'ancienne version (aggregate), valeurs manquantes comprises", {
  for (ss in list(s12(), s_trous())) for (mo in list(4:9, 1:12, 6)) {
    expect_equal(.climat_mailles(ss, mo), .ancien_climat_mailles(ss, mo), ignore_attr = TRUE)
  }
})

test_that(".t_mailles : memes moyennes de T que l'ancienne version, valeurs manquantes et mois comprises", {
  for (ss in list(s12(), s_trous())) for (mo in list(1:12, 4:9, 6)) {
    expect_equal(.t_mailles(ss, mo), .ancien_t_mailles(ss, mo), ignore_attr = TRUE)
  }
  # meme ordre et memes noms de mailles
  expect_identical(.t_mailles(s12())$maille, .ancien_t_mailles(s12())$maille)
  expect_error(.t_mailles(s12(), months = 13), "Aucune journ")
})

test_that(".mailles_safran : memes mailles, memes coordonnees, lignes melangees comprises", {
  s <- s12()
  expect_equal(.mailles_safran(s), .ancien_mailles_safran(s))
  set.seed(43)
  m <- s[sample(nrow(s)), ]
  expect_equal(.mailles_safran(m), .ancien_mailles_safran(m))        # meme ordre de premiere occurrence
  m$LAMBX[5] <- NA                                                   # coin sans coordonnee : ecarte
  expect_equal(.mailles_safran(m), .ancien_mailles_safran(m))
})

test_that(".climat_bilineaire : poids creux = poids denses, NA compris, sur une grille qui deborde des mailles", {
  m <- .climat_mailles(s_trous(), 4:9)
  m$p[2] <- NA                                    # une maille sans valeur : ses voisines passent a NA
  ms <- .mailles_safran(m[, c("LAMBX", "LAMBY")])
  bb <- c(range(ms$x), range(ms$y))
  r <- terra::rast(xmin = bb[1] - 6000, xmax = bb[2] + 6000, ymin = bb[3] - 6000, ymax = bb[4] + 6000,
                   resolution = 500, crs = "EPSG:2154", nlyrs = 3)
  names(r) <- c("p_sv", "etp_sv", "t_moy")
  vo <- terra::values(.ancien_climat_bilineaire(r, m))
  vn <- terra::values(.climat_bilineaire(r, m))
  expect_gt(sum(is.na(vo)), 0)                    # la grille deborde : il y a des NA
  expect_identical(is.na(vn), is.na(vo))          # memes NA
  expect_lt(max(abs(vn - vo), na.rm = TRUE), 1e-8)
  # sans temperature : troisieme couche entierement NA comme avant
  m0 <- m; m0$T <- NA_real_
  expect_true(all(is.na(terra::values(.climat_bilineaire(r, m0))[, 3])))
})

test_that("read_safran : lecture numerique = ancienne lecture en texte, valeur illisible comprise", {
  for (f in c("safran_sim2_12mailles_extrait.csv", "safran_sim2_extrait.csv")) {
    p <- system.file("extdata", f, package = "sylvostation")
    expect_identical(read_safran(p), .ancien_read_safran(p))
  }
  p <- system.file("extdata", "safran_sim2_extrait.csv", package = "sylvostation")
  x <- readLines(p)
  x[3] <- sub(";([0-9.-]+)$", ";abc", x[3])            # derniere colonne illisible
  x[5] <- sub(";([0-9.-]+);", ";illisible;", x[5])
  tf <- withr::local_tempfile(fileext = ".csv")
  writeLines(x, tf)
  expect_identical(read_safran(tf), .ancien_read_safran(tf))   # repli en texte : NA, comme avant
  expect_true(anyNA(read_safran(tf)))
})

test_that("soilgrids_cu : plusieurs blocs de cellules = un seul bloc", {
  skip_if_not_installed("euptf2")
  skip_if_not_installed("ranger")
  set.seed(1)
  g <- terra::rast(xmin = 1e6, xmax = 1e6 + 300, ymin = 6.8e6, ymax = 6.8e6 + 300, resolution = 10,
                   crs = "EPSG:2154")
  n <- terra::ncell(g)
  mk <- function(p) {
    r <- terra::rast(g, nlyrs = 6)
    cl <- stats::runif(n, 5, 50); sa <- stats::runif(n, 5, 50)
    v <- switch(p, clay = cl, sand = sa, silt = 100 - cl - sa, cfvo = stats::runif(n, 0, 60))
    v[sample(n, 40)] <- NA
    terra::values(r) <- rep(v, 6)
    names(r) <- paste0(p, "_", .SG_PROF, "_mean")
    r
  }
  R <- do.call(c, lapply(c("clay", "sand", "silt", "cfvo"), mk))
  un <- terra::values(soilgrids_cu(R, .bloc = 1e6))
  petit <- terra::values(soilgrids_cu(R, .bloc = 97L))      # 97 ne divise pas le nombre de cellules
  expect_identical(petit, un)
  expect_gt(sum(is.na(un)), 0)
  expect_false(all(is.na(un)))
})

test_that(".en_memoire : le repli (terra < 1.8) rend le meme raster que l'original", {
  r <- terra::rast(nrows = 5, ncols = 4, vals = 1:20, crs = "EPSG:2154", xmin = 1e6, xmax = 1e6 + 4,
                   ymin = 6.8e6, ymax = 6.8e6 + 5)
  r <- c(r, r * 2)
  names(r) <- c("mnt", "mhc")
  o <- .en_memoire(r, natif = FALSE)
  expect_equal(terra::values(o), terra::values(r))
  expect_identical(names(o), names(r))
  expect_equal(as.vector(terra::ext(o)), as.vector(terra::ext(r)))
  expect_true(sf::st_crs(terra::crs(o)) == sf::st_crs(2154))
  expect_true(terra::inMemory(o)[1])
  expect_equal(terra::values(.en_memoire(r)), terra::values(r))   # chemin choisi selon la version de terra
})

test_that("tolerance de 1e-6 m sur la maille minimale du climat (placettes IFN)", {
  pts <- mark_ifn(sf::st_as_sf(data.frame(x = 1000500, y = 6800500), coords = c("x", "y"), crs = 2154))
  mk <- function(res) {
    r <- terra::rast(nrows = 3, ncols = 3, xmin = 1e6, xmax = 1e6 + 3 * res, ymin = 6.8e6,
                     ymax = 6.8e6 + 3 * res, crs = "EPSG:2154", nlyrs = 3)
    terra::values(r) <- cbind(700, 650, 9)
    names(r) <- c("p_sv", "etp_sv", "t_moy")
    r
  }
  expect_no_error(v <- .extraire_climat(pts, mk(1000 - 5e-7)))     # bruit de projection : accepte
  expect_equal(v$p_etp_sv, 50)
  expect_error(.extraire_climat(pts, mk(999.9)), "maille >= 1000")  # vraie maille trop fine : refusee
  expect_error(.extraire_climat(pts, mk(500)), "maille >= 1000")
})
