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
    f <- write_soil_control(synth_couches(), b, d, downloader = cas[[n]], actif = TRUE)
    t <- utils::read.delim(file.path(d, "controle_sols.csv"), sep = ";")
    expect_identical(t$statut, "indisponible", info = n)
    expect_true(nzchar(t$message), info = n)
    expect_false(file.exists(file.path(d, "controle_sols_unites.csv")))
  }
  f <- write_soil_control(synth_couches(), b, d, offline = TRUE, actif = TRUE)
  expect_match(utils::read.delim(f[1], sep = ";")$message, "hors ligne")
})

test_that("un flux bon écrit les deux tableaux ; l'URL demande la bonne couche en Lambert-93", {
  d <- withr::local_tempdir()
  vu <- NULL
  ok <- function(url, destfile, ...) {
    vu <<- url
    sf::st_write(synth_sols(), destfile, driver = "GeoJSON", quiet = TRUE)
  }
  f <- write_soil_control(synth_couches(), sf::st_bbox(synth_sols()), d, downloader = ok, actif = TRUE)
  expect_setequal(basename(f), c("controle_sols.csv", "controle_sols_unites.csv"))
  expect_match(vu, "sols_dominants_france_metropolitaine", fixed = TRUE)
  expect_match(vu, "EPSG::2154|EPSG:2154")
})

test_that("allumé par défaut ; éteint, rien n'est téléchargé et la raison est dite", {
  d <- withr::local_tempdir()
  appels <- 0L
  espion <- function(url, destfile, ...) {
    appels <<- appels + 1L
    sf::st_write(synth_sols(), destfile, driver = "GeoJSON", quiet = TRUE)
  }
  f <- write_soil_control(synth_couches(), sf::st_bbox(synth_sols()), d, downloader = espion,
                          actif = FALSE)
  t <- utils::read.delim(f, sep = ";")
  expect_identical(appels, 0L)
  expect_identical(t$statut, "desactive")
  expect_match(t$message, "controle_sols: false", fixed = TRUE)
  write_soil_control(synth_couches(), sf::st_bbox(synth_sols()), d, downloader = espion)
  expect_identical(appels, 1L)
})

test_that("serveur muet : l'attente est bornée, le statut le dit, le réglage de R est rendu", {
  port <- 47433L
  muet <- serverSocket(port)   # la connexion s'ouvre, personne ne répond ; aucun réseau
  withr::defer(close(muet))
  withr::local_options(timeout = 3600)
  dl <- function(url, destfile, ...) {
    utils::download.file(paste0("http://127.0.0.1:", port, "/"), destfile, ...)
  }
  duree <- system.time(
    e <- suppressWarnings(tryCatch(fetch_soil_map(sf::st_bbox(synth_sols()), dl, attente = 2),
                                   error = function(e) e)))[["elapsed"]]
  expect_s3_class(e, "error")
  expect_lt(duree, 15)
  expect_identical(getOption("timeout"), 3600)
})

# pages GeoServer : une ligne de `synth_sols()` par page, avec numberMatched
page <- function(i, matched = 2) function(url, destfile, ...) {
  k <- if (is.function(i)) i(url) else i
  sf::st_write(synth_sols()[k, ], destfile, driver = "GeoJSON", quiet = TRUE, delete_dsn = TRUE)
  x <- paste(readLines(destfile), collapse = "\n")
  writeLines(sub("\\{", sprintf('{"numberMatched": %d, "numberReturned": %d,', matched, length(k)), x),
             destfile)
}

test_that("réponse plafonnée : la suite est lue par pages", {
  debuts <- integer()
  suite <- page(function(url) {
    s <- as.integer(sub(".*STARTINDEX=([0-9]+).*", "\\1", url))
    debuts <<- c(debuts, s)
    s + 1L
  })
  x <- fetch_soil_map(sf::st_bbox(synth_sols()), suite)
  expect_identical(nrow(x), 2L)
  expect_identical(debuts, 0:1)
})

test_that("suite illisible ou répétée : « incomplet », jamais « ok »", {
  d <- withr::local_tempdir()
  b <- sf::st_bbox(synth_sols())
  coupe <- function(url, destfile, ...) {
    if (!grepl("STARTINDEX=0", url)) stop("503")
    page(1L)(url, destfile)
  }
  for (dl in list(coupe, page(1L))) {   # page suivante en panne ; serveur qui ignore STARTINDEX
    f <- write_soil_control(synth_couches(), b, d, downloader = dl, actif = TRUE)
    t <- utils::read.delim(f[1], sep = ";")
    expect_identical(t$statut, "incomplet")
    expect_false(file.exists(file.path(d, "controle_sols_unites.csv")))
  }
})

test_that("rapport : forêt entièrement hors carte, une phrase et pas « NA % » ; contrôle éteint dit", {
  qmd <- system.file("rapport", "rapport.qmd", package = "sylvostation")
  l <- readLines(qmd, encoding = "UTF-8")
  i <- grep("{#sec-sols}", l, fixed = TRUE)
  debut <- i + which(grepl("^```\\{r\\}", l[-seq_len(i)]))[1]
  fin <- debut + which(l[-seq_len(debut)] == "```")[1]
  code <- parse(text = l[(debut + 1):(fin - 1)], encoding = "UTF-8")
  dire <- function(tables) paste(utils::capture.output(
    eval(code, list2env(list(lire = function(n) tables[[n]]), parent = globalenv()))), collapse = " ")
  hors <- soil_control(synth_couches(), sf::st_set_geometry(
    synth_sols(), sf::st_sfc(rect(600000, 6500000, 600010, 6500010), rect(600020, 6500000, 600030, 6500010),
                             crs = 2154)))
  expect_true(is.na(hors$part_plus_grande_unite))
  s <- dire(list(controle_sols = cbind(statut = "ok", hors$sols),
                 controle_sols_unites = cbind(hors$unites, part_plus_grande_unite = NA_real_)))
  expect_match(s, "entièrement hors de la carte des sols", fixed = TRUE)
  expect_no_match(s, "NA %", fixed = TRUE)
  s <- dire(list(controle_sols = data.frame(statut = "desactive", message = "licence")))
  expect_match(s, "Contrôle par la carte des sols non fait : licence", fixed = TRUE)
})
