# Mission 043 : emprise par commune. Aucun test ne touche au reseau : jeux reels de
# inst/extdata (contour de Couchey, Admin Express ; SER C20 et C51, IGN ; voir SOURCES.md).

f_com <- function() system.file("extdata", "commune_couchey_extrait.gpkg", package = "sylvostation")
f_ser <- function() system.file("extdata", "ser_couchey_extrait.gpkg", package = "sylvostation")

test_that("get_commune : Couchey (21200), contour verifie dans la source, en Lambert-93", {
  com <- get_commune("21200", source = "file", path = f_com())
  expect_equal(nrow(com), 1L)
  expect_equal(com$insee, "21200")
  expect_equal(com$nom, "Couchey")
  expect_true(sf::st_crs(com) == sf::st_crs(2154))
  # superficie cadastrale de la source : 1 270 ha ; contour : environ 1 267 ha
  expect_equal(as.numeric(sf::st_area(com)) / 1e4, 1267, tolerance = 0.01)
  expect_equal(com$surface_cadastrale_ha, 1270)
  # appartenance au contour (pas a la boite englobante) : un point interieur est dedans, le coin
  # de la boite englobante (hors du contour, la commune n'est pas un rectangle) est dehors
  pt <- sf::st_point_on_surface(sf::st_geometry(com))
  expect_true(sf::st_within(pt, sf::st_geometry(com), sparse = FALSE)[1, 1])
  b <- sf::st_bbox(com)
  coin <- sf::st_sfc(sf::st_point(c(b[["xmin"]], b[["ymax"]])), crs = 2154)
  expect_false(sf::st_intersects(coin, sf::st_geometry(com), sparse = FALSE)[1, 1])
  # ordre des coordonnees : x = est, y = nord, dans l'emprise attendue de la Cote-d'Or
  expect_true(b[["xmin"]] > 840000 && b[["xmax"]] < 856000)
  expect_true(b[["ymin"]] > 6680000 && b[["ymax"]] < 6690000)
})

test_that("get_commune : un code absent de la source ou mal forme est refuse", {
  expect_error(get_commune("21999", source = "file", path = f_com()), "absente")
  expect_error(get_commune("2120", source = "file", path = f_com()), "INSEE")
  expect_error(get_commune(21200, source = "file", path = f_com()), "INSEE")
  expect_error(get_commune("21200", source = "file"), "path")
  expect_error(get_commune("21200", source = "file", path = "nulle_part.gpkg"), "introuvable")
})

test_that("deduce_ser : Couchey est sur deux SER (C20 et C51), la plus couverte est retenue", {
  com <- get_commune("21200", source = "file", path = f_com())
  expect_warning(s <- deduce_ser(com, source = "file", path = f_ser()), "sur 2 SER")
  expect_equal(s$code, "C20")
  expect_true(s$multiple)
  expect_equal(sort(s$parts$codeser), c("C20", "C51"))
  expect_equal(s$parts$part[s$parts$codeser == "C20"], 0.89, tolerance = 0.03)
  expect_equal(s$parts$part[s$parts$codeser == "C51"], 0.11, tolerance = 0.03)
  expect_equal(sum(s$parts$part) + s$hors_ser, 1, tolerance = 1e-6)
  expect_equal(s$parts$codeser[1], "C20")  # trie par part decroissante
})

test_that("deduce_ser : une commune dans une seule SER n'est pas signalee", {
  com <- get_commune("21200", source = "file", path = f_com())
  # petit carre au coeur de C20, fabrique pour le test (en memoire, jamais publie)
  c0 <- sf::st_centroid(sf::st_geometry(com))
  cible <- sf::st_sf(insee = "00000", nom = "essai",
                     geometry = sf::st_buffer(c0 + c(-2500, 1500), 500))
  sf::st_crs(cible) <- 2154
  expect_no_warning(s <- deduce_ser(cible, source = "file", path = f_ser()))
  expect_equal(s$code, "C20")
  expect_false(s$multiple)
  expect_equal(s$parts$part, 1, tolerance = 1e-6)
  # un contour dans D11 : autre SER, lue dans l'extrait de la mission 001
  d11 <- system.file("extdata", "ser_extrait.gpkg", package = "sylvostation")
  ct <- sf::st_sf(insee = "00001", nom = "vosges",
                  geometry = sf::st_sfc(sf::st_buffer(sf::st_point(c(1014000, 6797000)), 800),
                                        crs = 2154))
  expect_equal(deduce_ser(ct, source = "file", path = d11)$code, "D11")
})

test_that("deduce_ser : contour hors des SER ou entree invalide : erreur", {
  ct <- sf::st_sf(insee = "00002", nom = "ailleurs",
                  geometry = sf::st_sfc(sf::st_buffer(sf::st_point(c(400000, 6300000)), 500),
                                        crs = 2154))
  expect_error(deduce_ser(ct, source = "file", path = f_ser()), "aucune SER")
  expect_error(deduce_ser(data.frame(a = 1), source = "file", path = f_ser()), "sf")
  com <- get_commune("21200", source = "file", path = f_com())
  expect_error(deduce_ser(com, source = "file", path = f_ser(), min_part = 1), "min_part")
  # un contour en WGS84 est refuse (Lambert-93 partout)
  expect_error(deduce_ser(sf::st_transform(com, 4326), source = "file", path = f_ser()))
})

test_that("commune_extent : tampon en metres, Lambert-93", {
  com <- get_commune("21200", source = "file", path = f_com())
  e0 <- commune_extent(com, 0)
  e1 <- commune_extent(com, 1000)
  expect_true(sf::st_crs(e1) == sf::st_crs(2154))
  expect_gt(as.numeric(sf::st_area(e1)), as.numeric(sf::st_area(e0)))
  b0 <- sf::st_bbox(e0); b1 <- sf::st_bbox(e1)
  expect_lt(abs(b0[["xmin"]] - b1[["xmin"]] - 1000), 1)  # polygone arrondi aux sommets
  expect_lt(abs(b1[["ymax"]] - b0[["ymax"]] - 1000), 1)
  expect_error(commune_extent(com, -1), "positif")
})

test_that("commune_context : SER deduite du contour, jamais lue dans la configuration", {
  cfg <- list(ser_code = "D11", commune = list(insee = "21200", buffer_m = 1000))
  expect_warning(
    ctx <- commune_context(cfg, "file", f_com(), "file", f_ser(), data_dir = tempdir()),
    "C20")
  expect_equal(ctx$ser_code, "C20")  # et non le D11 du config
  expect_equal(ctx$insee, "21200")
  expect_equal(ctx$buffer_m, 1000)
  expect_true(ctx$multiple)
  expect_error(commune_context(list(ser_code = "D11"), "file", f_com(), "file", f_ser()), "INSEE")
})

test_that("read_config : emprise commune, valeurs par defaut et erreurs", {
  base <- c('ser_code: "D11"',
            "emprise_test: {xmin: 1007000, ymin: 6790000, xmax: 1022000, ymax: 6805000, crs: 2154}",
            "buffer_m: 5000", "resolution_m: 20", "crs: 2154", "data_dir: data",
            "laz_dir: data/laz", "out_dir: data/sorties", "ifn_precision_m: 700")
  ecrire <- function(extra) {
    f <- withr::local_tempfile(fileext = ".yml", .local_envir = parent.frame())
    writeLines(c(base, extra), f)
    f
  }
  cfg <- read_config(ecrire(c("emprise: commune", 'commune: {insee: "21200"}')))
  expect_equal(cfg$commune$insee, "21200")
  expect_equal(cfg$commune$buffer_m, 1000)       # defaut provisoire
  cfg2 <- read_config(ecrire(c("emprise: commune", 'commune: {insee: "21200", buffer_m: 250}')))
  expect_equal(cfg2$commune$buffer_m, 250)
  expect_error(read_config(ecrire("emprise: commune")), "commune")
  expect_error(read_config(ecrire(c("emprise: commune", "commune: {insee: 21200}"))), "INSEE")
  expect_error(read_config(ecrire(c("emprise: commune", 'commune: {insee: "21200", buffer_m: -5}'))),
               "buffer_m")
  expect_error(read_config(ecrire("emprise: region")), "test, ser ou commune")
  # le defaut du depot reste l'emprise test D11
  rac <- testthat::test_path("..", "..", "config.yml")
  if (file.exists(rac)) expect_equal(read_config(rac)$emprise, "test")
})

test_that("real_extent : mode commune = contour + tampon, sans recoupement avec la SER", {
  com <- get_commune("21200", source = "file", path = f_com())
  ser <- get_ser("C20", buffer_m = 0, source = "file", path = f_ser())
  cfg <- list(emprise = "commune", commune = list(insee = "21200", buffer_m = 2000))
  e <- real_extent(ser, cfg, commune = com)
  expect_equal(as.numeric(sf::st_area(e)),
               as.numeric(sf::st_area(commune_extent(com, 2000))), tolerance = 1e-9)
  # le tampon deborde de la SER C20 (la commune touche C51) : l'emprise n'est pas rognee
  expect_gt(as.numeric(sf::st_area(sf::st_difference(e, sf::st_union(sf::st_geometry(ser))))), 0)
  expect_error(real_extent(ser, cfg), "contour")
  # les autres modes sont inchanges
  cfg_t <- list(emprise = "test", emprise_test = list(xmin = 849000, ymin = 6686000,
                                                      xmax = 850000, ymax = 6687000))
  expect_s3_class(real_extent(ser, cfg_t), "sfc")
})

test_that("regle des 700 m : les placettes IFN d'une commune restent grossieres", {
  com <- get_commune("21200", source = "file", path = f_com())
  pts <- sf::st_sample(sf::st_geometry(com), 5)
  xy <- sf::st_coordinates(pts)
  ifn <- mark_ifn(data.frame(x = xy[, 1], y = xy[, 2]))
  expect_true(all(ifn$loc_precision_m == 700))
  expect_error(assert_no_fine_extract_on_ifn(ifn, c("slope", "twi")), "IFN|700|pr.cision",
               ignore.case = TRUE)
  expect_no_error(assert_no_fine_extract_on_ifn(ifn, character(0)))
})

test_that("real_sources : la commune se lit par le WFS en ligne, pas hors ligne", {
  f <- withr::local_tempfile(fileext = ".yml")
  writeLines(c('ser_code: "D11"',
    "emprise_test: {xmin: 1007000, ymin: 6790000, xmax: 1022000, ymax: 6805000, crs: 2154}",
    "buffer_m: 5000", "resolution_m: 20", "crs: 2154", "data_dir: data",
    "laz_dir: data/laz", "out_dir: data/sorties", "ifn_precision_m: 700",
    "demo: false", "offline: true", "emprise: commune", 'commune: {insee: "21200"}'), f)
  s <- real_sources(read_config(f))
  expect_null(s$commune)
})

test_that("read_config : `base` reprend config.yml et ne surcharge que les cles ecrites", {
  rac <- testthat::test_path("..", "..")
  skip_if_not(file.exists(file.path(rac, "config.yml")) && file.exists(file.path(rac, "config-couchey.yml")),
              "config.yml ou config-couchey.yml hors du paquet installe")
  base <- read_config(file.path(rac, "config.yml"))
  cc <- read_config(file.path(rac, "config-couchey.yml"))
  expect_equal(cc$emprise, "commune")
  expect_false(cc$demo)
  expect_equal(cc$commune$insee, "21200")
  expect_null(cc$max_tiles)                           # toutes les dalles (essai court : 4)
  expect_equal(cc$resolution_m, base$resolution_m)   # repris du socle
  expect_equal(cc$emprise_test, base$emprise_test)
  expect_null(cc$base)
  # le socle reste intact : emprise test et demonstration
  expect_equal(base$emprise, "test")
  expect_true(base$demo)
  # erreurs
  d <- withr::local_tempdir()
  writeLines("base: absent.yml", file.path(d, "a.yml"))
  expect_error(read_config(file.path(d, "a.yml")), "base")
  writeLines("base: a.yml", file.path(d, "b.yml"))
  expect_error(read_config(file.path(d, "b.yml")), "base")
})

test_that("write_commune_summary : une ligne par SER, la SER retenue et le signalement", {
  cfg <- list(commune = list(insee = "21200", buffer_m = 1000))
  ctx <- suppressWarnings(commune_context(cfg, "file", f_com(), "file", f_ser(), data_dir = tempdir()))
  d <- withr::local_tempdir()
  f <- write_commune_summary(ctx, file.path(d, "sortie"))
  x <- utils::read.table(f, sep = ";", header = TRUE, dec = ".", stringsAsFactors = FALSE,
                       colClasses = c(insee = "character"))
  expect_equal(nrow(x), 2L)
  expect_equal(x$ser[x$ser_retenue], "C20")
  expect_true(all(x$contour_sur_plusieurs_ser))
  expect_equal(sum(x$part_du_contour), 1, tolerance = 0.01)
  expect_equal(unique(x$insee), "21200")
  expect_error(write_commune_summary(list(), d), "commune_context")
})

# --- Emprise fournie en fichier (mission 195) ------------------------------------------
test_that("get_commune : une couche `aoi` d'un fichier (commune_code, commune_nom) est lue, en Lambert-93", {
  # jeu fabrique (synth_, synthetic = TRUE) : rectangle de 6 km x 5 km, deux couches
  d <- withr::local_tempdir()
  f <- file.path(d, "synth_aoi.gpkg")
  poly <- sf::st_sfc(sf::st_polygon(list(rbind(c(846000, 6686000), c(852000, 6686000),
                       c(852000, 6691000), c(846000, 6691000), c(846000, 6686000)))), crs = 2154)
  aoi <- sf::st_sf(commune_code = "21390", commune_nom = "Synth", synthetic = TRUE, geometry = poly)
  sf::st_write(aoi, f, layer = "aoi", quiet = TRUE)
  sf::st_write(sf::st_buffer(aoi, 500), f, layer = "autre", quiet = TRUE)
  com <- get_commune("21390", source = "file", path = f, layer = "aoi")
  expect_equal(sf::st_crs(com)$epsg, 2154L)
  expect_equal(as.numeric(sf::st_area(com)) / 1e4, 3000)   # couche aoi, pas la couche autre
  # un point connu (849 000 E ; 6 688 000 N) tombe dans l'emprise, un point 1 km a l'ouest non
  pts <- sf::st_sfc(sf::st_point(c(849000, 6688000)), sf::st_point(c(845000, 6688000)), crs = 2154)
  expect_equal(lengths(sf::st_intersects(pts, commune_extent(com))), c(1L, 0L))
  expect_error(get_commune("21999", source = "file", path = f, layer = "aoi"), "absente")
})

test_that("read_config : commune$fichier doit exister, commune$couche est du texte", {
  base <- c('ser_code: "D11"',
            "emprise_test: {xmin: 1007000, ymin: 6790000, xmax: 1022000, ymax: 6805000, crs: 2154}",
            "buffer_m: 5000", "resolution_m: 20", "crs: 2154", "data_dir: data",
            "laz_dir: data/laz", "out_dir: data/sorties", "ifn_precision_m: 700")
  ecrire <- function(extra) {
    f <- withr::local_tempfile(fileext = ".yml", .local_envir = parent.frame())
    writeLines(c(base, extra), f)
    f
  }
  expect_error(read_config(ecrire(c("emprise: commune",
    'commune: {insee: "21390", fichier: "nulle_part.gpkg"}'))), "fichier existant")
  ok <- withr::local_tempfile(fileext = ".gpkg"); file.create(ok)
  cfg <- read_config(ecrire(c("emprise: commune",
    sprintf('commune: {insee: "21390", buffer_m: 0, fichier: "%s", couche: aoi}', ok))))
  expect_equal(cfg$commune$couche, "aoi")
  expect_equal(cfg$commune$buffer_m, 0)
  expect_error(read_config(ecrire(c("emprise: commune",
    sprintf('commune: {insee: "21390", fichier: "%s", couche: 3}', ok)))), "nom de couche")
})

test_that("forest_mask_file : une cellule est forestiere si le polygone la couvre a moitie ou plus", {
  f <- withr::local_tempfile(fileext = ".gpkg")      # jeu fabrique, synthetic = TRUE
  p <- sf::st_sfc(sf::st_polygon(list(rbind(c(846000, 6686000), c(846050, 6686000), c(846050, 6686100),
                                            c(846000, 6686100), c(846000, 6686000)))), crs = 2154)
  sf::st_write(sf::st_sf(synthetic = TRUE, geometry = p), f, quiet = TRUE)
  g <- build_grid(c(xmin = 846000, ymin = 6686000, xmax = 846100, ymax = 6686100), 20)
  m <- forest_mask_file(f, g)
  expect_equal(names(m), c("foret", "part_couvert"))
  # point connu : (846010 E ; 6686010 N) dans le polygone, (846090 E ; 6686010 N) hors du polygone
  v <- terra::extract(m$foret, cbind(c(846010, 846090), c(6686010, 6686010)))[, 1]
  expect_equal(v, c(1, NA))
  expect_error(forest_mask_file("nulle_part.gpkg", g), "introuvable")
})
