# Mission 047 : un libelle lisible a cote du code de chaque type. Aucun nom ecologique :
# rang de la classe, sens et bornes seulement quand le code les etablit.

th_lib <- function() {
  th <- list(trophic = c(4, 5, 6), hydric = c(-30, -20), bioclim = 0)
  attr(th, "provisoire") <- TRUE
  th
}
sens_chaud <- list(sens = "plus haut = plus chaud (axe 1)")

test_that("read_type_vocabulary : table complète (n = 2 à 6) et mots changeables par fichier", {
  v <- read_type_vocabulary()
  expect_named(v, c("gradient", "nom", "n", "rang", "mot"))
  for (g in c("trophic", "hydric", "bioclim", "bioclim_sec")) {
    for (n in 2:6) expect_equal(sort(v$rang[v$gradient == g & v$n == n]), 1:n)
  }
  expect_equal(unique(v$nom[v$gradient == "trophic"]), "Richesse du sol (pH et azote r\u00e9unis, pas l'acidit\u00e9)")
  # un autre fichier change les mots sans toucher au code
  f <- tempfile(fileext = ".csv")
  w <- v
  w$mot[w$gradient == "trophic" & w$n == 4 & w$rang == 1] <- "famélique"
  utils::write.table(w, f, sep = ";", row.names = FALSE, fileEncoding = "UTF-8")
  l <- type_labels("T1-H1-B1", th_lib(), gradient_info(), vocabulary = read_type_vocabulary(f))
  expect_match(l$libelle_long, "famélique (1/4", fixed = TRUE)
  expect_error(read_type_vocabulary(tempfile()), "introuvable")
  writeLines("a;b", f)
  expect_error(read_type_vocabulary(f), "colonnes")
})

test_that("gradient_info : sens et unité établis seulement ; bioclimat lu dans l'axe", {
  gi <- gradient_info()
  expect_equal(gi$hydric$signe, -1)
  expect_equal(gi$hydric$mesure, "Istress moyen")
  expect_true(is.na(gi$bioclim$cle))  # sans axe : sens non établi
  d <- data.frame(coarse_p_etp_sv = c(100, 300, 500, 200), coarse_t_moy = c(10, 8, 6, 9))
  expect_equal(gradient_info(bioclim_axis = bioclim_axis(d))$bioclim$cle, "bioclim")
  expect_equal(gradient_info(bioclim_axis = bioclim_axis(d[, "coarse_p_etp_sv", drop = FALSE]))$bioclim$cle,
               "bioclim_sec")
  gr <- gradient_info("repli_ru")$hydric
  expect_equal(c(gr$signe, gr$mesure), c("1", "RU moyenne (mm)"))
})

test_that("type_labels : mot, rang k/n, moyenne de classe (Istress = -hydric), mention provisoire", {
  th <- th_lib()
  # une cellule par classe ; hydric -35 (< -30) : Istress 35, parmi les plus secs
  g <- data.frame(trophic = c(3, 4.5, 5.5, 7, 4.5, 4.5), hydric = c(-35, -25, -10, -25, -25, -25),
                  bioclim = c(-1, 1, 1, 1, 1, -1))
  gi <- gradient_info(bioclim_axis = sens_chaud)
  l <- type_labels(c("T1-H1-B2", "T2-H2-B1", "T4-H3-B1"), th, gi, gradients = g)
  expect_named(l, c("type", "libelle_court", "libelle_long", "libelle_statut"))
  expect_equal(l$libelle_court, c("T1-H1-B2 \u00b7 tr\u00e8s pauvre (1/4) \u00b7 faible (1/3) \u00b7 chaud et sec (2/2)",
                                  "T2-H2-B1 \u00b7 pauvre (2/4) \u00b7 moyenne (2/3) \u00b7 frais et humide (1/2)",
                                  "T4-H3-B1 \u00b7 riche (4/4) \u00b7 bonne (3/3) \u00b7 frais et humide (1/2)"))
  expect_match(l$libelle_long[1], "Richesse du sol (pH et azote r\u00e9unis, pas l'acidit\u00e9) : tr\u00e8s pauvre (1/4, indice moyen 3)", fixed = TRUE)
  expect_match(l$libelle_long[1], "Alimentation en eau : faible (1/3, Istress moyen 35)", fixed = TRUE)
  expect_match(l$libelle_long[1], "Climat : chaud et sec (2/2, score moyen 1)", fixed = TRUE)
  expect_match(l$libelle_long[3], "Alimentation en eau : bonne (3/3, Istress moyen 10)", fixed = TRUE)
  expect_true(all(l$libelle_statut == "provisoire, seuils par quantiles"))
  # sans `gradients` : pas de moyenne
  l0 <- type_labels("T1-H1-B2", th, gi)
  expect_false(grepl("moyen ", l0$libelle_long))
})

test_that("type_labels : un point de valeurs connues tombe dans la classe dite par le libellé", {
  th <- th_lib()
  g <- data.frame(trophic = 5.5, hydric = -35, bioclim = 1)
  d <- discretise(g, th)
  expect_equal(d$type, "T3-H1-B2")
  l <- type_labels(d$type, th, gradient_info(bioclim_axis = sens_chaud), gradients = g)
  expect_match(l$libelle_long, "moyenne (3/4, indice moyen 5,5)", fixed = TRUE)
  expect_match(l$libelle_long, "faible (1/3, Istress moyen 35)", fixed = TRUE)
})

test_that("type_labels sans sens établi dit seulement « classe k sur n », sans mot ni unité", {
  th <- th_lib()
  l <- type_labels("T2-H1-B1", th)  # info = NULL
  expect_match(l$libelle_long, "classe 2 sur 4", fixed = TRUE)
  expect_match(l$libelle_long, "classe 1 sur 3", fixed = TRUE)
  expect_false(grepl("Istress|indice|score|pauvre|faible|Richesse", l$libelle_long))
  expect_equal(l$libelle_court, "T2-H1-B1 \u00b7 2/4 \u00b7 1/3 \u00b7 1/2")
  # bioclimat sans axe : classe seulement, les autres gradients gardent leur mot
  l2 <- type_labels("T2-H1-B1", th, gradient_info())
  expect_match(l2$libelle_long, "gradient bioclim : classe 1 sur 2", fixed = TRUE)
  expect_match(l2$libelle_long, "faible (1/3", fixed = TRUE)
})

test_that("type_labels : type d'accueil d'une fusion le dit ; code illisible et NA gardés", {
  th <- th_lib()
  mg <- data.frame(de = c("T1-H1-B1", "T1-H1-B2"), vers = c("T1-H1-B2", "T1-H2-B2"))
  l <- type_labels(c("T1-H2-B2", "T1-H3-B2", "zzz", NA), th, merges = mg)
  expect_match(l$libelle_long[1], "r\u00e9unit aussi T1-H1-B1, T1-H1-B2 (fusion de type rare)",
               fixed = TRUE)
  expect_false(grepl("r\u00e9unit", l$libelle_long[2]))
  expect_equal(l$libelle_long[3], "zzz")
  expect_true(is.na(l$libelle_long[4]))
  expect_error(type_labels("T1-H1-B1", "x"), "liste nomm")
})

test_that("key_type_lines ajoute le libellé long des types de la clé", {
  k <- structure(list(tree = structure(list(), ylevels = c("A", "B", "C"))), class = "sylvo_key")
  lab <- data.frame(type = c("A", "B"), libelle_long = c("A · un", "B · deux"))
  l <- key_type_lines(k, lab)
  expect_equal(l[-(1:2)], c("  A · un", "  B · deux"))  # C sans libelle : absent
  expect_match(l[2], "provisoires, seuils par quantiles", fixed = TRUE)
  expect_equal(key_type_lines(NULL, lab), character())
  expect_equal(key_type_lines(k, NULL), character())
  expect_error(key_type_lines(k, data.frame(a = 1)), "libelle_long")
})

test_that("real_type_legend joint les libellés de type_labels()", {
  th <- list(trophic = 4.5, hydric = -25, bioclim = 0)
  leg <- data.frame(id = 1:2, type = c("T1-H1-B1", "T2-H2-B2"))
  l <- real_type_legend(leg, type_labels(leg$type, th, gradient_info()))
  expect_true(all(c("libelle_court", "libelle_long", "libelle_statut") %in% names(l)))
  expect_equal(l$type, leg$type)
  expect_match(l$libelle_long[2], "T2-H2-B2", fixed = TRUE)
  expect_error(real_type_legend(leg, data.frame(type = "x")), "type_labels")
})

test_that("write_outputs écrit les libellés dans legende_types.csv et les polygones de types.gpkg", {
  g <- terra::rast(nrows = 2, ncols = 2, xmin = 1007000, xmax = 1007050,
                   ymin = 6790000, ymax = 6790050, crs = "EPSG:2154")
  ty <- g
  terra::values(ty) <- c(1, 1, 2, 2)
  gr <- c(g, g, g)
  terra::values(gr) <- cbind(1:4, 4:1, rep(1:2, 2))
  names(gr) <- c("trophic", "hydric", "bioclim")
  th <- list(trophic = 2, hydric = 2, bioclim = 1)
  leg <- data.frame(id = 1:2, type = c("T1-H1-B1", "T2-H2-B2"))
  leg <- cbind(leg, type_labels(leg$type, th)[, -1])
  out <- tempfile("lib047")
  write_outputs(out, "D11", ty, leg, gr, tables = list(types = leg), synthetic = TRUE, cog = FALSE)
  csv <- utils::read.delim(file.path(out, "D11", "synth_legende_types.csv"), sep = ";",
                           encoding = "UTF-8")
  expect_true(all(c("libelle_court", "libelle_long", "libelle_statut") %in% names(csv)))
  p <- sf::st_read(file.path(out, "D11", "synth_types.gpkg"), layer = "types", quiet = TRUE)
  expect_equal(p$libelle_court[match("T2-H2-B2", p$type)], leg$libelle_court[2])
  expect_equal(sf::st_crs(p)$epsg, 2154L)
})
