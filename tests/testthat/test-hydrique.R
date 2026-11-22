# Mission 019 : dictionnaire IFN des textures, granulometrie, reserve utile euptf2,
# indice BILJOU sur SAFRAN. Sans reseau : extraits reels de inst/extdata
# (ifn_texture_dictionnaire.csv, safran_sim2_extrait.csv, Licence Ouverte 2.0) et
# jeu IFN synthetique (make_synth_ifn(), synthetic = TRUE).

safran_extrait <- function() {
  utils::read.csv2(system.file("extdata", "safran_sim2_extrait.csv", package = "sylvostation"),
                   dec = ".")
}

# Centre de la maille SAFRAN (LAMBX, LAMBY en hm, Lambert II etendu) en Lambert-93.
centre_maille_l93 <- function(lambx, lamby) {
  p <- sf::st_as_sf(data.frame(x = lambx * 100, y = lamby * 100), coords = c("x", "y"),
                    crs = 27572)
  unname(sf::st_coordinates(sf::st_transform(p, 2154))[1, ])   # x = est, y = nord
}

points_l93 <- function(x, y, ru) {
  sf::st_as_sf(data.frame(id = seq_along(ru), ru_mm = ru, x = x, y = y),
               coords = c("x", "y"), crs = 2154)
}

soiltexture_classes_aisne <- function() {
  skip_if_not_installed("soiltexture")
  names(soiltexture::TT.get("FR.AISNE.TT")$tt.polygons)
}

# ---- read_texture_dictionary ------------------------------------------------

test_that("read_texture_dictionary : codes de metadonnees.csv, partition du triangle de l'Aisne", {
  d <- read_texture_dictionary()
  expect_equal(d$code, c(as.character(0:9), "H"))
  expect_equal(d$classes[d$code == "4"], "LS,LSA,LMS,LLS")
  expect_equal(d$classes[d$code == "5"], "LA,LAS")
  expect_equal(d$classes[d$code == "6"], "LM,LL")
  expect_equal(d$classes[d$code == "9"], "A,ALO")
  # chaque classe de l'Aisne une seule fois : partition
  cl <- unlist(strsplit(d$classes_aisne[nzchar(d$classes_aisne)], ","))
  expect_false(anyDuplicated(cl) > 0)
  expect_setequal(cl, soiltexture_classes_aisne())
  # une abreviation hors du triangle de l'Aisne : Als (code 8)
  expect_equal(d$hors_triangle[d$code == "8"], "ALS")
  expect_true(all(!nzchar(d$hors_triangle[d$code != "8"])))
  expect_equal(d$classes[d$code %in% c("0", "H")], c("", ""))
  # 2005-2016 (TEXT) : memes classes pour 0 a 9, pas de H
  d0 <- read_texture_dictionary(unite = "TEXT")
  expect_equal(d0$code, as.character(0:9))
  expect_equal(d0$classes, d$classes[d$code %in% as.character(0:9)])
  expect_match(attr(d, "source"), "Licence Ouverte 2.0")
  expect_error(read_texture_dictionary(tempfile()), "introuvable")
})

# ---- texture_to_psd ---------------------------------------------------------

test_that("texture_to_psd : centre de gravite des classes, dans la bonne classe", {
  skip_if_not_installed("soiltexture")
  p <- texture_to_psd(c("1", "4", "6", "9", "0", "H", NA, "Z"))
  expect_equal(nrow(p), 8)
  ok <- !is.na(p$argile)
  expect_equal(ok, c(TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE))
  expect_equal(p$argile[ok] + p$limon[ok] + p$sable[ok], rep(100, 4))
  # S : triangle (argile, limon) de sommets (0,0), (0,15), (10,0)... centre calcule a la main
  tt <- soiltexture::TT.get("FR.AISNE.TT")
  s <- tt$tt.points[tt$tt.polygons$S$points, ]
  ref <- .aire_centre(s$CLAY, s$SILT)
  expect_equal(p$argile[1], 100 * unname(ref["cx"]))
  expect_equal(p$limon[1], 100 * unname(ref["cy"]))
  expect_equal(round(p$sable[1], 2), 87.78)
  # code a classe unique : le centre tombe dans sa classe (soiltexture)
  cl <- soiltexture::TT.points.in.classes(
    data.frame(CLAY = p$argile[1], SILT = p$limon[1], SAND = p$sable[1]),
    class.sys = "FR.AISNE.TT", PiC.type = "t")
  expect_equal(as.character(cl), "S")
  # code 9 (A, ALO) : moyenne des centres ponderee par l'aire, calculee a la main
  a <- tt$tt.points[tt$tt.polygons$A$points, ]
  alo <- tt$tt.points[tt$tt.polygons$ALO$points, ]
  ca <- .aire_centre(a$CLAY, a$SILT)
  cal <- .aire_centre(alo$CLAY, alo$SILT)
  attendu <- 100 * (ca["aire"] * ca["cx"] + cal["aire"] * cal["cx"]) / (ca["aire"] + cal["aire"])
  expect_equal(p$argile[4], unname(attendu))
  expect_equal(p$classes[4], "A,ALO")
  # code 6 (LM, LL) : le centre de la reunion est dans LM ou LL
  cl6 <- soiltexture::TT.points.in.classes(
    data.frame(CLAY = p$argile[3], SILT = p$limon[3], SAND = p$sable[3]),
    class.sys = "FR.AISNE.TT", PiC.type = "t")
  expect_true(any(strsplit(as.character(cl6), ", ")[[1]] %in% c("LM", "LL")))
  # aires : la somme des codes 1 a 9 couvre tout le triangle
  expect_equal(sum(texture_to_psd(as.character(1:9))$aire), 1)
  # code 8 : Als hors triangle, signale
  expect_equal(texture_to_psd("8")$hors_triangle, "ALS")
})

# ---- ru_from_texture --------------------------------------------------------

# AWC_2 = FC_2 - WP, fonctions ponctuelles d'euptf2 (README d'euptf2), calcul independant
awc_euptf <- function(code, z) {
  p <- texture_to_psd(code)
  df <- data.frame(USSAND = p$sable, USSILT = p$limon, USCLAY = p$argile, DEPTH_M = z)
  e <- new.env()
  utils::data(list = c("FC_2_PTF01", "WP_PTF01"), package = "euptf2", envir = e)
  suppressWarnings(euptf2::ptfFun.pred(e$FC_2_PTF01, df) - euptf2::ptfFun.pred(e$WP_PTF01, df))
}

test_that("ru_from_texture : euptf2 par couche, cailloux au centre de classe, Bruand en regard", {
  skip_if_not_installed("soiltexture")
  skip_if_not_installed("euptf2")
  skip_if_not_installed("ranger")
  ifn <- make_synth_ifn()   # synthetique
  ru <- ru_from_texture(ifn$placettes)
  expect_equal(ru$id_placette, ifn$placettes$id_placette)
  expect_true(attr(ru, "ru_verifie"))
  expect_equal(attr(ru, "cible"), "AWC_2")
  # P1 : 20 cm de limon (6, milieu 10 cm) sur 40 cm de sable limoneux (2, milieu 40 cm),
  # CAILLOUX 2 -> 20 %
  attendu <- (20 * awc_euptf("6", 10) + 40 * awc_euptf("2", 40)) * 10 * 0.8
  expect_equal(ru$ru_mm[1], attendu)
  expect_equal(ru$ru_bruand_mm[1], (20 * 2.13 + 40 * 1.16) * 0.8)
  expect_equal(ru$ecart_mm[1], ru$ru_mm[1] - ru$ru_bruand_mm[1])
  # P2 : 50 cm de limon sableux (4, milieu 25 cm), CAILLOUX X (absence)
  expect_equal(ru$ru_mm[2], 50 * awc_euptf("4", 25) * 10)
  expect_equal(ru$cailloux[2], 0)
  # P3 : CAILLOUX 0 = moins de 5 % -> 2,5 %
  expect_equal(ru$cailloux[3], 0.025)
  # P4 : CAILLOUX 10 = plus de 95 % -> 97,5 %
  expect_equal(ru$ru_mm[4], 40 * awc_euptf("1", 20) * 10 * 0.025)
  # P5 : sans fosse (OBSPEDO 5) -> NA
  expect_true(is.na(ru$ru_mm[5]) && is.na(ru$ru_bruand_mm[5]))
  # ordre physique : le sable retient moins que le limon
  expect_lt(awc_euptf("1", 20), awc_euptf("6", 20))
  expect_true(all(!ru$texture_partielle))
})

test_that("ru_from_texture : cas particuliers H, R, 0, code 8, erreurs", {
  skip_if_not_installed("soiltexture")
  skip_if_not_installed("euptf2")
  skip_if_not_installed("ranger")
  pl <- data.frame(PROF1 = c(NA, NA, NA, NA, "3"), PROF2 = c("5", "5", "5", "5", "6"),
                   TEXT1 = c(NA, "H", NA, NA, "0"), TEXT2 = c("8", "4", "0", "4", "6"),
                   CAILLOUX = "X", OBSPEDO = c(NA, NA, NA, "R", NA),
                   synthetic = TRUE, stringsAsFactors = FALSE)
  ru <- ru_from_texture(pl)
  expect_false("id_placette" %in% names(ru))
  expect_true(ru$texture_partielle[1])            # As, Als : Als hors triangle
  expect_gt(ru$ru_mm[1], 0)
  expect_true(is.na(ru$ru_mm[2]))                 # horizon organique : non modelise
  expect_equal(ru$ru_mm[3], 0)                    # absence de terre fine
  expect_equal(ru$ru_mm[4], 0)                    # horizon entierement caillouteux
  # TEXT1 = 0 avec PROF1 : horizon superieur sans terre fine, compte 0
  expect_equal(ru$ru_mm[5], 30 * awc_euptf("6", 45) * 10)
  expect_equal(ru_from_texture(pl, cible = "AWC")$ru_mm[3], 0)
  expect_error(ru_from_texture(pl, ptf = "1"), "PTF01")
  expect_error(ru_from_texture(1), "tableau")
})

test_that("ru_from_texture : ru_source euptf2 (defaut) ou bruand2004", {
  skip_if_not_installed("soiltexture")
  skip_if_not_installed("euptf2")
  skip_if_not_installed("ranger")
  ifn <- make_synth_ifn()   # synthetique
  e <- ru_from_texture(ifn$placettes)
  b <- ru_from_texture(ifn$placettes, ru_source = "bruand2004")
  expect_equal(attr(e, "ru_source"), "euptf2")
  expect_equal(attr(b, "ru_source"), "bruand2004")
  expect_equal(e$ru_mm, e$ru_euptf2_mm)
  expect_equal(b$ru_mm, b$ru_bruand_mm)
  expect_equal(b$ru_euptf2_mm, e$ru_euptf2_mm)    # les deux colonnes restent rendues
  expect_equal(e$ecart_mm, e$ru_euptf2_mm - e$ru_bruand_mm)
  expect_match(attr(e, "source"), "FC_2 - WP")
  expect_error(ru_from_texture(ifn$placettes, ru_source = "autre"))
})

test_that("ru_from_texture : sans euptf2, Bruand seul possible, euptf2 refuse", {
  local_mocked_bindings(.has_pkg = function(pkg) FALSE)
  ifn <- make_synth_ifn()   # synthetique
  expect_error(ru_from_texture(ifn$placettes), "euptf2")
  b <- ru_from_texture(ifn$placettes, ru_source = "bruand2004")
  expect_true(all(is.na(b$ru_euptf2_mm)))
  expect_equal(b$ru_mm[1], (20 * 2.13 + 40 * 1.16) * 0.8)
})

test_that("ru_coefficients : chaque code 1 a 9 a une valeur par type d'horizon (sans repli)", {
  ru <- ru_coefficients()
  expect_false(anyNA(ru$haut[as.character(1:9)]))
  expect_false(anyNA(ru$bas[as.character(1:9)]))
})

# ---- hydric_stress ----------------------------------------------------------

test_that("hydric_stress : un point connu tombe dans la bonne maille SAFRAN (Lambert-93)", {
  skip_if_not_installed("biljouR")
  s <- safran_extrait()
  m <- .mailles_safran(s)
  expect_equal(m$maille, "9640_23690")
  c0 <- centre_maille_l93(9640, 23690)
  # centre de la maille, x = est, y = nord : environ (1 014 550 ; 6 799 283)
  expect_lt(max(abs(c0 - c(1014550, 6799283))), 2)
  expect_equal(.maille_proche(c0[1] + 3000, c0[2] - 3000, m), "9640_23690")
  expect_true(is.na(.maille_proche(c0[1] + 9000, c0[2], m)))   # hors de la grille fournie
})

test_that("hydric_stress : Is et jours de stress BILJOU par placette, decroissants avec la RU", {
  skip_if_not_installed("biljouR")
  s <- safran_extrait()
  c0 <- centre_maille_l93(9640, 23690)
  p <- mark_ifn(points_l93(c0[1] + c(0, 500, 1000, 9000), c0[2], c(60, 150, 0, 60)))
  h <- hydric_stress(p, s)          # placettes IFN : SAFRAN 8 km est une maille large
  expect_equal(attr(h, "methode"), "biljou")
  expect_equal(h$maille_safran, c("9640_23690", "9640_23690", "9640_23690", NA))
  expect_equal(h$n_annees[1:2], c(2, 2))
  expect_gt(h$is_biljou[1], h$is_biljou[2])
  expect_gte(h$nj_stress[1], h$nj_stress[2])
  expect_true(is.na(h$is_biljou[3]))              # RU nulle : BILJOU ne tourne pas
  expect_true(is.na(h$is_biljou[4]))              # hors grille
  expect_equal(h$grad_hydrique, -h$is_biljou)    # plus haut = plus humide
  expect_equal(attr(h, "sens"), "plus haut = plus humide")
  # meme chiffre qu'un appel direct a biljouR
  met <- biljouR::safran_to_meteo(s, cols = list(date = "DATE", rain_liq = "PRELIQ",
                                                 rain_sol = "PRENEI", pet = "ETP"))
  run <- biljouR::biljou_run(met, biljouR::biljou_soil(60), lai_max = 6,
                             forest_type = "broadleaved", budburst = 110, leaf_fall = 300)
  idx <- biljouR::biljou_indices(run)
  expect_equal(h$is_biljou[1], mean(idx$Istress))
  expect_equal(h$nj_stress[1], mean(idx$NJstress))
  # annees : 2003 seule
  h3 <- hydric_stress(p[1, ], s, annees = 2003)
  expect_equal(h3$n_annees, 1)
  expect_error(hydric_stress(p[1, ], s, annees = 1900), "Aucune")
})

test_that("hydric_stress : repli sur la RU, signale, si SAFRAN absent", {
  c0 <- centre_maille_l93(9640, 23690)
  p <- points_l93(c0[1], c0[2], 80)
  expect_warning(h <- hydric_stress(p, NULL), "repli")
  expect_equal(attr(h, "methode"), "repli_ru")
  expect_equal(attr(h, "repli"), "climat SAFRAN absent")
  expect_equal(h$grad_hydrique, 80)
  expect_true(is.na(h$is_biljou))
  expect_equal(attr(h, "sens"), "plus haut = plus humide")
})

test_that("hydric_stress : repli sur la RU, signale, si biljouR absent", {
  local_mocked_bindings(.has_pkg = function(pkg) pkg != "biljouR")
  c0 <- centre_maille_l93(9640, 23690)
  p <- points_l93(c0[1], c0[2], c(80, 30))
  expect_warning(h <- hydric_stress(p, safran_extrait()), "biljouR absent")
  expect_equal(attr(h, "methode"), "repli_ru")
  expect_equal(attr(h, "repli"), "paquet biljouR absent")
  expect_equal(h$grad_hydrique, c(80, 30))
  expect_true(all(is.na(h$is_biljou)))
})

test_that("hydric_stress : grad_hydrique va dans le meme sens en mode nominal et en repli", {
  skip_if_not_installed("biljouR")
  c0 <- centre_maille_l93(9640, 23690)
  p <- points_l93(c0[1] + c(0, 200, 400), c0[2], c(40, 90, 160))   # RU croissante
  nominal <- hydric_stress(p, safran_extrait())
  expect_warning(repli <- hydric_stress(p, NULL), "repli")
  expect_equal(attr(nominal, "sens"), attr(repli, "sens"))
  # plus de reserve utile = plus humide, dans les deux modes
  expect_true(all(diff(nominal$grad_hydrique) > 0))
  expect_true(all(diff(repli$grad_hydrique) > 0))
  expect_equal(rank(nominal$grad_hydrique), rank(repli$grad_hydrique))
})

test_that("hydric_stress : controles (Lambert-93, colonnes, regle 700 m)", {
  c0 <- centre_maille_l93(9640, 23690)
  p <- points_l93(c0[1], c0[2], 80)
  expect_error(hydric_stress(sf::st_transform(p, 4326), NULL), "2154")
  expect_error(hydric_stress(p, NULL, ru_col = "ru"), "absente")
  expect_error(hydric_stress(data.frame(ru_mm = 1)), "sf")
  skip_if_not_installed("biljouR")
  expect_error(hydric_stress(p, data.frame(LAMBX = 1)), "colonnes")
  # la regle bloquante reste active : une variable fine sur ces placettes echoue
  expect_error(assert_no_fine_extract_on_ifn(mark_ifn(p), "twi"), "IFN")
})

test_that("hydric_stress : grille de RU, interpolation par maille SAFRAN", {
  skip_if_not_installed("biljouR")
  s <- safran_extrait()
  c0 <- centre_maille_l93(9640, 23690)
  r <- terra::rast(xmin = c0[1] - 50, xmax = c0[1] + 50, ymin = c0[2] - 50, ymax = c0[2] + 50,
                   resolution = 50, crs = "EPSG:2154")
  terra::values(r) <- c(60, 150, 0, 65)
  g <- hydric_stress(r, s)
  expect_s4_class(g, "SpatRaster")
  expect_equal(names(g), c("is_biljou", "nj_stress", "grad_hydrique"))
  expect_equal(attr(g, "sens"), "plus haut = plus humide")
  v <- terra::values(g)
  p <- points_l93(c0[1], c0[2], c(60, 150, 70))
  h <- hydric_stress(p, s)
  expect_equal(v[1:2, "is_biljou"], h$is_biljou[1:2])      # RU multiples du pas : exact
  expect_true(is.na(v[3, "is_biljou"]))
  expect_true(v[4, "is_biljou"] <= h$is_biljou[1] && v[4, "is_biljou"] >= h$is_biljou[3])
  expect_equal(v[, "grad_hydrique"], -v[, "is_biljou"])
  expect_warning(g0 <- hydric_stress(r, NULL), "repli")
  v0 <- terra::values(g0)
  expect_true(all(is.na(v0[, c("is_biljou", "nj_stress")])))
  expect_equal(v0[, "grad_hydrique"], c(60, 150, 0, 65))   # repli : la RU
})

# ---- carte hydrique de 25 m (mission 021) ------------------------------------------
# Extrait SAFRAN reel de 12 mailles (2003-2004) avec T, FF, HU, SSI (Licence Ouverte 2.0).

safran12 <- function() {
  read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv", package = "sylvostation"))
}

# Grille de facteurs k (12 couches) de 2 x 2 cellules de 50 m centree en (x0, y0),
# Lambert-93 ; une ligne de `prof` par cellule (ordre de terra : nord-ouest d'abord).
grille_k <- function(x0, y0, prof) {
  k <- terra::rast(xmin = x0 - 50, xmax = x0 + 50, ymin = y0 - 50, ymax = y0 + 50,
                   resolution = 50, crs = "EPSG:2154", nlyrs = 12)
  if (ncol(prof) == 1L) prof <- matrix(prof, nrow(prof), 12)
  terra::values(k) <- prof
  names(k) <- sprintf("k_%02d", 1:12)
  k
}

# profils mensuels : versant sud (k > 1 en hiver), plat, versant nord (k < 1)
K_SUD <- c(2.2, 1.8, 1.4, 1.15, 1.05, 1, 1, 1.05, 1.2, 1.5, 2, 2.3)
K_NORD <- c(0.25, 0.4, 0.6, 0.8, 0.85, 0.85, 0.85, 0.8, 0.7, 0.5, 0.3, 0.25)

test_that(".ssi_mj, .ra_mj, .check_ssi : unite J/cm2 et plausibilite", {
  expect_equal(sylvostation:::.ssi_mj(136.3), 1.363)
  # rayonnement extraterrestre a 48 degres N : environ 41,6 MJ/m2 au solstice d'ete
  # (FAO-56, tableau 2.6 : 41,7 a 48 degres N en juin), environ 10 a la mi-janvier
  ra <- sylvostation:::.ra_mj(c(172, 17), 48)
  expect_equal(ra[1], 41.6, tolerance = 0.01)
  expect_true(ra[2] > 8 && ra[2] < 12)
  expect_warning(sylvostation:::.check_ssi(50, 172, 48), "extraterrestre")
  expect_silent(sylvostation:::.check_ssi(30, 172, 48))
  # l'extrait reel ne depasse jamais le rayonnement extraterrestre
  s <- safran12()
  doy <- as.integer(format(as.Date(as.character(s$DATE), "%Y%m%d"), "%j"))
  expect_silent(sylvostation:::.check_ssi(sylvostation:::.ssi_mj(s$SSI), doy, 48.1))
})

test_that("ru_by_safran_cell : mediane par maille, sinon emprise, sinon GRECO ; jamais fin", {
  s <- safran12()
  a <- centre_maille_l93(9640, 23690)
  b <- centre_maille_l93(9560, 23530)
  p <- mark_ifn(points_l93(c(a[1], a[1] + 1000, a[1] - 2000, b[1]), c(a[2], a[2], a[2], b[2]),
                           c(60, 100, 200, 40)))
  r <- ru_by_safran_cell(p, s)
  expect_equal(nrow(r), 12)
  expect_equal(r$ru_mm[r$maille == "9640_23690"], 100)       # mediane de 60, 100, 200
  expect_equal(r$n_placettes[r$maille == "9640_23690"], 3)
  expect_equal(r$ru_mm[r$maille == "9560_23530"], 40)
  vide <- r[r$n_placettes == 0, ]
  expect_true(all(vide$ru_mm == 80))                          # mediane des 4 placettes
  expect_true(all(vide$origine == "médiane des mailles de l'emprise"))
  expect_true(all(grepl("provisoire", r$statut)))
  # emprise autour de la seule maille 9720_23770, sans placette : mediane de la GRECO
  e <- centre_maille_l93(9720, 23770)
  r2 <- ru_by_safran_cell(p, s, emprise = c(e[1] - 100, e[2] - 100, e[1] + 100, e[2] + 100))
  expect_identical(r2$maille, "9720_23770")
  expect_equal(r2$ru_mm, 80)
  expect_identical(r2$origine, "médiane de toutes les placettes (GRECO)")
  expect_error(ru_by_safran_cell(sf::st_transform(p, 4326), s), "2154")
  expect_error(ru_by_safran_cell(p, s, ru_col = "ru"), "absente")
  expect_error(ru_by_safran_cell(points_l93(a[1], a[2], 0), s), "positive")
})

test_that("hydric_stress_grid : k = 1 donne le plat ; versant sud > plat > versant nord", {
  skip_if_not_installed("biljouR")
  s <- safran12()
  c0 <- centre_maille_l93(9640, 23690)
  k <- grille_k(c0[1], c0[2], rbind(K_SUD, 1, 1, K_NORD))
  ru <- data.frame(maille = "9640_23690", ru_mm = 100)
  h <- hydric_stress_grid(k, ru, s, n_controle = 4)   # defaut penman = ETP avant 054
  expect_s4_class(h, "SpatRaster")
  expect_identical(names(h), c("is_topo", "nj_topo", "is_plat", "k_sv", "ru_maille",
                               "grad_hydrique_carte"))
  expect_identical(attr(h, "methode"), "biljou_topo")
  expect_equal(attr(h, "sens"), "plus haut = plus humide")
  v <- terra::values(h)
  expect_equal(v[2:3, "is_topo"], v[2:3, "is_plat"])         # k = 1 : le plat
  expect_equal(v[2:3, "k_sv"], c(1, 1))
  expect_true(v[1, "k_sv"] > 1 && v[4, "k_sv"] < 1)
  expect_gt(v[1, "is_topo"], v[2, "is_topo"])                 # sud plus contraint
  expect_lt(v[4, "is_topo"], v[2, "is_topo"])                 # nord moins contraint
  expect_equal(v[, "grad_hydrique_carte"], -v[, "is_topo"])
  expect_true(all(v[, "ru_maille"] == 100))                   # RU uniforme de la maille
  # le plat = BILJOU sur l'ETP de Penman de biljouR (SSI x 0,01), meme formule
  sm <- s[s$LAMBX == 9640 & s$LAMBY == 23690, ]
  lat <- sf::st_coordinates(sf::st_transform(sf::st_sfc(sf::st_point(c0), crs = 2154), 4326))[2]
  met <- biljouR::safran_to_meteo(
    data.frame(DATE = sm$DATE, PRELIQ = sm$PRELIQ, PRENEI = sm$PRENEI, T = sm$T, FF = sm$FF,
               HU = sm$HU, RG = sm$SSI * 0.01),
    cols = list(date = "DATE", rain_liq = "PRELIQ", rain_sol = "PRENEI", tmean = "T",
                rg = "RG", wind = "FF", rh = "HU"), compute_pet = TRUE, latitude = lat)
  run <- biljouR::biljou_run(met, biljouR::biljou_soil(100), lai_max = 6,
                             forest_type = "broadleaved", budburst = 110, leaf_fall = 300)
  expect_equal(unname(v[2, "is_plat"]), mean(biljouR::biljou_indices(run)$Istress))
  # ecart table / calcul direct : mesure et rendu
  e <- attr(h, "ecart")
  expect_identical(names(e), c("maille", "n_controle", "is_direct_moyen", "ecart_moyen_abs",
                               "ecart_max_abs", "ecart_relatif"))
  expect_equal(e$n_controle, 4)
  expect_lt(e$ecart_max_abs, 1e-8)        # profils exacts des noeuds : ecart nul
  m <- attr(h, "mailles")
  expect_equal(m$n_cellules, 4)
  expect_equal(m$altitude, 0)             # pas d'altitude fournie
})

test_that("hydric_stress_grid : table sur des profils varies, ecart mesure faible", {
  skip_if_not_installed("biljouR")
  s <- safran12()
  c0 <- centre_maille_l93(9640, 23690)
  # 36 cellules : melange continu entre versant nord et versant sud
  r <- terra::rast(xmin = c0[1] - 150, xmax = c0[1] + 150, ymin = c0[2] - 150,
                   ymax = c0[2] + 150, resolution = 50, crs = "EPSG:2154", nlyrs = 12)
  t <- seq(0, 1, length.out = 36)
  terra::values(r) <- outer(1 - t, K_NORD) + outer(t, K_SUD)
  names(r) <- sprintf("k_%02d", 1:12)
  alt <- r[[1]] * 0 + 600
  h <- hydric_stress_grid(r, data.frame(maille = "9640_23690", ru_mm = 80), s, altitude = alt,
                          pas_k = 0.05, n_controle = 6, seed = 3)
  v <- terra::values(h)
  expect_true(all(diff(v[, "k_sv"]) > 0))
  expect_true(all(diff(v[, "is_topo"]) >= -1e-8))   # Istress croit avec k
  e <- attr(h, "ecart")
  expect_equal(e$n_controle, 6)
  expect_lt(e$ecart_relatif, 0.05)
  expect_equal(attr(h, "mailles")$altitude, 600)
  # la graine ne touche pas au generateur aleatoire de l'appelant
  set.seed(42)
  a <- stats::runif(1)
  set.seed(42)
  invisible(hydric_stress_grid(r, data.frame(maille = "9640_23690", ru_mm = 80), s,
                               pas_k = 0.2, n_controle = 1))
  expect_equal(stats::runif(1), a)
})

test_that("hydric_stress_grid : RU en raster, table sur une suite de RU", {
  skip_if_not_installed("biljouR")
  s <- safran12()
  c0 <- centre_maille_l93(9640, 23690)
  k <- grille_k(c0[1], c0[2], rbind(1, 1, 1, 1))
  ru <- k[[1]]
  terra::values(ru) <- c(60, 80, 65, 0)
  h <- hydric_stress_grid(k, ru, s, n_controle = 0)
  v <- terra::values(h)
  p <- hydric_stress_grid(k, data.frame(maille = "9640_23690", ru_mm = 60), s, n_controle = 0)
  expect_equal(v[1, "is_topo"], terra::values(p)[1, "is_topo"])   # noeud exact (pas de 10)
  expect_true(v[3, "is_topo"] <= v[1, "is_topo"] && v[3, "is_topo"] >= v[2, "is_topo"])
  expect_true(is.na(v[4, "is_topo"]))                              # RU nulle
  expect_equal(nrow(attr(h, "ecart")), 0)
})

test_that("hydric_stress_grid : points precis en calcul direct ; placettes IFN refusees", {
  skip_if_not_installed("biljouR")
  s <- safran12()
  c0 <- centre_maille_l93(9640, 23690)
  k <- grille_k(c0[1], c0[2], rbind(K_SUD, 1, 1, K_NORD))
  ru <- data.frame(maille = "9640_23690", ru_mm = 100)
  # point connu (x = est, y = nord) dans la cellule nord-ouest (versant sud)
  xy <- c(c0[1] - 25, c0[2] + 25)
  expect_equal(terra::cellFromXY(k, rbind(xy)), 1)
  ifn <- mark_ifn(points_l93(xy[1], xy[2], 100))
  expect_error(hydric_stress_grid(k, ru, s, points = ifn), "IFN")   # regle des 700 m
  flou <- points_l93(xy[1], xy[2], 100)                             # precision absente
  expect_error(hydric_stress_grid(k, ru, s, points = flou), "loc_precision_m")
  gnss <- points_l93(xy[1], xy[2], 100)
  gnss$loc_precision_m <- 5
  # meme meteo (maille la plus proche) : le point et sa cellule ont le meme indice
  p <- hydric_stress_grid(k, ru, s, points = gnss, interpolation = "proche")
  g <- terra::values(hydric_stress_grid(k, ru, s, n_controle = 0, interpolation = "proche"))
  expect_identical(p$maille_safran, "9640_23690")
  expect_equal(p$is_topo, unname(g[1, "is_topo"]))
  expect_equal(p$is_plat, unname(g[1, "is_plat"]))
  expect_equal(p$grad_hydrique_carte, -p$is_topo)
  # interpolation bilineaire (mission 033) : le point a sa propre meteo, sa cellule celle du
  # noeud (ici le centre de la maille, a 35 m) : ecart faible, pas nul
  pb <- hydric_stress_grid(k, ru, s, points = gnss)
  gb <- terra::values(hydric_stress_grid(k, ru, s, n_controle = 0))
  expect_lt(abs(pb$is_topo - gb[1, "is_topo"]) / gb[1, "is_topo"], 0.01)
  expect_equal(unname(gb[1, "is_topo"]), unname(g[1, "is_topo"]), tolerance = 1e-8)
})

test_that("hydric_stress_grid : replis signales (k = 1, SAFRAN sans SSI, SAFRAN absent)", {
  skip_if_not_installed("biljouR")
  c0 <- centre_maille_l93(9640, 23690)
  k <- grille_k(c0[1], c0[2], rbind(1, 1, 1, 1))
  ru <- data.frame(maille = "9640_23690", ru_mm = c(100))
  h <- hydric_stress_grid(k, ru, safran12(), n_controle = 0, k_methode = "climatique")
  expect_identical(attr(h, "methode"), "biljou_climatique")
  expect_match(attr(h, "repli"), "GRASS")
  # SAFRAN sans T, FF, HU, SSI : BILJOU sur l'ETP SAFRAN, sans k (= hydric_stress)
  s1 <- safran_extrait()
  c1 <- centre_maille_l93(9640, 23690)
  k1 <- grille_k(c1[1], c1[2], rbind(K_SUD, 1, 1, K_NORD))
  expect_warning(h1 <- hydric_stress_grid(k1, ru, s1), "sans modulation")
  expect_identical(attr(h1, "methode"), "climatique_etp_safran")
  v1 <- terra::values(h1)
  ref <- hydric_stress(points_l93(c1[1], c1[2], 100), s1)
  expect_equal(v1[, "is_topo"], rep(ref$is_biljou, 4))
  expect_equal(v1[, "is_plat"], v1[, "is_topo"])
  # SAFRAN absent : la reserve utile
  expect_warning(h0 <- hydric_stress_grid(k, ru, NULL), "repli")
  expect_identical(attr(h0, "methode"), "repli_ru")
  expect_true(all(is.na(terra::values(h0)[, "is_topo"])))
})

test_that("hydric_stress_grid : controles des entrees", {
  c0 <- centre_maille_l93(9640, 23690)
  k <- grille_k(c0[1], c0[2], rbind(1, 1, 1, 1))
  ru <- data.frame(maille = "9640_23690", ru_mm = 100)
  expect_error(hydric_stress_grid(k[[1:3]], ru), "12 couches")
  expect_error(hydric_stress_grid(terra::project(k, "EPSG:4326"), ru), "2154")
  expect_error(hydric_stress_grid(k, data.frame(a = 1)), "maille")
  expect_error(hydric_stress_grid(k, 100), "data.frame")
  expect_error(hydric_stress_grid(k, ru, pas_k = 0), "pas_k")
})

# ---- cout de calcul (mission 028) : resultats identiques a la reference lente --------------
# `.biljou_ru()` / `.biljou_cols()` (boucle d'etat vectorisee) contre `biljouR::biljou_run()`
# (une passe par reserve utile, `.biljou_ru_ref()`). Tolerance ecrite : 1e-12 en relatif ;
# l'egalite mesuree sur l'extrait est exacte (identical).

meteo_essai <- function(s = safran_extrait()) {
  biljouR::safran_to_meteo(s, cols = list(date = "DATE", rain_liq = "PRELIQ",
                                          rain_sol = "PRENEI", pet = "ETP"))
}

test_that(".biljou_ru : memes indices que biljou_run (feuillus et resineux, RU nulle ou NA)", {
  skip_if_not_installed("biljouR")
  met <- meteo_essai()
  ru <- c(5, 20, 50.5, 100, 180, 400, NA, 0, -3)
  for (p in list(list(lai_max = 6, forest_type = "broadleaved", budburst = 110, leaf_fall = 300),
                 list(lai_max = 5, forest_type = "coniferous", budburst = NULL, leaf_fall = NULL))) {
    ref <- .biljou_ru_ref(met, ru, p)
    nv <- sylvostation:::.biljou_ru(met, ru, p)
    expect_identical(dim(nv), dim(ref))
    expect_identical(colnames(nv), colnames(ref))
    expect_identical(is.na(nv), is.na(ref))
    expect_equal(nv, ref, tolerance = 1e-12)
    expect_gt(nv[1, "is"], nv[4, "is"])      # moins de RU : plus de stress
  }
  expect_identical(nrow(sylvostation:::.biljou_ru(met, numeric(0), p)), 0L)
  # decoupage en blocs (chunk) : sans effet sur le resultat
  p <- list(lai_max = 6, forest_type = "broadleaved", budburst = 110, leaf_fall = 300)
  a <- sylvostation:::.biljou_cols(met, NULL, NULL, c(30, 60, 90, 120, 150), p, chunk = 2L)
  b <- sylvostation:::.biljou_cols(met, NULL, NULL, c(30, 60, 90, 120, 150), p)
  expect_identical(a, b)
  expect_error(sylvostation:::.biljou_cols(met, NULL, NULL, c(60, NA), p), "BILJOU")
})

test_that(".biljou_cols : r\u00e9\u00e9criture valable pour biljouR 0.1.0 seulement", {
  skip_if_not_installed("biljouR")
  expect_identical(as.character(utils::packageVersion("biljouR")), "0.1.0",
                   info = "biljouR a change : reverifier .biljou_cols() contre biljou_run() avant de mettre ce test a jour")
})

test_that(".biljou_cols : une colonne par couple (profil d'ETP, RU), comme une passe par couple", {
  skip_if_not_installed("biljouR")
  s <- safran12()
  sm <- s[s$LAMBX == 9640 & s$LAMBY == 23690, ]
  sm <- sm[order(sm$DATE), ]
  p <- list(lai_max = 6, forest_type = "broadleaved", budburst = 110, leaf_fall = 300)
  m1 <- sylvostation:::.meteo_topo(sm, rep(1, 12), 49, 150)
  m2 <- sylvostation:::.meteo_topo(sm, K_SUD, 49, 150)
  expect_false(isTRUE(all.equal(m1$pet, m2$pet)))
  PET <- cbind(m1$pet, m2$pet)
  r <- sylvostation:::.biljou_cols(m1, PET, c(1L, 2L, 2L, 1L), c(60, 60, 120, 120), p)
  att <- rbind(.biljou_ru_ref(m1, 60, p), .biljou_ru_ref(m2, 60, p),
               .biljou_ru_ref(m2, 120, p), .biljou_ru_ref(m1, 120, p))
  expect_equal(r, att, tolerance = 1e-12)
})

test_that(".maille_proche : memes mailles que la boucle de reference, hors grille en NA", {
  s <- safran12()
  m <- sylvostation:::.mailles_safran(s)
  set.seed(3)
  x <- c(runif(200, min(m$x) - 12000, max(m$x) + 12000), m$x)   # x = est (Lambert-93)
  y <- c(runif(200, min(m$y) - 12000, max(m$y) + 12000), m$y)   # y = nord
  v <- sylvostation:::.maille_proche(x, y, m)
  expect_identical(v, .maille_proche_ref(x, y, m))
  expect_true(anyNA(v[1:200]))                                   # des points hors grille
  expect_identical(tail(v, 12), m$maille)                        # un centre tombe dans sa maille
  expect_identical(sylvostation:::.maille_proche(numeric(0), numeric(0), m), character(0))
})

test_that("hydric_stress_grid : points directs = biljou_run", {
  skip_if_not_installed("biljouR")
  s <- safran12()
  m <- sylvostation:::.mailles_safran(s)
  a <- m[m$maille == "9560_23530", ]
  b <- m[m$maille == "9640_23530", ]
  # grille de 500 m couvrant deux mailles (x = est, y = nord), profils k varies
  k <- terra::rast(xmin = a$x - 1000, xmax = b$x + 1000, ymin = a$y - 1000, ymax = a$y + 1000,
                   resolution = 500, crs = "EPSG:2154", nlyrs = 12)
  set.seed(11)
  base <- runif(terra::ncell(k), 0.5, 1.5)
  terra::values(k) <- vapply(1:12, function(j) base * (1 + 0.1 * cos(j)), numeric(terra::ncell(k)))
  names(k) <- sprintf("k_%02d", 1:12)
  ru <- data.frame(maille = c(a$maille, b$maille), ru_mm = c(70, 130))
  h1 <- hydric_stress_grid(k, ru, s, n_controle = 3)
  expect_identical(sort(attr(h1, "ecart")$maille), sort(c(a$maille, b$maille)))
  # reference lente : meteo de la maille la plus proche (avant 033)
  # points precis : l'indice direct est celui de biljou_run (reference lente), a 1e-12 pres
  xy <- rbind(c(a$x + 300, a$y - 200), c(b$x - 900, b$y + 400))
  g <- sf::st_as_sf(data.frame(id = 1:2, x = xy[, 1], y = xy[, 2]),
                    coords = c("x", "y"), crs = 2154)
  g$loc_precision_m <- 5
  pr <- hydric_stress_grid(k, ru, s, points = g, interpolation = "proche")
  Kp <- terra::extract(k, xy)[, names(k)]
  for (i in 1:2) {
    mm <- list(a, b)[[i]]
    sm <- s[s$LAMBX == mm$LAMBX & s$LAMBY == mm$LAMBY, ]
    sm <- sm[order(sm$DATE), ]
    lat <- sf::st_coordinates(sf::st_transform(
      sf::st_as_sf(mm, coords = c("x", "y"), crs = 2154), 4326))[, 2]
    p <- list(lai_max = 6, forest_type = "broadleaved", budburst = 110, leaf_fall = 300)
    ref <- .biljou_ru_ref(sylvostation:::.meteo_topo(sm, as.numeric(Kp[i, ]), lat, 0),
                                         ru$ru_mm[i], p)
    expect_equal(pr$is_topo[i], unname(ref[1, "is"]), tolerance = 1e-12)
    expect_equal(pr$nj_topo[i], unname(ref[1, "nj"]), tolerance = 1e-12)
    ref1 <- .biljou_ru_ref(sylvostation:::.meteo_topo(sm, rep(1, 12), lat, 0),
                                          ru$ru_mm[i], p)
    expect_equal(pr$is_plat[i], unname(ref1[1, "is"]), tolerance = 1e-12)
  }
})

test_that("hydric_stress_grid (mission 054) : k = 1 donne l'ETP SAFRAN interpolee ; k module l'ETP par le rapport de Penman", {
  skip_if_not_installed("biljouR")
  s <- safran12()
  m <- sylvostation:::.mailles_safran(s)
  a <- m[m$maille == "9640_23690", ]
  c0 <- centre_maille_l93(9640, 23690)
  ru <- data.frame(maille = a$maille, ru_mm = 100)
  p <- list(lai_max = 6, forest_type = "broadleaved", budburst = 110, leaf_fall = 300)
  sm <- s[s$LAMBX == a$LAMBX & s$LAMBY == a$LAMBY, ]
  sm <- sm[order(sm$DATE), ]
  # (1) k = 1 partout : ETP de la carte = ETP SAFRAN, donc BILJOU sur la colonne ETP
  k1 <- grille_k(c0[1], c0[2], matrix(1, 4, 12))
  h1 <- hydric_stress_grid(k1, ru, s, n_controle = 0, interpolation = "proche",
                           etp_carte = "safran_rapport")
  expect_identical(attr(h1, "parametres")$etp_carte, "safran_rapport")
  met <- biljouR::safran_to_meteo(sm, cols = list(date = "DATE", rain_liq = "PRELIQ",
                                                  rain_sol = "PRENEI", pet = "ETP"))
  ref <- .biljou_ru_ref(met, 100, p)
  v1 <- terra::values(h1)
  expect_equal(unname(v1[, "is_topo"]), rep(unname(ref[1, "is"]), 4), tolerance = 1e-12)
  expect_equal(unname(v1[, "is_plat"]), rep(unname(ref[1, "is"]), 4), tolerance = 1e-12)
  # bilineaire au centre d'une maille : meme serie (poids 1 sur la maille)
  hb <- hydric_stress_grid(k1, ru, s, n_controle = 0, etp_carte = "safran_rapport")
  expect_equal(unname(terra::values(hb)[, "is_plat"]), rep(unname(ref[1, "is"]), 4), tolerance = 1e-9)
  # (2) k = 1,3 partout : ETP = ETP SAFRAN x Penman(k) / Penman(k = 1), jour par jour
  k13 <- grille_k(c0[1], c0[2], matrix(1.3, 4, 12))
  h13 <- hydric_stress_grid(k13, ru, s, n_controle = 0, interpolation = "proche",
                            etp_carte = "safran_rapport")
  lat <- sf::st_coordinates(sf::st_transform(sf::st_sfc(sf::st_point(c0), crs = 2154), 4326))[2]
  doy <- as.integer(format(as.Date(as.character(sm$DATE), "%Y%m%d"), "%j"))
  mois <- as.integer(substr(as.character(sm$DATE), 5, 6))
  pen <- function(kk) as.numeric(biljouR::penman_pet(
    tmean = sm$T, rg = sylvostation:::.ssi_mj(sm$SSI) * kk, wind = biljouR::wind_to_2m(sm$FF, 10),
    rh = sm$HU, doy = doy, latitude = lat, altitude = 0))
  met13 <- met
  rap <- pen(1.3) / pen(1)
  rap[!is.finite(rap)] <- 1                 # jour sans rayonnement ni ETP : rapport 1
  met13$pet <- sm$ETP * rap
  ref13 <- .biljou_ru_ref(met13, 100, p)
  v13 <- terra::values(h13)
  expect_equal(unname(v13[, "is_topo"]), rep(unname(ref13[1, "is"]), 4), tolerance = 1e-12)
  expect_equal(unname(v13[, "is_plat"]), rep(unname(ref[1, "is"]), 4), tolerance = 1e-12)
  expect_gt(v13[1, "is_topo"], v13[1, "is_plat"])        # plus de rayonnement : plus contraint
  # (3) retour a l'ancienne ETP possible ; colonne ETP absente : repli signale sur le Penman
  hp <- hydric_stress_grid(k13, ru, s, n_controle = 0, interpolation = "proche",
                           etp_carte = "penman")
  expect_identical(attr(hp, "parametres")$etp_carte, "penman")
  expect_false(isTRUE(all.equal(unname(terra::values(hp)[, "is_plat"]),
                                unname(v13[, "is_plat"]))))
  sans <- as.data.frame(s)
  sans$ETP <- NULL
  expect_warning(hs <- hydric_stress_grid(k13, ru, sans, n_controle = 0, interpolation = "proche",
                                      etp_carte = "safran_rapport"),
                 "ETP SAFRAN absente")
  expect_equal(terra::values(hs), terra::values(hp))
  expect_error(hydric_stress_grid(k13, ru, s, etp_carte = "autre"), "arg")
})

test_that("hydric_stress_grid (mission 054) : le defaut est penman, identique a l'explicite, different de safran_rapport", {
  skip_if_not_installed("biljouR")
  s <- safran12()
  c0 <- centre_maille_l93(9640, 23690)
  k <- grille_k(c0[1], c0[2], rbind(K_SUD, 1, 1, K_NORD))
  ru <- data.frame(maille = "9640_23690", ru_mm = 100)
  hd <- hydric_stress_grid(k, ru, s, n_controle = 0)
  hp <- hydric_stress_grid(k, ru, s, n_controle = 0, etp_carte = "penman")
  hr <- hydric_stress_grid(k, ru, s, n_controle = 0, etp_carte = "safran_rapport")
  expect_identical(attr(hd, "parametres")$etp_carte, "penman")
  expect_identical(terra::values(hd), terra::values(hp))      # strictement l'ancien calcul
  expect_false(isTRUE(all.equal(terra::values(hd)[, "is_plat"], terra::values(hr)[, "is_plat"])))
})


# ---- classe hydrique probabiliste (mission 056) ----------------------------------

test_that("hydric_stress_grid (mission 056) : les decalages de RU donnent l'Istress aux RU decalees, monotone", {
  skip_if_not_installed("biljouR")
  s <- safran12()
  c0 <- centre_maille_l93(9640, 23690)
  k <- grille_k(c0[1], c0[2], rbind(K_SUD, 1, 1, K_NORD))
  ru <- k[[1]]
  terra::values(ru) <- c(60, 80, 65, 100)
  dec <- c(-30, 0, 40)
  h <- hydric_stress_grid(k, ru, s, n_controle = 0, ru_decalages = dec)
  gq <- attr(h, "grad_quantiles")
  expect_s4_class(gq, "SpatRaster")
  expect_identical(names(gq), c("gq01", "gq02", "gq03"))
  v <- terra::values(gq)
  # le decalage 0 redonne la carte ponctuelle (meme table, meme interpolation)
  expect_equal(unname(v[, 2]), unname(terra::values(h)[, "grad_hydrique_carte"]), tolerance = 1e-12)
  # plus de RU : plus humide (gradient croissant), partout
  expect_true(all(v[, 1] < v[, 2] & v[, 2] < v[, 3]))
  # la RU decalee d'une cellule = la carte ponctuelle d'une RU egale (noeuds de 10 mm : exact)
  ru2 <- ru
  terra::values(ru2) <- c(30, 50, 35, 70)
  h2 <- hydric_stress_grid(k, ru2, s, n_controle = 0)
  expect_equal(unname(v[, 1]), unname(terra::values(h2)[, "grad_hydrique_carte"]), tolerance = 1e-9)
  # plancher : une RU decalee sous 10 mm est ramenee a 10 mm
  h3 <- hydric_stress_grid(k, ru, s, n_controle = 0, ru_decalages = c(-500, 0), ru_plancher = 10)
  ru3 <- ru
  terra::values(ru3) <- rep(10, 4)
  h4 <- hydric_stress_grid(k, ru3, s, n_controle = 0)
  expect_equal(unname(terra::values(attr(h3, "grad_quantiles"))[, 1]),
               unname(terra::values(h4)[, "grad_hydrique_carte"]), tolerance = 1e-9)
  # sans decalage : comportement d'avant (pas d'attribut)
  expect_null(attr(hydric_stress_grid(k, ru, s, n_controle = 0), "grad_quantiles"))
  expect_equal(terra::values(h)[, c("is_topo", "k_sv")],
               terra::values(hydric_stress_grid(k, ru, s, n_controle = 0))[, c("is_topo", "k_sv")],
               tolerance = 1e-12)
})

test_that("hydric_stress_grid (mission 056) : controles des decalages", {
  s <- safran12()
  c0 <- centre_maille_l93(9640, 23690)
  k <- grille_k(c0[1], c0[2], rbind(1, 1, 1, 1))
  ru <- data.frame(maille = "9640_23690", ru_mm = 100)
  expect_error(hydric_stress_grid(k, ru, s, ru_decalages = c(10, -10)), "croissant")
  expect_error(hydric_stress_grid(k, ru, s, ru_decalages = c(NA, 1)), "croissant")
  expect_error(hydric_stress_grid(k, ru, s, ru_decalages = 0:1, ru_plancher = -1), "ru_plancher")
  g <- sf::st_as_sf(data.frame(x = c0[1], y = c0[2]), coords = c("x", "y"), crs = 2154)
  g$loc_precision_m <- 5
  expect_error(hydric_stress_grid(k, ru, s, points = g, ru_decalages = 0:1), "grille")
})

test_that("ru_residual_law : quantiles des residus, calage a 80 % sur des plis sans fuite", {
  set.seed(42)
  n <- 1000
  cv <- list(predictions = data.frame(observe = 100 + rnorm(n, 0, 50), predit = 100, sd = 1,
                                      pli = rep(1:5, length.out = n)),
             plis = rep(1:5, length.out = n))
  loi <- ru_residual_law(cv, k = 19)
  expect_length(loi$decalages, 19)
  expect_false(is.unsorted(loi$decalages))
  expect_equal(loi$probs, (1:19 - 0.5) / 19)
  expect_equal(loi$decalages[10], unname(stats::median(cv$predictions$observe - 100)), tolerance = 1e-9)
  expect_gt(loi$couverture, 0.76)
  expect_lt(loi$couverture, 0.84)
  expect_equal(nrow(loi$calage), 5)
  expect_equal(sum(loi$calage$n), n)
  expect_error(ru_residual_law(cv, k = 2), "k")
  expect_error(ru_residual_law(list(predictions = data.frame(a = 1)), 9), "spatial_cv")
  expect_error(ru_residual_law(cv, niveau = 1.2), "niveau")
})

test_that("class_probabilities : somme 1, dans [0 ; 1], classe la plus probable, borne vers le haut", {
  b <- c(-31.01, -18.29, -9.56)
  g <- rbind(c(-40, -35, -32),              # H1 sure
             c(-40, -20, -5),               # H1, H2, H4 ou 3 classes
             c(-31.01, -18.29, -9.56),      # valeurs egales aux bornes : classes superieures
             c(-12, -12, -12),              # H3 sure
             c(NA, NA, NA))                 # hors carte
  p <- class_probabilities(g, b)
  expect_named(p, c("prob_H1", "prob_H2", "prob_H3", "prob_H4", "classe_h", "fiabilite_h",
                    "grad_hydrique_classe"))
  P <- as.matrix(p[1:4, 1:4])
  expect_equal(unname(rowSums(P)), rep(1, 4))
  expect_true(all(P >= 0 & P <= 1))
  expect_equal(p$classe_h, c(1L, 1L, 2L, 3L, NA))
  expect_equal(p$prob_H1[1], 1)
  expect_equal(unlist(p[2, 1:4], use.names = FALSE), c(1, 1, 0, 1) / 3 * c(1, 1, 0, 1))
  expect_equal(unlist(p[3, 1:4], use.names = FALSE), c(0, 1/3, 1/3, 1/3))   # valeur = borne : classe superieure
  expect_equal(p$fiabilite_h, c(1, 1/3, 1/3, 1, NA))
  expect_true(all(is.na(p[5, ])))
  # cellule a RU connue et etroite (tous les quantiles egaux) : retombe sur la classe ponctuelle
  g1 <- matrix(rep(c(-25, -15, -5, -35), each = 19), 4, 19, byrow = TRUE)
  q <- class_probabilities(g1, b)
  expect_equal(q$classe_h, findInterval(g1[, 1], b) + 1L)
  expect_equal(q$fiabilite_h, rep(1, 4))
  expect_equal(unname(rowSums(q[, 1:4])), rep(1, 4))
  expect_error(class_probabilities(g, c(2, 1)), "bornes")
})

test_that("class_probabilities : SpatRaster en Lambert-93, un point connu tombe dans la bonne cellule", {
  r <- terra::rast(xmin = 1015500, xmax = 1015600, ymin = 6793500, ymax = 6793600,
                   resolution = 50, crs = "EPSG:2154", nlyrs = 4)
  # 4 cellules (nord-ouest d'abord) ; 4 quantiles : -40 -> H1 ... 0 -> H4
  terra::values(r) <- rbind(c(-40, -40, -40, -40), c(-25, -25, -25, -25),
                            c(-12, -12, -12, -12), c(-12, -12, -5, -5))
  p <- class_probabilities(r, c(-31.01, -18.29, -9.56))
  expect_s4_class(p, "SpatRaster")
  expect_identical(names(p), c("prob_H1", "prob_H2", "prob_H3", "prob_H4", "classe_h", "fiabilite_h",
                              "grad_hydrique_classe"))
  # point (x = est, y = nord) dans la cellule du sud-est : moitie H3, moitie H4
  v <- terra::extract(p, cbind(1015575, 6793525))
  expect_equal(unname(unlist(v[, c("prob_H3", "prob_H4")])), c(0.5, 0.5))
  expect_equal(v$classe_h, 3L)                                                  # egalite : la plus seche
  v2 <- terra::extract(p, cbind(1015525, 6793575))                              # nord-ouest
  expect_equal(v2$classe_h, 1L)
  expect_identical(terra::crs(p, describe = TRUE)$code, "2154")
})


test_that("class_probabilities (mission 056) : egalite seche, humide ou mediane ; probabilites inchangees", {
  b <- c(-31.01, -18.29, -9.56)
  g <- rbind(c(-40, -20, -5),                 # H1, H2, H4 a egalite ; quantile central en H2
             c(-40, -40, -20, -5, -5) [1:3],  # H1 2/3, H2 1/3 : pas d'egalite
             c(-40, -40, -5))                 # H1 2/3 : pas d'egalite
  g <- g[c(1, 3), ]
  s <- class_probabilities(g, b, egalite = "seche")
  h <- class_probabilities(g, b, egalite = "humide")
  m <- class_probabilities(g, b, egalite = "mediane")
  expect_equal(s$classe_h, c(1L, 1L))
  expect_equal(h$classe_h, c(4L, 1L))         # sans egalite : la meme classe
  expect_equal(m$classe_h, c(2L, 1L))         # egalite : la classe du quantile central
  expect_equal(as.matrix(s[, 1:4]), as.matrix(h[, 1:4]))
  expect_equal(as.matrix(s[, 1:4]), as.matrix(m[, 1:4]))
  # classe du quantile central hors des ex aequo : la plus proche, puis la plus seche
  g5 <- matrix(c(-40, -40, -20, -5, -5), 1)    # H1 0,4 ; H2 0,2 ; H4 0,4 ; centre en H2
  expect_equal(class_probabilities(g5, b, egalite = "mediane")$classe_h, 1L)
  g5b <- matrix(c(-40, -40, -12, -5, -5), 1)   # centre en H3 : H4 plus proche que H1
  expect_equal(class_probabilities(g5b, b, egalite = "mediane")$classe_h, 4L)
  expect_equal(class_probabilities(g5b, b)$classe_h, 1L)           # defaut : seche
  expect_error(class_probabilities(g5, b, egalite = "autre"), "arg")
})

test_that("class_probabilities (mission 056) : le gradient de la classe reste dans les bornes de la classe", {
  b <- c(-31.01, -18.29, -9.56)
  set.seed(3)
  g <- t(apply(matrix(stats::rnorm(500 * 19, -20, 15), 500), 1, sort))
  for (eg in c("seche", "humide", "mediane")) {
    p <- class_probabilities(g, b, egalite = eg)
    lo <- c(-Inf, b)[p$classe_h]
    hi <- c(b, Inf)[p$classe_h]
    expect_true(all(p$grad_hydrique_classe >= lo & p$grad_hydrique_classe < hi))
    expect_equal(findInterval(p$grad_hydrique_classe, b) + 1L, p$classe_h)
  }
})

test_that("cablage hydric_proba -> types, fiabilite par type et parts (mission 056)", {
  b <- c(-31.01, -18.29, -9.56)
  # 4 cellules (nord-ouest d'abord) a 4 quantiles : H1 sure, H2 sure, H3/H4 a egalite, H3 sure
  r0 <- terra::rast(xmin = 1015500, xmax = 1015600, ymin = 6793500, ymax = 6793600,
                    resolution = 50, crs = "EPSG:2154", nlyrs = 4)
  terra::values(r0) <- rbind(rep(-40, 4), rep(-25, 4), c(-12, -12, -5, -5), rep(-12, 4))
  pr <- class_probabilities(r0, b)
  expect_equal(unname(terra::values(pr[["classe_h"]], mat = FALSE)), c(1L, 2L, 3L, 3L))
  cells <- 1:4
  grad <- data.frame(trophic = c(1, 1, 1, 1), hydric = terra::values(r0[[1]], mat = FALSE),
                     bioclim = c(0, 0, 0, 0))
  th <- list(trophic = 2, hydric = b, bioclim = 1)
  ty <- discretise(grad, th, classes = list(hydric = terra::values(pr[["classe_h"]], mat = FALSE)[cells]))
  expect_equal(ty$type, c("T1-H1-B1", "T1-H2-B1", "T1-H3-B1", "T1-H3-B1"))
  # fiabilite de la composante H du type : probabilite moyenne de SA classe H
  fh <- type_hydric_reliability(pr, cells, ty$type)
  expect_equal(unname(fh[c("T1-H1-B1", "T1-H2-B1", "T1-H3-B1")]), c(1, 1, mean(c(0.5, 1))))
  # type fusionne vers une autre classe H : la fiabilite est celle de la classe du type, pas de la cellule
  fm <- type_hydric_reliability(pr, cells, c("T1-H1-B1", "T1-H2-B1", "T1-H4-B1", "T1-H4-B1"))
  expect_equal(unname(fm["T1-H4-B1"]), mean(c(0.5, 0)))
  expect_error(type_hydric_reliability(pr, 1:3, "a"), "même longueur")
  # parts : esperance, classe la plus probable, placettes (GRECO et emprise)
  sh <- hydric_class_shares(pr, cells, b, c(-40, -25, -12, -5), c(-40, -40, -12, NA))
  expect_equal(sh$part_esperance, c(0.25, 0.25, 0.375, 0.125))
  expect_equal(sh$part_plus_probable, c(0.25, 0.25, 0.5, 0))
  expect_equal(sh$part_placettes_greco, rep(0.25, 4))
  expect_equal(sh$part_placettes_emprise, c(2/3, 0, 1/3, 0))
  expect_equal(sum(sh$part_esperance), 1)
  expect_equal(sh$n_placettes_emprise[1], 3L)
})
