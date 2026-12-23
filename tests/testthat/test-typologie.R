test_that("default_thresholds renvoie des seuils provisoires par quantiles", {
  s <- synth_typologie()
  th <- default_thresholds(s$gradients)
  expect_true(isTRUE(attr(th, "provisoire")))
  expect_equal(lengths(th), c(trophic = 3L, hydric = 3L, bioclim = 3L))
  expect_equal(unname(th$bioclim[2]), unname(stats::median(s$gradients$bioclim)))
  expect_match(attr(th, "source")[["trophic"]], "cellules")
  expect_equal(attr(th, "n")[["trophic"]], nrow(s$gradients))
  expect_error(default_thresholds(s$gradients, c(zzz = 3)), "absents")
})

test_that("discretise : classes aux seuils, seuil = classe supérieure, NA propagé", {
  g <- data.frame(trophic = c(0, 1, 1.0001, 5, NA), hydric = c(0, 0, 0, 0, 0))
  d <- discretise(g, list(trophic = c(1, 2), hydric = 5))
  expect_equal(d$trophic_cl, c(1L, 2L, 2L, 3L, NA))
  expect_equal(d$hydric_cl, rep(1L, 5))
  expect_equal(d$type, c("T1-H1", "T2-H1", "T2-H1", "T3-H1", NA))
  expect_false(attr(d, "provisoire"))
  expect_error(discretise(g, list(trophic = c(2, 1))), "croissants")
  expect_error(discretise(g, list(zzz = 1)), "absents")
})

test_that("discretise avec seuils par défaut est marquée provisoire et synthétique", {
  s <- synth_typologie()
  d <- discretise(s$gradients)
  expect_true(attr(d, "provisoire"))
  expect_true(attr(d, "synthetic"))
  expect_equal(nrow(d), nrow(s$gradients))
  expect_lte(length(unique(d$type)), 4 * 4 * 4)
})

test_that("merge_rare fusionne avec le voisin le plus proche et trace", {
  # T1-H1 (45), T2-H1 (45), T3-H1 (9), T1-H3 (1 cellule, rare)
  cl <- data.frame(trophic_cl = c(rep(1L, 45), rep(2L, 45), rep(3L, 9), 1L),
                   hydric_cl = c(rep(1L, 99), 3L))
  cl$type <- paste0("T", cl$trophic_cl, "-H", cl$hydric_cl)
  m <- merge_rare(cl, area_min = 0.05, n_min = 0)
  mg <- attr(m, "merges")
  expect_equal(nrow(mg), 1)
  expect_equal(mg$de, "T1-H3")
  expect_equal(mg$vers, "T1-H1")          # distance 2 contre sqrt(5), sqrt(8)
  expect_equal(mg$distance, 2)
  expect_equal(mg$motif, "surface")
  expect_equal(sum(m$type == "T1-H1"), 46)
  expect_equal(m$type_initial, cl$type)
  expect_true(attr(m, "provisoire"))
})

test_that("merge_rare : l'effectif des placettes déclenche la fusion", {
  cl <- data.frame(trophic_cl = rep(1:3, each = 50), hydric_cl = 1L)
  cl$type <- paste0("T", cl$trophic_cl, "-H1")
  plots <- c(rep("T1-H1", 20), rep("T2-H1", 20), rep("T3-H1", 3))
  m <- merge_rare(cl, area_min = 0.01, n_min = 15, plots = plots)
  mg <- attr(m, "merges")
  expect_equal(mg$de, "T3-H1")
  expect_equal(mg$vers, "T2-H1")
  expect_equal(mg$motif, "placettes")
  expect_true(all(attr(m, "plots")[41:43] == "T2-H1"))
  # rien ne tient : un seul type restant, pas de boucle infinie
  m2 <- merge_rare(cl, area_min = 0, n_min = 1000)
  expect_equal(length(unique(m2$type)), 1)
  expect_error(merge_rare(data.frame(a = 1)), "type")
})

test_that("merge_rare sans type rare ne change rien", {
  s <- synth_typologie()
  d <- discretise(s$gradients)
  m <- merge_rare(d, area_min = 0, n_min = 0)
  expect_equal(nrow(attr(m, "merges")), 0)
  expect_equal(m$type, d$type)
})

test_that("cluster_check retrouve 3 groupes nets et compare à la typologie", {
  skip_if_not_installed("cluster")
  s <- synth_typologie(n = 240)
  r <- cluster_check(s$gradients[, c("trophic", "hydric", "bioclim")], k = 2:6,
                     types = s$grp)
  expect_equal(r$k_best, 3L)
  expect_gt(r$ari, 0.9)
  expect_equal(nrow(r$silhouette), 5)
  expect_equal(length(r$clusters), 240)
  r2 <- cluster_check(s$gradients[, 1:3], k = 3, max_n = 100)
  expect_equal(length(r2$rows), 100)
})

test_that("indice de Rand ajusté : valeurs connues", {
  expect_equal(sylvostation:::.adjusted_rand(c(1, 1, 2, 2), c("a", "a", "b", "b")), 1)
  expect_equal(sylvostation:::.adjusted_rand(c(1, 1, 2, 2), c(1, 2, 1, 2)), -0.5)
})

# --- Mission 049 : couleurs des types --------------------------------------------------------
tous_types <- function() {
  g <- expand.grid(T = 1:4, H = 1:4, B = 1:4)
  sprintf("T%d-H%d-B%d", g$T, g$H, g$B)
}

test_that("type_colours : une couleur hexadécimale par type, ordre conservé, doublons identiques", {
  t <- c("T1-H1-B1", "T4-H3-B2", "T1-H1-B1")
  cl <- type_colours(t)
  expect_length(cl, 3L)
  expect_true(all(grepl("^#[0-9A-F]{6}$", cl)))
  expect_identical(cl[1], cl[3])
  expect_false(cl[1] == cl[2])
  expect_identical(type_colours(character(0)), character(0))
  # l'ordre suit celui des types : permuter les types permute les couleurs
  expect_identical(type_colours(rev(t)), rev(cl))
})

test_that("type_colours : les 64 codes possibles ont 64 couleurs distinctes", {
  cl <- type_colours(tous_types())
  expect_equal(length(unique(cl)), 64L)
})

# ecart de couleur (CIELAB) entre types, apres simulation de chaque vision
ecarts_vision <- function(cl) {
  vis <- list(normale = identity, deutan = colorspace::deutan, protan = colorspace::protan,
              tritan = colorspace::tritan)
  lapply(vis, function(f) as.matrix(stats::dist(methods::as(colorspace::hex2RGB(f(cl)), "LAB")@coords)))
}
min_ecart <- function(d, codes, voisins) {
  k <- do.call(rbind, lapply(strsplit(sub("T", "", codes), "[-HB]+"), as.integer))
  man <- as.matrix(stats::dist(k, method = "manhattan"))
  sel <- upper.tri(man) & (if (voisins) man == 1 else TRUE)
  vapply(d, function(m) min(m[sel]), numeric(1))
}
# les 25 types du run 048 (D11), mission 050
types_run048 <- c("T1-H1-B2", "T1-H2-B1", "T1-H2-B2", "T1-H3-B1", "T1-H3-B2", "T2-H1-B4", "T2-H2-B1",
                  "T2-H2-B2", "T2-H2-B3", "T2-H3-B1", "T2-H3-B2", "T3-H1-B3", "T3-H1-B4", "T3-H2-B2",
                  "T3-H2-B3", "T3-H3-B1", "T3-H3-B2", "T4-H1-B3", "T4-H1-B4", "T4-H2-B1", "T4-H2-B2",
                  "T4-H2-B3", "T4-H2-B4", "T4-H3-B2", "T4-H3-B3")

test_that("type_colours : types voisins separes d'au moins 10 (CIELAB) en vision normale, deutan, protan, tritan", {
  skip_if_not_installed("colorspace")
  d <- ecarts_vision(type_colours(types_run048))
  expect_true(all(min_ecart(d, types_run048, TRUE) >= 10))
  # deux types quelconques : au moins 7 dans les quatre visions (avant la mission 050 : 1,5 a 11,6)
  expect_true(all(min_ecart(d, types_run048, FALSE) >= 7))
})

test_that("type_colours : les 64 codes, types voisins separes d'au moins 9,5 dans les quatre visions", {
  skip_if_not_installed("colorspace")
  d <- ecarts_vision(type_colours(tous_types()))
  expect_true(all(min_ecart(d, tous_types(), TRUE) >= 9.5))
})

test_that("type_colours : plus sec = plus sombre, aussi en deutan (clarte moyenne par classe H, ecart >= 10)", {
  skip_if_not_installed("colorspace")
  g <- expand.grid(T = 1:4, H = 1:4, B = 1:4)
  cl <- type_colours(sprintf("T%d-H%d-B%d", g$T, g$H, g$B))
  for (f in list(identity, colorspace::deutan)) {
    ld <- methods::as(colorspace::hex2RGB(f(cl)), "LAB")@coords[, 1]
    expect_true(all(diff(as.numeric(tapply(ld, g$H, mean))) >= 10))
  }
})

test_that("type_colours : code illisible, repli sur la palette qualitative", {
  cl <- type_colours(c("A", "B", "A"))
  expect_identical(cl, unname(grDevices::hcl.colors(2, "Dark 3")[c(1, 2, 1)]))
})


test_that("discretise (mission 056) : classes imposees pour un gradient, les autres restent seuillees", {
  g <- data.frame(trophic = c(1, 5, 9), hydric = c(-40, -20, -5), bioclim = c(0, 0, 1))
  th <- list(trophic = c(3, 7), hydric = c(-31.01, -18.29, -9.56), bioclim = 0.5)
  base <- discretise(g, th)
  expect_equal(base$hydric_cl, c(1L, 2L, 4L))
  # la classe la plus probable remplace la classe du gradient continu ; le type suit
  d <- discretise(g, th, classes = list(hydric = c(2L, 2L, 3L)))
  expect_equal(d$hydric_cl, c(2L, 2L, 3L))
  expect_equal(d$trophic_cl, base$trophic_cl)
  expect_equal(d$bioclim_cl, base$bioclim_cl)
  expect_equal(d$type, c("T1-H2-B1", "T2-H2-B1", "T3-H3-B2"))
  # sans `classes` : comportement d'avant
  expect_identical(discretise(g, th, classes = NULL), base)
  # controles : gradient inconnu, longueur fausse, classe hors des bornes
  expect_error(discretise(g, th, classes = list(autre = 1:3)), "classes")
  expect_error(discretise(g, th, classes = list(hydric = 1:2)), "classes")
  expect_error(discretise(g, th, classes = list(hydric = c(1L, 2L, 5L))), "classes")
})
