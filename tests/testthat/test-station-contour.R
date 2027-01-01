# Mission 416 : station à partir d'un contour. Sans réseau, sur un petit jeu inventé (synth_).
carre <- function(x0, y0, l = 1000, crs = 2154) {
  sf::st_sfc(sf::st_polygon(list(rbind(c(x0, y0), c(x0 + l, y0), c(x0 + l, y0 + l),
                                       c(x0, y0 + l), c(x0, y0)))), crs = crs)
}

synth_sources <- function(tmp, ser = c("C20"), foret = TRUE, dalles = TRUE, carhab = NULL) {
  f <- file.path(tmp, "synth_ser.gpkg")
  couche <- sf::st_sf(codeser = ser, NomSER = paste("synth", ser),
                      geometry = do.call(c, lapply(seq_along(ser), function(i)
                        carre(800000 + (i - 1) * 10000, 6600000, 10000))))
  sf::st_write(couche, f, quiet = TRUE)
  list(
    ser = function(cache) f,
    bdforet = function(bbox, cache) {
      g <- if (foret) carre(800000, 6600000, 20000) else carre(100000, 6100000)
      sf::st_sf(code_tfv = "FF1-00", geometry = g)
    },
    tiles = function(emprise) {
      if (!dalles) stop("Aucune dalle LiDAR HD ne recoupe l'emprise.")
      sf::st_sf(tile_id = "0801-6601", url = "https://exemple.invalid/synth_a.copc.laz",
                nombre_points = 1e7, geometry = carre(801000, 6600000))
    },
    departements = function(zone, cache) "021",
    carhab = function(bbox, cache) if (is.null(carhab)) stop("hors ligne") else carhab)
}

test_that("plan_station dit la SER, les dalles, la place et si la région est essayée", {
  tmp <- withr::local_tempdir()
  p <- plan_station(carre(801000, 6601000), file.path(tmp, "d"), file.path(tmp, "c"),
                    sources = synth_sources(tmp))
  expect_identical(p$statut, "ok")
  expect_identical(p$ser, "C20")
  expect_true(p$ser_essayee)
  expect_identical(p$n_dalles, 1L)
  expect_gt(p$place_estimee_mo, 0)
  expect_true("taxref" %in% names(p$donnees_en_cache))
  expect_false(any(p$donnees_en_cache))
  expect_false(dir.exists(file.path(tmp, "d")))  # aucun effet de bord sur le dossier
})

test_that("plan_station reprojette un contour WGS84 et lit un fichier", {
  tmp <- withr::local_tempdir()
  f <- file.path(tmp, "synth_contour.gpkg")
  sf::st_write(sf::st_transform(carre(801000, 6601000), 4326), f, quiet = TRUE)
  p <- plan_station(f, file.path(tmp, "d"), file.path(tmp, "c"), sources = synth_sources(tmp))
  expect_identical(p$ser, "C20")
  expect_equal(unname(sf::st_bbox(p$contour)["xmin"]), 801000, tolerance = 1e-5)
})

test_that("hors de France, sans forêt, sans LiDAR, deux SER : une réponse claire", {
  tmp <- withr::local_tempdir()
  plan <- function(contour, ...) plan_station(contour, file.path(tmp, "d"), file.path(tmp, "c"),
                                              sources = synth_sources(withr::local_tempdir(), ...))
  expect_identical(plan(carre(100000, 6100000))$statut, "hors_france")
  expect_identical(plan(carre(801000, 6601000), foret = FALSE)$statut, "sans_foret")
  expect_identical(plan(carre(801000, 6601000), dalles = FALSE)$statut, "sans_lidar")
  p <- plan(carre(809500, 6601000), ser = c("C20", "E10"))
  expect_identical(p$statut, "ok")
  expect_true(p$plusieurs_ser)
  expect_match(p$message, "E10")
  expect_identical(plan(sf::st_sfc(sf::st_point(c(1, 2)), crs = 2154))$statut, "contour_illisible")
  expect_identical(plan("absent.gpkg")$statut, "contour_illisible")
})

test_that("un point connu tombe dans la bonne cellule de la grille (Lambert-93)", {
  g <- build_grid(c(xmin = 801000, ymin = 6601000, xmax = 801100, ymax = 6601100), 20)
  expect_equal(terra::cellFromXY(g, cbind(801010, 6601090)), 1)
})

test_that("la configuration préparée est lisible et le masque vient de la BD Forêt", {
  tmp <- withr::local_tempdir()
  d <- file.path(tmp, "d")
  p <- plan_station(carre(801000, 6601000), d, file.path(tmp, "c"), sources = synth_sources(tmp))
  cfg_f <- prepare_station_dir(p)
  cfg <- read_config(cfg_f)
  expect_identical(cfg$emprise, "commune")
  expect_false(cfg$demo)
  expect_identical(cfg$ser_code, "C20")
  expect_true("021" %in% cfg$bdcharm_departements && length(cfg$bdcharm_departements) == 16L)
  expect_identical(cfg$safran_annees, c(2006L, 2025L))
  m <- sf::st_read(cfg$forest_mask_fichier, layer = cfg$forest_mask_couche, quiet = TRUE)
  expect_equal(as.numeric(sum(sf::st_area(m))), 1e6, tolerance = 1)
  com <- get_commune(cfg$commune$insee, source = "file", path = cfg$commune$fichier,
                     layer = cfg$commune$couche)
  expect_equal(as.numeric(sf::st_area(com)), 1e6, tolerance = 1)
  expect_true(file.exists(file.path(d, "_targets.R")))
  # reprise : même contour, fichiers non réécrits
  avant <- tools::md5sum(cfg$commune$fichier)
  Sys.sleep(1.1)
  prepare_station_dir(p)
  expect_identical(tools::md5sum(cfg$commune$fichier), avant)
})

test_that("les fichiers de l'appelant sont repris s'ils conviennent, sinon ignorés", {
  tmp <- withr::local_tempdir()
  src <- file.path(tmp, "src"); dir.create(src)
  r <- terra::rast(xmin = 801000, xmax = 802000, ymin = 6600000, ymax = 6601000,
                   resolution = 1, crs = "EPSG:2154", vals = 1)
  for (n in c("mnt", "mhc")) terra::writeRaster(r, file.path(src, paste0(n, "_0801-6601.tif")))
  writeLines("x", file.path(src, "synth_a.copc.laz"))
  writeLines("x", file.path(src, "autre.laz"))
  dalles <- synth_sources(tmp)$tiles(NULL)
  res <- reuse_station_files(src, dalles, file.path(tmp, "c"), resolution_m = 1)
  expect_setequal(basename(res$repris), c("mnt_0801-6601.tif", "mhc_0801-6601.tif", "synth_a.copc.laz"))
  expect_identical(basename(res$ignores$fichier), "autre.laz")
  expect_true(file.exists(file.path(tmp, "c", "lidar", "mnt_0801-6601.tif")))
  res2 <- reuse_station_files(src, dalles, file.path(tmp, "c2"), resolution_m = 0.5)
  expect_true(all(grepl("mnt|mhc", res2$ignores$fichier[res2$ignores$raison != "nom inconnu"])))
  expect_false(file.exists(file.path(tmp, "c2", "lidar", "mnt_0801-6601.tif")))
})

synth_carhab <- function(acid, hum, geom = carre(801000, 6601000)) {
  sf::st_sf(acidite_edaphique = acid, humidite_edaphique = hum, geometry = geom)
}

synth_gradients <- function(trophic, hydric) {
  r <- terra::rast(xmin = 801000, xmax = 802000, ymin = 6601000, ymax = 6602000,
                   resolution = 20, crs = "EPSG:2154", nlyrs = 2)
  terra::values(r) <- cbind(rep(trophic, 2500), rep(hydric, 2500))
  names(r) <- c("trophic", "hydric")
  r
}
synth_ph <- function(v) {
  r <- synth_gradients(v, 0)[[1]]
  names(r) <- "ph"
  r
}
ref <- data.frame(trophic = 1:9, hydric = -(9:1), ph = 1:9)  # terciles ~3,7 et 6,3

test_that("verdicts : d'accord, pas d'accord, pas comparable", {
  u <- sf::st_sf(geometry = carre(801000, 6601000))
  v <- function(acid, hum, t = 8, h = -8) compare_station_carhab(
    synth_gradients(t, h), synth_carhab(acid, hum), u, ref, ph = synth_ph(t))$unites
  a <- v("basique", "assez sec")
  expect_identical(a$acidite, "d'accord")
  expect_identical(a$eau, "d'accord")
  b <- v("tr\u00e8s acide", "l\u00e9g\u00e8rement humide")
  expect_identical(b$acidite, "pas d'accord")
  expect_identical(b$eau, "pas d'accord")
  expect_identical(v("neutre", "m\u00e9sique")$acidite, "pas comparable")  # un niveau d'écart
  e <- v("basique", "d\u00e9tremp\u00e9 \u00e0 nappe stagnante")
  expect_identical(e$eau, "pas comparable")
  expect_equal(e$part_engorgee_carhab, 1)
  expect_identical(e$engorgement, "pas comparable")
  repli <- compare_station_carhab(synth_gradients(8, -8), synth_carhab("basique", "assez sec"), u,
                                  ref, methode_hydrique = "repli_ru")
  expect_identical(repli$unites$eau, "pas comparable")
  d <- compare_station_carhab(synth_gradients(8, -8),
                              synth_carhab("tr\u00e8s acide", "assez sec"), u, ref,
                              ph = synth_ph(8))
  expect_identical(nrow(d$desaccords), 1L)
  loin <- v("basique", "assez sec", t = NA)
  expect_identical(loin$acidite, "pas comparable")
})

test_that("station_from_contour : arrêt clair sans calcul, étapes, CarHab absent toléré", {
  tmp <- withr::local_tempdir()
  appels <- 0L
  faux <- function(depot, config, store) {
    appels <<- appels + 1L
    s <- file.path(depot, "sorties", "C20"); dir.create(s, recursive = TRUE, showWarnings = FALSE)
    writeLines("{}", file.path(s, "station-gradients.json"))
    terra::writeRaster(synth_gradients(8, -8), file.path(s, "gradients.tif"), overwrite = TRUE)
    terra::writeRaster(synth_gradients(1, 1)[[1]], file.path(s, "type_station.tif"), overwrite = TRUE)
    list(sortie = s, contrat = file.path(s, "station-gradients.json"))
  }
  etapes <- character(0)
  r <- station_from_contour(carre(801000, 6601000), file.path(tmp, "d"), file.path(tmp, "c"),
                            sources = synth_sources(tmp), runner = faux,
                            progression = function(etape, detail) etapes <<- c(etapes, etape))
  expect_identical(r$statut, "ok")
  expect_true(file.exists(r$livrable))
  expect_true(file.exists(r$type_station))
  expect_identical(r$carhab$statut, "indisponible")
  expect_identical(etapes, c("plan", "preparation", "calcul", "carhab", "fini"))
  r2 <- station_from_contour(carre(100000, 6100000), file.path(tmp, "d2"), file.path(tmp, "c"),
                             sources = synth_sources(withr::local_tempdir()), runner = faux)
  expect_identical(r2$statut, "hors_france")
  expect_identical(appels, 1L)
})

test_that("le pipeline et la configuration voyagent avec le paquet", {
  for (f in c("_targets.R", "config.yml")) {
    expect_true(file.exists(system.file("pipeline", f, package = "sylvostation")), info = f)
  }
})

test_that("classeur Tichy absent et téléchargement impossible : message clair", {
  tmp <- withr::local_tempdir()
  testthat::local_mocked_bindings(.download_retry = function(...) stop("hors ligne"),
                                  .package = "sylvostation")
  expect_error(sylvostation:::.assurer_tichy(tmp), "Classeur Tichy absent")
})

test_that("les références sont les placettes classées par la chaîne (hors sac), sinon NULL", {
  tmp <- withr::local_tempdir()
  expect_null(sylvostation:::.references_regionales(tmp))
  dir.create(file.path(tmp, "meta")); dir.create(file.path(tmp, "objects"))
  saveRDS(data.frame(grad_trophique = 9, grad_hydrique = 9),
          file.path(tmp, "objects", "ifn_gradients"))
  saveRDS(data.frame(trophic = 1, hydric = -2, bioclim = 0),
          file.path(tmp, "objects", "placettes_greco"))
  expect_identical(sylvostation:::.references_regionales(tmp)$trophic, 1)
})

# --- reprise après relecture de la PR 18 ---
rect <- function(x0, y0, x1, y1) {
  sf::st_sfc(sf::st_polygon(list(rbind(c(x0, y0), c(x1, y0), c(x1, y1), c(x0, y1), c(x0, y0)))),
             crs = 2154)
}
plan_de <- function(contour, src, tmp) {
  plan_station(contour, file.path(tmp, "d"), file.path(tmp, "c"), sources = src)
}

test_that("une forêt qui touche le bord du contour ne vide pas le masque", {
  tmp <- withr::local_tempdir()
  src <- synth_sources(tmp)
  src$bdforet <- function(bbox, cache) sf::st_sf(
    code_tfv = c("FF1-00", "FF1-00"),
    geometry = c(rect(801000, 6601000, 801300, 6601300), rect(801400, 6601000, 801500, 6601300)))
  p <- plan_de(rect(801000, 6601000, 801400, 6601300), src, tmp)
  cfg <- read_config(prepare_station_dir(p))
  g <- build_grid(c(xmin = 801000, ymin = 6601000, xmax = 801400, ymax = 6601300), 20)
  m <- forest_mask_file(cfg$forest_mask_fichier, g, layer = cfg$forest_mask_couche)
  expect_identical(sum(terra::values(m[["foret"]]) == 1, na.rm = TRUE), 225L)
})

test_that("un contour que make_valid rend en collection garde ses polygones", {
  x <- sf::st_sfc(sf::st_polygon(list(rbind(c(801000, 6601000), c(801300, 6601000),
    c(801300, 6601300), c(801150, 6601300), c(801150, 6601400), c(801150, 6601300),
    c(801000, 6601300), c(801000, 6601000)))), crs = 2154)
  g <- sylvostation:::.lire_contour(x)
  expect_true(all(sf::st_geometry_type(g) %in% c("POLYGON", "MULTIPOLYGON")))
  expect_equal(sum(as.numeric(sf::st_area(g))), 9e4, tolerance = 1)
})

test_that("masque sans aucune cellule : arrêt avant le calcul, avec la raison", {
  tmp <- withr::local_tempdir()
  src <- synth_sources(tmp)
  src$bdforet <- function(bbox, cache) sf::st_sf(code_tfv = "FF1-00",
                                                 geometry = rect(801000, 6601000, 801005, 6601005))
  appels <- 0L
  r <- station_from_contour(rect(801000, 6601000, 801300, 6601300), file.path(tmp, "d"),
                            file.path(tmp, "c"), sources = src,
                            runner = function(...) appels <<- appels + 1L)
  expect_identical(r$statut, "masque_vide")
  expect_identical(appels, 0L)
})

test_that("outre-mer et pays lointain : hors_france ; contour vide : message clair", {
  tmp <- withr::local_tempdir()
  src <- synth_sources(tmp)
  for (ll in list(guadeloupe = c(-61.55, 16.2), reunion = c(55.5, -21.1), japon = c(139, 36))) {
    x <- sf::st_sfc(sf::st_polygon(list(cbind(ll[1] + c(0, .01, .01, 0, 0),
                                              ll[2] + c(0, 0, .01, .01, 0)))), crs = 4326)
    expect_identical(plan_de(x, src, tmp)$statut, "hors_france", info = paste(ll, collapse = " "))
  }
  v <- plan_de(sf::st_sfc(sf::st_polygon(), crs = 2154), src, tmp)
  expect_identical(v$statut, "contour_illisible")
  expect_match(v$message, "vide")
})

test_that("aucune formation BD Forêt dans l'emprise : sans_foret", {
  tmp <- withr::local_tempdir()
  testthat::local_mocked_bindings(.download_retry = function(url, dest, ...) writeLines(
    '{"type":"FeatureCollection","features":[]}', dest), .package = "sylvostation")
  src <- synth_sources(tmp)
  src$bdforet <- NULL
  expect_identical(plan_de(rect(801000, 6601000, 801300, 6601300), src, tmp)$statut, "sans_foret")
})

test_that("une comparaison périmée est effacée, même si CarHab manque ensuite", {
  tmp <- withr::local_tempdir()
  s <- file.path(tmp, "d", "sorties", "C20")
  dir.create(s, recursive = TRUE)
  vieux <- file.path(s, c("comparaison_carhab.gpkg", "comparaison_carhab.csv"))
  writeLines("vieux", vieux[1]); writeLines("vieux", vieux[2])
  faux <- function(depot, config, store) {
    writeLines("{}", file.path(s, "x.json"))
    list(sortie = s, contrat = file.path(s, "x.json"))
  }
  r <- station_from_contour(carre(801000, 6601000), file.path(tmp, "d"), file.path(tmp, "c"),
                            sources = synth_sources(tmp), runner = faux,
                            progression = function(...) NULL)
  expect_identical(r$carhab$statut, "indisponible")
  expect_false(any(file.exists(vieux)))
})

test_that("l'identifiant de l'unité de l'appelant est gardé", {
  u <- sf::st_sf(ugf = "12a", unite = "P7", geometry = carre(801000, 6601000))
  r <- compare_station_carhab(synth_gradients(8, -8), synth_carhab("basique", "assez sec"), u,
                              ref)$unites
  expect_identical(r$ugf, "12a")
  expect_identical(r$unite, "P7")
  expect_identical(r$rang_unite, 1L)
})

test_that("changement de version de sylvostation : le magasin est recalculé", {
  tmp <- withr::local_tempdir()
  testthat::local_mocked_bindings(producer_commit = function(...) "abcdef1",
                                  .package = "sylvostation")
  p <- plan_de(carre(801000, 6601000), synth_sources(tmp), tmp)
  prepare_station_dir(p)
  v <- file.path(p$dossier, "sylvostation-version.txt")
  expect_true(file.exists(v))
  temoin <- file.path(p$dossier, "_targets", "temoin")
  dir.create(dirname(temoin)); writeLines("x", temoin)
  prepare_station_dir(p)
  expect_true(file.exists(temoin))  # même version : reprise
  writeLines("2000.1.1 abcdef1", v)
  expect_message(prepare_station_dir(p), "recalcul")
  expect_false(file.exists(temoin))
})

test_that("place insuffisante avertie, données nationales absentes comptées", {
  tmp <- withr::local_tempdir()
  testthat::local_mocked_bindings(.place_libre_mo = function(chemin) 100, .package = "sylvostation")
  expect_warning(p <- plan_de(carre(801000, 6601000), synth_sources(tmp), tmp), "Place libre")
  expect_true(p$place_insuffisante)
  expect_gt(p$place_donnees_mo, 5000)
  expect_match(p$message, "Place libre")
})

test_that("un LiDAR qui ne couvre qu'une partie du contour est dit", {
  tmp <- withr::local_tempdir()
  p <- plan_de(rect(801000, 6600000, 803000, 6601000), synth_sources(tmp), tmp)
  expect_equal(p$part_lidar, 0.5, tolerance = 0.01)
  expect_match(p$message, "LiDAR HD ne couvre que 50 %")
})

test_that("« repris » n'est dit que du fichier vraiment copié", {
  tmp <- withr::local_tempdir()
  src <- file.path(tmp, "src"); dir.create(src)
  writeLines("appelant", file.path(src, "synth_a.copc.laz"))
  d <- file.path(tmp, "c", "lidar", "laz"); dir.create(d, recursive = TRUE)
  writeLines("cache", file.path(d, "synth_a.copc.laz"))
  res <- reuse_station_files(src, synth_sources(tmp)$tiles(NULL), file.path(tmp, "c"))
  expect_length(res$repris, 0L)
  expect_identical(basename(res$deja_presents), "synth_a.copc.laz")
  expect_identical(nrow(res$ignores), 0L)
})

# --- reprise 2 après relecture de la PR 18 ---
calcul_simule <- function(contrat = TRUE, recalcul = TRUE) function(depot, config, store) {
  o <- file.path(depot, "sorties", "C20")
  dir.create(o, recursive = TRUE, showWarnings = FALSE)
  j <- file.path(o, "station-gradients.json")
  if (recalcul) {  # même ordre que write_outputs() : les gradients, puis le contrat
    terra::writeRaster(synth_gradients(8, -8), file.path(o, "gradients.tif"), overwrite = TRUE)
    if (contrat) writeLines("{}", j)
  }
  list(sortie = o, contrat = j)
}
lancer <- function(tmp, runner, contour = carre(801000, 6601000), ...) {
  station_from_contour(contour, file.path(tmp, "d"), file.path(tmp, "c"),
                       sources = synth_sources(withr::local_tempdir(),
                                               carhab = synth_carhab("basique", "assez sec")),
                       runner = runner, progression = function(...) NULL, ...)
}

test_that("un contrat d'un calcul précédent n'est pas rendu comme bon", {
  tmp <- withr::local_tempdir()
  r <- lancer(tmp, calcul_simule())
  expect_identical(r$statut, "ok")
  compare <- r$carhab$fichiers
  Sys.sleep(1.1)
  r2 <- lancer(tmp, calcul_simule(recalcul = FALSE))  # rien recalculé : le contrat reste valable
  expect_identical(r2$statut, "ok")
  Sys.sleep(1.1)
  r3 <- lancer(tmp, calcul_simule(contrat = FALSE), carre(801000, 6601000, 500))
  expect_identical(r3$statut, "sans_contrat")
  expect_null(r3$livrable)
  expect_false(any(file.exists(compare)))
  r4 <- lancer(tmp, calcul_simule(recalcul = FALSE), carre(801000, 6601000, 500))
  expect_identical(r4$statut, "sans_contrat")
})

test_that("un dossier qui porte un autre projet targets est refusé sans rien y toucher", {
  for (nom in c("_targets.R", "config.yml", "_targets")) {
    tmp <- withr::local_tempdir()
    d <- file.path(tmp, "d")
    dir.create(d)
    f <- file.path(d, nom)
    if (nom == "_targets") {
      dir.create(f)
      writeLines("moi", file.path(f, "x"))
    } else writeLines("moi", f)
    r <- lancer(tmp, calcul_simule())
    expect_identical(r$statut, "dossier_occupe", info = nom)
    expect_match(r$message, "autre dossier", info = nom)
    expect_identical(list.files(d), nom)
    expect_identical(readLines(if (nom == "_targets") file.path(f, "x") else f), "moi")
  }
})

test_that("magasin mis de côté au changement de version, et seulement alors", {
  tmp <- withr::local_tempdir()
  commit <- "abcdef1"
  testthat::local_mocked_bindings(producer_commit = function(...) {
    if (is.na(commit)) stop("git muet") else commit
  }, .package = "sylvostation")
  p <- plan_de(carre(801000, 6601000), synth_sources(tmp), tmp)
  prepare_station_dir(p)
  v <- file.path(p$dossier, "sylvostation-version.txt")
  store <- file.path(p$dossier, "_targets")
  ancien <- file.path(p$dossier, "_targets.sylvostation-ancien")
  magasin <- function(x) {
    dir.create(store, showWarnings = FALSE)
    writeLines(x, file.path(store, "temoin"))
  }
  magasin("un")
  commit <- "abcdef2"  # seul le commit change
  prepare_station_dir(p)
  expect_true(file.exists(file.path(store, "temoin")))
  writeLines("2000.1.1 abcdef1", v)
  commit <- NA  # commit illisible : rien
  prepare_station_dir(p)
  expect_true(file.exists(file.path(store, "temoin")))
  expect_identical(readLines(v), "2000.1.1 abcdef1")
  commit <- "abcdef2"
  suppressMessages(prepare_station_dir(p))
  expect_false(dir.exists(store))
  expect_identical(readLines(file.path(ancien, "temoin")), "un")
  magasin("deux")
  writeLines("2000.1.2 abcdef1", v)
  suppressMessages(prepare_station_dir(p))
  expect_identical(readLines(file.path(ancien, "temoin")), "deux")  # un seul ancien gardé
  unlink(ancien, recursive = TRUE)
  dir.create(ancien)
  writeLines("pas à nous", file.path(ancien, "x"))
  magasin("trois")
  writeLines("2000.1.3 abcdef1", v)
  expect_error(prepare_station_dir(p), "n'est pas de sylvostation")
  expect_true(file.exists(file.path(ancien, "x")))
  expect_true(file.exists(file.path(store, "temoin")))
})

test_that("colonnes fid ou en majuscules de l'appelant : GeoPackage écrit, identifiant lisible", {
  geom <- c(carre(801000, 6601000, 500), carre(801500, 6601000, 500))
  cas <- list(list(fid = c("a", "b")), list(fid = c(1.5, 1.5)), list(fid = c(3L, 3L)),
              list(EAU = 1:2), list(eau = 1:2), list(geom = 1:2),
              list(ugf = 1:2, UGF = 3:4))
  for (k in cas) {
    u <- do.call(sf::st_sf, c(k, list(geometry = geom)))
    tmp <- withr::local_tempdir()
    r <- lancer(tmp, calcul_simule(), unites = u)
    expect_identical(r$carhab$statut, "ok", info = toString(names(k)))
    lu <- sf::st_read(r$carhab$fichiers[1], layer = "unites", quiet = TRUE)
    for (n in names(k)) {
      col <- intersect(c(n, paste0(n, "_appelant")), names(lu))
      expect_true(any(vapply(col, function(x) identical(as.vector(lu[[x]]), as.vector(k[[n]])), TRUE)),
                  info = toString(names(k)))
    }
  }
})

test_that("CarHab : l'acidité se compare au pH, plus à la richesse", {
  u <- sf::st_sf(geometry = sf::st_sfc(carre(801000, 6601000), crs = 2154))
  ref <- data.frame(trophic = 1:9, hydric = -(9:1), ph = 1:9)
  g <- synth_gradients(9, -8)        # richesse haute...
  ph <- g[[1]]; terra::values(ph) <- 1; names(ph) <- "ph"   # ... mais sol acide
  r <- compare_station_carhab(g, synth_carhab("très acide", "assez sec"), u, ref, ph = ph)
  expect_identical(r$unites$acidite_station, "bas")
  expect_identical(r$unites$acidite, "d'accord")
  sans <- compare_station_carhab(g, synth_carhab("très acide", "assez sec"), u, ref)
  expect_identical(sans$unites$acidite, "pas comparable")
})

test_that("le contrôle des sols est allumé par défaut et s'éteint sur demande", {
  lu <- function(...) {
    tmp <- withr::local_tempdir()
    lancer(tmp, calcul_simule(), ...)
    yaml::read_yaml(file.path(tmp, "d", "config-station.yml"))$controle_sols
  }
  expect_true(lu())
  expect_false(lu(controle_sols = FALSE))
})
