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
ref <- data.frame(grad_trophique = 1:9, grad_hydrique = -(9:1))  # terciles ~3,7 et 6,3

test_that("verdicts : d'accord, pas d'accord, pas comparable", {
  u <- sf::st_sf(geometry = carre(801000, 6601000))
  v <- function(acid, hum, t = 8, h = -8) compare_station_carhab(
    synth_gradients(t, h), synth_carhab(acid, hum), u, ref)$unites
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
                              synth_carhab("tr\u00e8s acide", "assez sec"), u, ref)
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

test_that("les références régionales sont lues dans le magasin, sinon NULL", {
  tmp <- withr::local_tempdir()
  expect_null(sylvostation:::.references_regionales(tmp))
  dir.create(file.path(tmp, "meta")); dir.create(file.path(tmp, "objects"))
  saveRDS(sf::st_sf(grad_trophique = 1, geometry = carre(0, 0)),
          file.path(tmp, "objects", "ifn_gradients"))
  expect_identical(sylvostation:::.references_regionales(tmp)$grad_trophique, 1)
})
