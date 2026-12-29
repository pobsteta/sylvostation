# Contrat station-gradients-v1 (mission 311) : petit raster fabriqué, aucun réseau.
# Tout est synthétique (synthetic = TRUE, préfixe synth_).

fabrique_contrat <- function() {
  g <- terra::rast(nrows = 4, ncols = 5, xmin = 1007000, xmax = 1007100,
                   ymin = 6790000, ymax = 6790080, crs = "EPSG:2154")
  gr <- c(g, g, g)
  terra::values(gr) <- cbind(seq_len(20), rev(seq_len(20)), seq_len(20) / 7)
  names(gr) <- c("trophic", "hydric", "bioclim")
  ty <- g; terra::values(ty) <- rep(c(1, 2), 10); names(ty) <- "type_id"
  masque <- tempfile(fileext = ".txt"); writeLines("masque d'essai", masque)
  axe <- list(vars = c("coarse_p_etp_sv", "coarse_t_moy"), center = c(10, 12.5),
              scale = c(2, 1.5), loadings = c(-0.7, 0.7),
              sens = "plus haut = plus chaud (essai)")
  list(types = ty, legend = data.frame(id = 1:2, type = c("A", "B")), gradients = gr,
       contrat = list(masque = masque, accord_cle = 0.432, critere = 0.7,
                      part_extrapolee = 0.296, axe_bioclim = axe,
                      methode_hydrique = "biljou_topo",
                      commit = "0123456789abcdef0123456789abcdef01234567"))
}

ecrire_contrat <- function(s, cog = FALSE, synthetic = TRUE) {
  out <- file.path(tempfile("contrat"), "x")
  write_outputs(out, "C20", s$types, s$legend, s$gradients, synthetic = synthetic,
                cog = cog, contrat = s$contrat)
  list(dir = file.path(out, "C20"), pre = if (synthetic) "synth_" else "")
}

test_that("write_outputs écrit le contrat à côté de gradients.tif, valide pour nemeton", {
  skip_if_not_installed("nemeton", "2026.12.23")
  s <- fabrique_contrat()
  e <- ecrire_contrat(s)
  json <- file.path(e$dir, "synth_station-gradients.json")
  expect_true(file.exists(json))
  expect_no_error(nemeton::valider_station_gradients(json, file.path(e$dir, "synth_gradients.tif")))
})

test_that("le contrat porte les clés de premier niveau et les valeurs du pipeline (sans nemeton)", {
  s <- fabrique_contrat()
  e <- ecrire_contrat(s)
  x <- jsonlite::read_json(file.path(e$dir, "synth_station-gradients.json"))
  expect_true(all(c("version_schema", "ser", "emprise", "masque", "grille", "producteur",
                    "date_calcul", "validation", "bandes") %in% names(x)))
  expect_equal(x$version_schema, 1)
  expect_equal(x$ser, "C20")
  expect_equal(x$validation$statut, "non_valide")
  expect_equal(x$validation$accord_cle$valeur, 0.432)
  expect_equal(x$validation$accord_cle$critere, 0.7)
  expect_equal(x$validation$part_extrapolee, 0.296)
  expect_match(x$masque$empreinte, "^[0-9a-f]{64}$")
  expect_equal(x$masque$empreinte, mask_fingerprint(s$contrat$masque))
  expect_equal(x$producteur$commit, s$contrat$commit)
  expect_match(x$date_calcul, "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8}Z$")
  noms <- vapply(x$bandes, `[[`, "", "nom")
  expect_equal(noms, c("trophic", "hydric", "bioclim"))
  b <- x$bandes[[3]]
  expect_null(b$unite)
  expect_equal(unlist(b$axe$loadings), c(-0.7, 0.7))
  expect_equal(b$axe$statut, "provisoire")
  expect_equal(vapply(x$bandes, `[[`, "", "avant_traitement"), c("oui", "oui", "oui"))
})

test_that("grille du contrat : origine, résolution, dimensions = GeoTIFF écrit (COG ou GTiff)", {
  s <- fabrique_contrat()
  for (cog in c(FALSE, TRUE)) {
    e <- ecrire_contrat(s, cog = cog)
    x <- jsonlite::read_json(file.path(e$dir, "synth_station-gradients.json"))
    r <- terra::rast(file.path(e$dir, "synth_gradients.tif"))
    expect_equal(x$grille$xmin, terra::xmin(r)); expect_equal(x$grille$ymax, terra::ymax(r))
    expect_equal(x$grille$resolution_m, terra::res(r)[1])
    expect_equal(x$grille$nb_colonnes, terra::ncol(r)); expect_equal(x$grille$nb_lignes, terra::nrow(r))
    expect_equal(x$grille$xmin, 1007000); expect_equal(x$grille$ymax, 6790080)
    expect_equal(x$grille$resolution_m, 20)
    expect_equal(names(r), c("trophic", "hydric", "bioclim"))
  }
})

test_that("« NON VALIDÉ » et le commit voyagent dans les métadonnées GDAL des trois rasters", {
  s <- fabrique_contrat()
  s$uncertainty <- s$types
  out <- file.path(tempfile("contrat"), "x")
  for (cog in c(FALSE, TRUE)) {
    write_outputs(out, "C20", s$types, s$legend, s$gradients, uncertainty = s$uncertainty,
                  cog = cog, contrat = s$contrat)
    for (f in c("type_station", "gradients", "incertitude")) {
      m <- terra::metags(terra::rast(file.path(out, "C20", paste0("synth_", f, ".tif"))))
      v <- stats::setNames(m$value, m$name)
      expect_equal(v[["VALIDATION_STATUT"]], "NON VALIDE")
      expect_equal(v[["COMMIT"]], s$contrat$commit)
      expect_equal(v[["SCHEMA"]], "station-gradients-v1")
    }
  }
})

test_that("statut : valide seulement hors synthétique et critère atteint", {
  expect_equal(sylvostation:::.statut_contrat(0.8, 0.7, FALSE), "valide")
  expect_equal(sylvostation:::.statut_contrat(0.8, 0.7, TRUE), "non_valide")
  expect_equal(sylvostation:::.statut_contrat(0.432, 0.7, FALSE), "non_valide")
})

test_that("sans `contrat`, write_outputs n'écrit pas de JSON ; sans commit connu, erreur", {
  s <- fabrique_contrat()
  out <- file.path(tempfile("contrat"), "x")
  write_outputs(out, "C20", s$types, s$legend, s$gradients, cog = FALSE)
  expect_false(file.exists(file.path(out, "C20", "synth_station-gradients.json")))
  d <- tempfile("pkg"); dir.create(d)
  writeLines(c("Package: x", "Version: 1"), file.path(d, "DESCRIPTION"))
  expect_error(producer_commit(d), "Commit du producteur introuvable")
  writeLines(c("Package: x", "Version: 1", "RemoteSha: 0123456789abcdef0123456789abcdef01234567"),
             file.path(d, "DESCRIPTION"))
  expect_equal(producer_commit(d), "0123456789abcdef0123456789abcdef01234567")
})

test_that("valeur absente ou hors [0, 1], bande inconnue, axe manquant : refus, rien d'écrit", {
  s <- fabrique_contrat()
  out <- file.path(tempfile("contrat"), "x")
  c1 <- s$contrat; c1$accord_cle <- NA_real_
  expect_error(write_outputs(out, "C20", s$types, s$legend, s$gradients, cog = FALSE, contrat = c1),
               "accord_cle")
  c2 <- s$contrat; c2$part_extrapolee <- 1.2
  expect_error(write_outputs(out, "C20", s$types, s$legend, s$gradients, cog = FALSE, contrat = c2),
               "part_extrapolee")
  c3 <- s$contrat; c3$axe_bioclim <- NULL
  expect_error(write_outputs(out, "C20", s$types, s$legend, s$gradients, cog = FALSE, contrat = c3),
               "axe_bioclim")
  c4 <- s$contrat; c4$masque <- NULL
  expect_error(write_outputs(out, "C20", s$types, s$legend, s$gradients, cog = FALSE, contrat = c4),
               "masque")
  g <- s$gradients; names(g)[1] <- "inconnue"
  expect_error(write_outputs(out, "C20", s$types, s$legend, g, cog = FALSE, contrat = s$contrat),
               "sans description")
})

test_that("contre-épreuve : aller-retour intact passe ; origine, bande, version : classes exactes", {
  skip_if_not_installed("nemeton", "2026.12.23")
  s <- fabrique_contrat()
  e <- ecrire_contrat(s)
  json <- file.path(e$dir, "synth_station-gradients.json")
  tif <- file.path(e$dir, "synth_gradients.tif")
  expect_no_error(nemeton::valider_station_gradients(json, tif))
  ecrire <- function(x, nom) {
    f <- file.path(e$dir, nom)
    jsonlite::write_json(x, f, null = "null", auto_unbox = TRUE, digits = NA)
    f
  }
  x <- jsonlite::read_json(json)
  # aller-retour SANS modification : doit passer (null conservé)
  expect_no_error(nemeton::valider_station_gradients(ecrire(x, "retour.json"), tif))
  y <- x; y$grille$xmin <- y$grille$xmin + 100  # 5 cellules
  expect_error(nemeton::valider_station_gradients(ecrire(y, "decale.json"), tif),
               class = "nemeton_station_grille")
  z <- x; z$bandes[[2]]$nom <- "absente"
  expect_error(nemeton::valider_station_gradients(ecrire(z, "bande.json"), tif),
               class = "nemeton_station_bande")
  v <- x; v$version_schema <- 2L
  expect_error(nemeton::valider_station_gradients(ecrire(v, "v2.json"), tif),
               class = "nemeton_station_version")
})

test_that("hydric : sens et unité suivent la méthode de la carte, jamais codés en dur", {
  s <- fabrique_contrat()
  lire <- function(methode) {
    s$contrat$methode_hydrique <- methode
    e <- ecrire_contrat(s)
    x <- jsonlite::read_json(file.path(e$dir, "synth_station-gradients.json"))
    x$bandes[[2]]
  }
  b <- lire("biljou_topo")
  expect_equal(b$unite, "sans dimension (-Istress)")
  expect_equal(b$sens, sylvostation:::.SENS_HYDRIQUE)
  b2 <- lire("repli_ru")
  expect_match(b2$unite, "^mm ")
  s$contrat$methode_hydrique <- NULL
  expect_error(ecrire_contrat(s), "methode_hydrique")
})

test_that("balises GDAL : PRODUCTEUR et SCHEMA_VERSION, en ASCII", {
  s <- fabrique_contrat()
  e <- ecrire_contrat(s)
  m <- terra::metags(terra::rast(file.path(e$dir, "synth_gradients.tif")))
  v <- stats::setNames(m$value, m$name)
  expect_equal(v[["PRODUCTEUR"]], "sylvostation")
  expect_equal(v[["SCHEMA_VERSION"]], "1")
  expect_false(grepl("[^ -~]", v[["VALIDATION_STATUT"]]))
})

test_that("producer_commit refuse le HEAD d'un dépôt englobant étranger et signale l'arbre modifié", {
  skip_if(Sys.which("git") == "", "git absent")
  git <- function(d, ...) system2("git", c("-C", shQuote(d), "-c", "user.name=t", "-c", "user.email=t@t", ...),
                                  stdout = TRUE, stderr = TRUE)
  depot <- tempfile("depot"); dir.create(depot)
  git(depot, "init", "-q")
  writeLines("a", file.path(depot, "a.txt"))
  git(depot, "add", "."); git(depot, "commit", "-q", "-m", "x")
  # dossier de paquet DANS le dépôt étranger : HEAD refusé
  pkg <- file.path(depot, "lib", "pkg"); dir.create(pkg, recursive = TRUE)
  writeLines(c("Package: x", "Version: 1"), file.path(pkg, "DESCRIPTION"))
  expect_error(producer_commit(pkg), "introuvable")
  writeLines(c("Package: x", "Version: 1", "RemoteSha: abcdef0123456789abcdef0123456789abcdef01"),
             file.path(pkg, "DESCRIPTION"))
  expect_equal(producer_commit(pkg), "abcdef0123456789abcdef0123456789abcdef01")
  # racine du dépôt : HEAD accepté, propre puis modifié
  git(depot, "add", "."); git(depot, "commit", "-q", "-m", "y")
  h <- git(depot, "rev-parse", "HEAD")
  expect_equal(as.character(producer_commit(depot)), h)
  expect_false(attr(producer_commit(depot), "modifie"))
  writeLines("b", file.path(depot, "a.txt"))
  c1 <- producer_commit(depot)
  expect_equal(as.character(c1), h)
  expect_true(attr(c1, "modifie"))
  # le contrat porte producteur.modifie = true
  s <- fabrique_contrat()
  f <- tempfile(fileext = ".json")
  write_station_contract(f, s$gradients, "C20", s$contrat$masque, 0.4, 0.7, 0.3,
                         s$contrat$axe_bioclim, "biljou_topo", commit = c1)
  expect_true(jsonlite::read_json(f)$producteur$modifie)
})

test_that("état de preuve : ligne visible quand le contrat n'est pas écrit", {
  base <- list(resolution_m = 20)
  e0 <- evidence_table_real(base)
  expect_false(any(grepl("station-gradients", e0$etape)))
  e1 <- evidence_table_real(c(base, list(contrat_ecrit = FALSE,
                                         contrat_raison = "valeur absente du pipeline : masque")))
  l <- e1[grepl("station-gradients", e1$etape), ]
  expect_equal(nrow(l), 1L)
  expect_match(l$detail, "contrat non \u00e9crit : valeur absente du pipeline : masque ; ce livrable sera refus\u00e9 \u00e0 l'import")
  e2 <- evidence_table_real(c(base, list(contrat_ecrit = TRUE)))
  expect_match(e2$detail[grepl("station-gradients", e2$etape)], "Contrat station-gradients-v1")
})
