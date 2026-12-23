# Mission 055 : stations azonales (alluviale, tourbeuse, annotations). Aucun telechargement :
# BD Charm-50 et ZDH viennent de inst/extdata ou de jeux `synth_` fabriques ici (synthetic = TRUE).

extrait_geol <- function() {
  read_geology(system.file("extdata", "bdcharm50_emprise_test.gpkg", package = "sylvostation"))
}
extrait_zdh <- function() {
  get_zdh(c(xmin = 1006000, ymin = 6789000, xmax = 1023000, ymax = 6806000), source = "file",
          path = system.file("extdata", "zdh_cigal_emprise_test.gpkg", package = "sylvostation"))
}
# carre (x = est, y = nord, Lambert-93) en sfc
carre <- function(x0, y0, x1, y1) {
  sf::st_polygon(list(rbind(c(x0, y0), c(x1, y0), c(x1, y1), c(x0, y1), c(x0, y0))))
}
# jeu synthetique : grille de 10 x 10 cellules de 20 m (x de 1007000 a 1007200, y de 6790000 a 6790200)
grille_synth <- function() {
  terra::rast(nrows = 10, ncols = 10, xmin = 1007000, xmax = 1007200, ymin = 6790000, ymax = 6790200,
              crs = "EPSG:2154")
}
geol_synth <- function() {
  sf::st_sf(NOTATION = c("Fy-zV", "FyV", "Tz", "E", "E", "Cp"),
            DESCR = c("Alluvions vosgiennes de fond de vallée", "Alluvions des basses terrasses",
                      "Alluvions tourbeuses et tourbes", "Eboulis, cryoclastes",
                      "Formations de versant : éboulis, colluvions", "Dépôts soliflués"),
            synthetic = TRUE,
            geometry = sf::st_sfc(carre(1007000, 6790000, 1007060, 6790200),  # colonnes 1-3
                                  carre(1007060, 6790000, 1007100, 6790100),  # colonnes 4-5, lignes bas
                                  carre(1007000, 6790000, 1007040, 6790040),  # tourbe dans l'alluviale
                                  carre(1007100, 6790000, 1007140, 6790100),
                                  carre(1007140, 6790000, 1007200, 6790100),  # E de versant : non retenu
                                  carre(1007100, 6790100, 1007200, 6790200), crs = 2154))
}
types_synth <- function(tpl = grille_synth()) {
  type_raster(tpl, seq_len(terra::ncell(tpl)), rep(c("T1-H1-B1", "T2-H1-B1"), length.out = terra::ncell(tpl)))
}

test_that("classify_azonal_geology : notations et descriptions de la regle", {
  g <- data.frame(
    NOTATION = c("Fy-zV", "Fz3V", "Fz", "FyV", "FJy", "FGy", "Fx", "Tz", "T", "Tx-y", "E", "E", "E",
                 "E-GP", "Cp", "CFz", "JA", "GEx-y"),
    DESCR = c("Alluvions vosgiennes de fond de vallée", "Alluvions récentes", "Alluvions",
              "basses terrasses", "Cônes", "fluvio-glaciaire", "moyenne terrasse", "tourbes",
              "Tourbe", "Dépôts tourbeux", "Eboulis, cryoclastes et éboulis assistés",
              "Formations de versant : éboulis, colluvions", "Éboulis (Quaternaire)",
              "Eboulis et grouine périglaciaire", "Dépôts soliflués",
              "Colluvions de fonds de vallons", "Ancien cône d'avalanche", "Complexe éboulis-moraines"))
  expect_identical(classify_azonal_geology(g),
                   c("alluviale", "alluviale", "alluviale", "terrasse_cone", "terrasse_cone",
                     "terrasse_cone", "terrasse_cone", "tourbeuse", "tourbeuse", "tourbeuse",
                     "eboulis", NA, "eboulis", NA, NA, NA, NA, NA))
  expect_error(classify_azonal_geology(data.frame(x = 1)), "NOTATION")
})

test_that("classify_azonal_geology : extrait reel D11, les surfaces de 053 (Fy-zV, FyV, Fz3V, E)", {
  g <- extrait_geol()
  f <- classify_azonal_geology(g)
  a <- stats::setNames(as.numeric(sf::st_area(g)) / 1e6, f)
  # referentiels par. 43.2 : Fy-zV 4,652 km2 + Fz3V 0,076 = alluviale ; E 1,175 ; pas de tourbe
  expect_equal(sum(a[names(a) %in% "alluviale"]), 4.652 + 0.076, tolerance = 0.01)
  expect_equal(sum(a[names(a) %in% "eboulis"]), 1.175, tolerance = 0.01)
  expect_false("tourbeuse" %in% f)
  expect_equal(sum(a[names(a) %in% c("alluviale", "terrasse_cone")]), 10.924, tolerance = 0.01)
})

test_that("azonal_layers : un point de Lambert-93 dans un fond Fy-zV tombe dans la cellule alluviale", {
  g <- extrait_geol()
  tpl <- terra::rast(xmin = 1011000, xmax = 1012000, ymin = 6803000, ymax = 6804000, resolution = 20,
                     crs = "EPSG:2154")
  ly <- azonal_layers(g, NULL, tpl)
  expect_identical(names(ly), azonal_families()$code)
  # point a 60 m a l'interieur d'un polygone Fy-zV (x = est 1011462, y = nord 6803118)
  pt <- cbind(1011462, 6803118)
  i <- terra::cellFromXY(tpl, pt)
  expect_equal(terra::xyFromCell(tpl, i)[1, ], c(x = 1011470, y = 6803110))  # centre de la cellule
  expect_equal(unname(unlist(ly[i])), c(1, 0, 0, 0, 0))
  # axes inverses (y, x) : le point sort de la grille, il ne tombe dans aucune cellule
  expect_true(is.na(terra::cellFromXY(tpl, cbind(6803118, 1011462))))
  # la carte des types : cette cellule passe en classe alluviale
  tm <- type_raster(tpl, seq_len(terra::ncell(tpl)), rep("T3-H2-B2", terra::ncell(tpl)))
  az <- apply_azonal(tm, ly)
  expect_equal(az$legend$type[az$raster[i][[1]]], "alluviale")
  expect_true(az$legend$azonal[az$legend$type == "alluviale"])
})

test_that("azonal_layers : un point connu d'eboulis E et de cone FJy tombe dans le bon masque", {
  g <- extrait_geol()
  tpl <- terra::rast(xmin = 1007000, xmax = 1022000, ymin = 6790000, ymax = 6805000, resolution = 20,
                     crs = "EPSG:2154")
  ly <- azonal_layers(g, NULL, tpl)
  e <- terra::extract(ly, cbind(1014733, 6801951))   # x = est, y = nord
  expect_equal(unlist(e[1, names(ly)]), c(alluviale = 0, tourbeuse = 0, terrasse_cone = 0, foret_humide = 0, eboulis = 1))
  f <- terra::extract(ly, cbind(1019455, 6790400))
  expect_equal(unlist(f[1, names(ly)]), c(alluviale = 0, tourbeuse = 0, terrasse_cone = 1, foret_humide = 0, eboulis = 0))
})

test_that("azonal_layers : la ZDH 1.1 donne la foret humide, hors alluvions F* ; 3.1 donne la tourbe", {
  tpl <- grille_synth()
  z <- sf::st_sf(ID = c("a", "b"), CODE_CLASS = c("1.1", "3.1"), synthetic = TRUE,
                 geometry = sf::st_sfc(carre(1007000, 6790000, 1007200, 6790100),   # lignes du bas
                                       carre(1007160, 6790160, 1007200, 6790200), crs = 2154))
  ly <- azonal_layers(geol_synth(), z, tpl)
  v <- function(code) matrix(terra::values(ly[[code]], mat = FALSE), 10, 10, byrow = TRUE)
  # foret humide : lignes 6 a 10 (bas), mais pas sur les alluvions F* (colonnes 1-5, bas)
  fh <- v("foret_humide")
  expect_equal(sum(fh[6:10, 1:5]), 0)
  expect_equal(sum(fh[6:10, 6:10]), 25)
  expect_equal(sum(fh[1:5, ]), 0)
  # tourbeuse : la ZDH 3.1 (haut droite : ligne 1-2, colonnes 9-10) et le Tz (bas gauche : lignes 9-10, colonnes 1-2)
  tb <- v("tourbeuse")
  expect_equal(sum(tb[1:2, 9:10]), 4)
  expect_equal(sum(tb[9:10, 1:2]), 4)
  expect_equal(sum(tb), 8)
})

test_that("apply_azonal : la tourbeuse prend le pas sur l'alluviale, qui prend le pas sur le type", {
  tpl <- grille_synth()
  ly <- azonal_layers(geol_synth(), NULL, tpl)
  tm <- types_synth(tpl)
  az <- apply_azonal(tm, ly)
  expect_setequal(az$legend$type[az$legend$azonal], c("alluviale", "tourbeuse"))
  id_a <- az$legend$id[az$legend$type == "alluviale"]
  id_t <- az$legend$id[az$legend$type == "tourbeuse"]
  expect_gt(id_a, max(tm$legend$id)); expect_gt(id_t, max(tm$legend$id))   # codes des types inchanges
  m <- matrix(terra::values(az$raster, mat = FALSE), 10, 10, byrow = TRUE)
  expect_true(all(m[9:10, 1:2] == id_t))             # Tz au-dessus du fond alluvial
  expect_true(all(m[, 3] == id_a))                   # fond actif Fy-zV : classe alluviale
  expect_equal(sum(m == id_a), 30 - 4)               # 3 colonnes x 10 lignes, moins la tourbe
  # surfaces : 400 m2 par cellule = 0,04 ha
  s <- az$surfaces
  expect_equal(s$surface_appliquee_ha[s$code == "alluviale"], 26 * 0.04)
  expect_equal(s$surface_appliquee_ha[s$code == "tourbeuse"], 4 * 0.04)
  # les cellules non touchees gardent leur type de depart
  zon <- !(m %in% c(id_a, id_t))
  expect_identical(m[zon], matrix(terra::values(tm$raster, mat = FALSE), 10, 10, byrow = TRUE)[zon])
})

test_that("apply_azonal : annotations, type garde, bits cumules, hors foret NA", {
  tpl <- grille_synth()
  g <- geol_synth()
  z <- sf::st_sf(ID = "a", CODE_CLASS = "1.1", synthetic = TRUE,
                 geometry = sf::st_sfc(carre(1007100, 6790000, 1007140, 6790100), crs = 2154))  # = le E retenu
  ly <- azonal_layers(g[g$NOTATION != "Tz", ], z, tpl)   # sans tourbe
  tm <- types_synth(tpl)
  # hors foret : la cellule (ligne 10, colonne 6) n'a pas de type
  r <- tm$raster; v <- terra::values(r, mat = FALSE); v[(10 - 1) * 10 + 6] <- NA
  terra::values(r) <- v; tm$raster <- r
  az <- apply_azonal(tm, ly)
  a <- matrix(terra::values(az$annotation, mat = FALSE), 10, 10, byrow = TRUE)
  # terrasse FyV (bit 1) : colonnes 4-5, lignes 6-10 (m2 : x 1007060-1007100, y 6790000-6790100)
  expect_true(all(a[6:10, 4:5] == 1L))
  # E retenu (bit 4) et foret humide (bit 2) cumules : colonnes 6-7, lignes 6-10 ; la cellule hors foret est NA
  expect_true(all(a[6:10, 6:7][-5, ] == 6L))
  expect_true(is.na(a[10, 6]))
  # E de versant (colluvions) : pas d'annotation ; cellules zonales sans couche : 0
  expect_true(all(a[6:10, 8:10] == 0L))
  expect_true(all(a[1:5, 6:10] == 0L))
  # le type est garde sous les annotations
  tv <- matrix(terra::values(az$raster, mat = FALSE), 10, 10, byrow = TRUE)
  tv0 <- matrix(terra::values(tm$raster, mat = FALSE), 10, 10, byrow = TRUE)
  expect_identical(tv[6:10, 4:7], tv0[6:10, 4:7])
  # alluviale seule dans la legende : pas de tourbe, la classe tourbeuse est absente de la legende
  expect_false("tourbeuse" %in% az$legend$type)
  expect_equal(az$surfaces$surface_foret_ha[az$surfaces$code == "tourbeuse"], 0)
})

test_that("apply_azonal : aucune couche azonale, rien ne change ; refus d'une grille ou d'un CRS faux", {
  tpl <- grille_synth()
  vide <- azonal_layers(geol_synth()[0, ], NULL, tpl)
  tm <- types_synth(tpl)
  az <- apply_azonal(tm, vide)
  expect_identical(terra::values(az$raster), terra::values(tm$raster))
  expect_false(any(az$legend$azonal))
  expect_true(all(terra::values(az$annotation, mat = FALSE) == 0))
  autre <- terra::rast(nrows = 5, ncols = 5, xmin = 1007000, xmax = 1007200, ymin = 6790000,
                       ymax = 6790200, crs = "EPSG:2154")
  expect_error(apply_azonal(tm, azonal_layers(geol_synth(), NULL, autre)), "même grille")
  g84 <- sf::st_transform(geol_synth(), 4326)
  expect_error(azonal_layers(g84, NULL, tpl), "2154")
  tpl84 <- tpl; terra::crs(tpl84) <- "EPSG:4326"
  expect_error(azonal_layers(geol_synth(), NULL, tpl84), "2154")
  expect_error(apply_azonal(tm, tm$raster), "azonal_layers")
})

test_that("apply_azonal : legende jointe (colonnes de libelle, annotation) et ids sans trou", {
  tpl <- grille_synth()
  tm <- types_synth(tpl)
  leg <- real_type_legend(tm$legend, data.frame(type = tm$legend$type, libelle_court = "c", libelle_long = "l",
                                                libelle_statut = "s"))
  az <- apply_azonal(tm, azonal_layers(geol_synth(), NULL, tpl), leg)
  expect_true(all(c("id", "type", "azonal", "libelle_court", "libelle_long", "libelle_statut", "annotation") %in%
                    names(az$legend)))
  expect_equal(az$legend$id, seq_len(nrow(az$legend)))
  expect_true(all(is.na(az$legend$annotation[!az$legend$azonal])))
  expect_false(anyNA(az$legend$annotation[az$legend$azonal]))
})

test_that("azonal_surfaces sur l'extrait reel D11 : alluviale 4,7 km2, eboulis 1,2 km2 (referentiels par. 43)", {
  g <- extrait_geol(); z <- extrait_zdh()
  tpl <- terra::rast(xmin = 1007000, xmax = 1022000, ymin = 6790000, ymax = 6805000, resolution = 20,
                     crs = "EPSG:2154")
  tm <- type_raster(tpl, seq_len(terra::ncell(tpl)), rep("T3-H2-B2", terra::ncell(tpl)))
  az <- apply_azonal(tm, azonal_layers(g, z, tpl))
  s <- stats::setNames(az$surfaces$surface_emprise_ha, az$surfaces$code)
  expect_equal(s[["alluviale"]], 473.5, tolerance = 0.02)     # (4,652 + 0,076) km2, cellules de 20 m
  expect_equal(s[["eboulis"]], 117.9, tolerance = 0.02)
  expect_equal(s[["tourbeuse"]], 0)                           # D11 : aucune tourbe, dit par le rapport
  expect_equal(s[["foret_humide"]], 587, tolerance = 0.03)    # ZDH 1.1 hors alluvions F*
})

test_that("get_zdh : fichier de l'extrait, classes gardees, EPSG:2154 ; erreurs claires", {
  z <- extrait_zdh()
  expect_equal(sf::st_crs(z)$epsg, 2154L)
  expect_setequal(unique(z$CODE_CLASS), "1.1")
  expect_equal(nrow(z), 267L)
  expect_error(get_zdh(c(xmin = 1007000, ymin = 6790000, xmax = 1008000, ymax = 6791000), source = "file", path = "absent.gpkg"), "path")
  # une classe non demandee est retiree
  z2 <- get_zdh(c(xmin = 1006000, ymin = 6789000, xmax = 1023000, ymax = 6806000), source = "file",
                path = system.file("extdata", "zdh_cigal_emprise_test.gpkg", package = "sylvostation"),
                classes = "3.1")
  expect_equal(nrow(z2), 0L)
})

test_that("get_zdh : WFS simule (aucun reseau), pagination, BBOX en Lambert-93 et GML en MULTISURFACE", {
  skip_if_not_installed("sf")
  z <- sf::st_sf(ID = c("1", "2", "3"), CODE_CLASS = c("1.1", "3.1", "2.1"), CLASS_N3 = "x", SURF = 100,
                 geometry = sf::st_sfc(carre(1007000, 6790000, 1007100, 6790100),
                                       carre(1007200, 6790000, 1007300, 6790100),
                                       carre(1007400, 6790000, 1007500, 6790100), crs = 2154))
  urls <- character()
  faux <- function(url, tmp, mode = "wb", quiet = TRUE) {
    urls <<- c(urls, url)
    debut <- as.integer(sub(".*STARTINDEX=([0-9]+).*", "\\1", url))
    page <- z[(debut + 1):min(nrow(z), debut + 2), ]
    suppressWarnings(sf::st_write(page, tmp, driver = "GML", dataset_options = "FORMAT=GML3", quiet = TRUE))
    0L
  }
  old <- options(sylvostation.downloader = faux, sylvostation.download_retries = 1L)
  on.exit(options(old), add = TRUE)
  out <- get_zdh(c(xmin = 1007000, ymin = 6790000, xmax = 1022000, ymax = 6805000), source = "wfs",
                 taille_page = 2L)
  expect_length(urls, 2L)                                            # deux pages
  expect_match(urls[1], "BBOX=1007000%2C6790000%2C1022000%2C6805000%2Curn%3Aogc%3Adef%3Acrs%3AEPSG%3A%3A2154",
               fixed = TRUE)
  expect_match(urls[1], "TYPENAMES=ms%3AL_CIGAL_ZDH_068", fixed = TRUE)
  expect_match(urls[2], "STARTINDEX=2", fixed = TRUE)
  expect_setequal(out$CODE_CLASS, c("1.1", "3.1"))                  # la classe 2.1 n'est pas gardee
  expect_equal(sf::st_crs(out)$epsg, 2154L)
  expect_true(all(sf::st_is_valid(out)))
})

test_that("azonal_key_lines, azonal_annotations_table et azonal_families", {
  s <- data.frame(code = azonal_families()$code, surface_appliquee_ha = c(112.8, 0, 170.9, 504.2, 112.8),
                  part_foret_pct = c(0.7, 0, 1.1, 3.2, 0.7))
  l <- azonal_key_lines(s)
  expect_true(any(grepl("112,8 ha", l, fixed = TRUE)))
  expect_true(any(grepl("tourbeuse", l, fixed = TRUE)))
  expect_true(any(grepl("0,2 ha", l, fixed = TRUE)))        # limite : tourbieres de moins de 0,2 ha
  expect_error(azonal_key_lines(data.frame(a = 1)), "apply_azonal")
  a <- azonal_annotations_table(s)
  expect_equal(a$bit, c(1L, 2L, 4L))
  expect_equal(a$surface_ha, c(170.9, 504.2, 112.8))
  f <- azonal_families()
  expect_equal(f$role, c("classe", "classe", "annotation", "annotation", "annotation"))
})

test_that("write_azonal_annotations : couche `annotations` en EPSG:2154, un code par cellule groupee", {
  tpl <- grille_synth()
  ly <- azonal_layers(geol_synth(), NULL, tpl)
  az <- apply_azonal(types_synth(tpl), ly)
  f <- tempfile(fileext = ".gpkg")
  poly <- sf::st_as_sf(terra::as.polygons(az$raster, dissolve = TRUE))
  sf::st_write(poly, f, layer = "types", quiet = TRUE)
  write_azonal_annotations(f, az$annotation)
  expect_true("annotations" %in% sf::st_layers(f)$name)
  an <- sf::st_read(f, layer = "annotations", quiet = TRUE)
  expect_equal(sf::st_crs(an)$epsg, 2154L)
  expect_setequal(an$annotation, c(1L, 4L))
  expect_match(an$texte[an$annotation == 1L], "terrasse")
  expect_match(an$texte[an$annotation == 4L], "boulis")
  expect_equal(sum(an$area_ha), 20 * 0.04)   # 10 cellules de terrasse et 10 d'eboulis, 0,04 ha chacune
  expect_error(write_azonal_annotations(tempfile(fileext = ".gpkg"), az$annotation), "introuvable")
})

test_that("type_colours : classes azonales a couleur fixe, distinctes des types dans les quatre visions", {
  skip_if_not_installed("colorspace")
  g <- expand.grid(T = 1:4, H = 1:4, B = 1:4)
  t <- sprintf("T%d-H%d-B%d", g$T, g$H, g$B)
  cl <- type_colours(c(t, "alluviale", "tourbeuse"))
  expect_identical(cl[1:64], type_colours(t))                 # la palette des types ne change pas
  expect_identical(type_colours(c("alluviale", "T1-H1-B1", "tourbeuse")),
                   c(cl[65], cl[1], cl[66]))                   # ordre conserve, melange permis
  vis <- list(identity, colorspace::deutan, colorspace::protan, colorspace::tritan)
  for (f in vis) {
    d <- as.matrix(stats::dist(methods::as(colorspace::hex2RGB(f(cl)), "LAB")@coords))
    expect_gte(min(d[65, 1:64]), 14)
    expect_gte(min(d[66, 1:64]), 14)
    expect_gte(d[65, 66], 14)
  }
})

test_that("real_sources : la ZDH de l'extrait est une entree hors ligne, la ZDH en ligne passe par le WFS", {
  f <- tempfile(fileext = ".yml")
  writeLines(c('ser_code: "D11"',
               "emprise_test: {xmin: 1007000, ymin: 6790000, xmax: 1022000, ymax: 6805000, crs: 2154}",
               "buffer_m: 5000", "resolution_m: 20", "crs: 2154", "data_dir: data",
               "laz_dir: data/laz", "out_dir: data/sorties", "ifn_precision_m: 700",
               "demo: false", "offline: true"), f)
  s <- real_sources(read_config(f))
  expect_equal(s$zdh$source, "file")
  expect_true(file.exists(s$zdh$path))
  expect_false(startsWith(basename(s$zdh$path), "synth_"))
  expect_identical(read_config(f)$azonal, TRUE)                # defaut : regle azonale active
})

test_that("config : azonal doit etre true ou false", {
  f <- tempfile(fileext = ".yml")
  writeLines(c('ser_code: "D11"',
               "emprise_test: {xmin: 1007000, ymin: 6790000, xmax: 1022000, ymax: 6805000, crs: 2154}",
               "buffer_m: 5000", "resolution_m: 20", "crs: 2154", "data_dir: data",
               "laz_dir: data/laz", "out_dir: data/sorties", "ifn_precision_m: 700",
               "demo: false", "offline: true", "azonal: oui"), f)
  expect_error(read_config(f), "azonal")
})

test_that("evidence_table_real : la ligne 11 bis dit la regle azonale et ses surfaces", {
  e <- evidence_table_real(list(offline = TRUE, ser_code = "D11", n_tiles = 1, n_ifn = 100,
                                gnss = FALSE, reference = FALSE, azonal = TRUE,
                                azonal_resume = "alluviale : 112,8 ha sous forêt"))
  l <- e[grepl("11 bis", e$etape, fixed = TRUE), ]
  expect_equal(nrow(l), 1L)
  expect_equal(l$etat, "réel réduit")
  expect_match(l$detail, "112,8 ha", fixed = TRUE)
  e0 <- evidence_table_real(list(offline = TRUE, ser_code = "D11", n_tiles = 1, n_ifn = 100,
                                 gnss = FALSE, reference = FALSE, azonal = FALSE))
  expect_equal(e0$etat[grepl("11 bis", e0$etape, fixed = TRUE)], "non exécuté")
})

test_that("les cibles azonales du pipeline ne lisent aucune table de placettes IFN (regle des 700 m)", {
  racine <- normalizePath(file.path(testthat::test_path(), "..", ".."), mustWork = FALSE)
  f <- file.path(racine, "_targets.R")
  skip_if_not(file.exists(f), "_targets.R absent du paquet installe")
  l <- readLines(f, encoding = "UTF-8")
  i <- grep("tar_target\\(zdh_sf", l)[1]; j <- grep("tar_target\\(plot_types_final", l)[1]
  blocs <- paste(l[i:(j - 1)], collapse = "\n")
  expect_false(grepl("ifn|placette|plot_", gsub("#[^\n]*", "", blocs)))   # hors commentaires
  expect_match(blocs, "azonal_layers(geol_sf, zdh_sf, gradient_map[[1]])", fixed = TRUE)
})

# --- Reprise de relecture de la mission 055 ----------------------------------------------------
test_that("classify_azonal_geology : choix fixes pour les notations rhenanes et vosgiennes (m1)", {
  n <- c("Fz2V/Fy", "Fz3R", "FzI", "Fy-zI", "Fy-z1R", "FyV", "Fz2R/FyR", "FzOE")
  g <- data.frame(NOTATION = n, DESCR = "x")
  expect_identical(classify_azonal_geology(g),
                   c("alluviale", "alluviale", "alluviale", "alluviale", "terrasse_cone", "terrasse_cone",
                     "terrasse_cone", "terrasse_cone"))
})

test_that("get_zdh : l'emprise s'applique aussi a un fichier ; hors couverture signale (m2)", {
  f <- system.file("extdata", "zdh_cigal_emprise_test.gpkg", package = "sylvostation")
  tout <- get_zdh(c(xmin = 1006000, ymin = 6789000, xmax = 1023000, ymax = 6806000), source = "file", path = f)
  petit <- get_zdh(c(xmin = 1010000, ymin = 6795000, xmax = 1011000, ymax = 6796000), source = "file", path = f)
  expect_gt(nrow(petit), 0L); expect_lt(nrow(petit), nrow(tout))
  bb <- sf::st_as_sfc(sf::st_bbox(c(xmin = 1010000, ymin = 6795000, xmax = 1011000, ymax = 6796000), crs = 2154))
  expect_true(all(lengths(sf::st_intersects(petit, bb)) > 0))
  expect_false(isTRUE(attr(tout, "hors_couverture")))
  loin <- get_zdh(c(xmin = 1100000, ymin = 6800000, xmax = 1101000, ymax = 6801000), source = "file", path = f)
  expect_equal(nrow(loin), 0L)
  expect_true(attr(loin, "hors_couverture"))
})

test_that("get_zdh : cache de la couche WFS et relecture si le WFS echoue (m3, WFS simule)", {
  z <- extrait_zdh()[1:3, ]
  emp <- c(xmin = 1007000, ymin = 6790000, xmax = 1022000, ymax = 6805000)
  cache <- file.path(withr::local_tempdir(), "zdh")
  testthat::local_mocked_bindings(.fetch_zdh_wfs = function(b, taille_page) z, .package = "sylvostation")
  out <- get_zdh(emp, source = "wfs", cache_dir = cache)
  expect_equal(nrow(out), 3L)
  expect_length(list.files(cache, pattern = "^zdh_cigal_1007000_6790000_1022000_6805000\\.gpkg$"), 1L)
  testthat::local_mocked_bindings(.fetch_zdh_wfs = function(b, taille_page) stop("reseau coupe"),
                                  .package = "sylvostation")
  expect_warning(rel <- get_zdh(emp, source = "wfs", cache_dir = cache), "relecture du cache")
  expect_equal(nrow(rel), 3L)
  expect_equal(sf::st_crs(rel)$epsg, 2154L)
  # sans cache : l'erreur reste une erreur
  expect_error(get_zdh(emp, source = "wfs", cache_dir = file.path(cache, "autre")), "reseau coupe")
})

test_that("get_zdh : WFS vide = hors couverture, rien n'est ecrit en cache ; l'etat de preuve le dit (m3)", {
  emp <- c(xmin = 1100000, ymin = 6800000, xmax = 1101000, ymax = 6801000)
  cache <- file.path(withr::local_tempdir(), "zdh")
  testthat::local_mocked_bindings(.fetch_zdh_wfs = function(b, taille_page) sylvostation:::.zdh_vide(),
                                  .package = "sylvostation")
  out <- get_zdh(emp, source = "wfs", cache_dir = cache)
  expect_equal(nrow(out), 0L)
  expect_true(attr(out, "hors_couverture"))
  expect_false(dir.exists(cache))
  e <- evidence_table_real(list(offline = FALSE, ser_code = "D11", n_tiles = 1, n_ifn = 100, gnss = FALSE,
                                reference = FALSE, azonal = TRUE, azonal_resume = "x", zdh_hors_couverture = TRUE))
  expect_match(e$detail[grepl("11 bis", e$etape, fixed = TRUE)], "ZDH CIGAL : hors couverture (Alsace seulement)",
               fixed = TRUE)
})
