rect <- function(x0, y0, x1, y1) {
  sf::st_polygon(list(rbind(c(x0, y0), c(x1, y0), c(x1, y1), c(x0, y1), c(x0, y0))))
}
synth_sols <- function() {
  sf::st_sf(nom_ucs = c("u1", "u2"), nom_sol_dominant = c("Rendosols", "Calcosols"),
            pourcent_sol_dominant = c(70, 40),
            geometry = sf::st_sfc(rect(700000, 6600000, 700060, 6600100),
                                  rect(700060, 6600000, 700100, 6600100), crs = 2154))
}
synth_couches <- function() {
  r <- terra::rast(nrows = 5, ncols = 5, xmin = 700000, xmax = 700100, ymin = 6600000,
                   ymax = 6600100, crs = "EPSG:2154")
  x <- terra::xFromCell(r, seq_len(terra::ncell(r)))
  gauche <- x < 700060
  couche <- function(a, b) terra::setValues(r, ifelse(gauche, a, b))
  out <- c(couche(7, 6), couche(4, 5), couche(-10, -20), couche(85, 77))
  names(out) <- c("ph", "azote", "eau", "ru_mm")
  out
}

test_that("surface et médianes par sol dominant ; sol minoritaire signalé", {
  k <- soil_control(synth_couches(), synth_sols())
  s <- k$sols[match(c("Rendosols", "Calcosols"), k$sols$sol_dominant), ]
  expect_equal(s$surface_ha, c(0.6, 0.4))
  expect_equal(s$ph, c(7, 6))
  expect_equal(s$ru_mm, c(85, 77))
  expect_identical(s$signale, c(FALSE, TRUE))
  expect_equal(k$part_plus_grande_unite, 0.6)
  expect_equal(k$unites$part_foret, c(0.6, 0.4))
})

test_that("flux en panne, vide ou page web : statut dit, jamais d'erreur", {
  d <- withr::local_tempdir()
  b <- sf::st_bbox(synth_sols())
  cas <- list(
    panne = function(url, destfile, ...) stop("503"),
    vide = function(url, destfile, ...)
      writeLines('{"type":"FeatureCollection","features":[]}', destfile),
    page = function(url, destfile, ...) writeLines("<!DOCTYPE html><html>maintenance</html>", destfile))
  for (n in names(cas)) {
    f <- write_soil_control(synth_couches(), b, d, downloader = cas[[n]])
    t <- utils::read.delim(file.path(d, "controle_sols.csv"), sep = ";")
    expect_identical(t$statut, "indisponible", info = n)
    expect_true(nzchar(t$message), info = n)
    expect_false(file.exists(file.path(d, "controle_sols_unites.csv")))
  }
  f <- write_soil_control(synth_couches(), b, d, offline = TRUE)
  expect_match(utils::read.delim(f[1], sep = ";")$message, "hors ligne")
})

test_that("un flux bon écrit les deux tableaux ; l'URL demande la bonne couche en Lambert-93", {
  d <- withr::local_tempdir()
  vu <- NULL
  ok <- function(url, destfile, ...) {
    vu <<- url
    sf::st_write(synth_sols(), destfile, driver = "GeoJSON", quiet = TRUE)
  }
  f <- write_soil_control(synth_couches(), sf::st_bbox(synth_sols()), d, downloader = ok)
  expect_setequal(basename(f), c("controle_sols.csv", "controle_sols_unites.csv"))
  expect_match(vu, "sols_dominants_france_metropolitaine", fixed = TRUE)
  expect_match(vu, "EPSG::2154|EPSG:2154")
})
