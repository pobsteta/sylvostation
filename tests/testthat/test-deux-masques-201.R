# Mission 201 : deux masques (apprentissage MHC > 5 m, application = fichier fourni), ADR 0009.
# Jeux d'essai synthetiques (synthetic = TRUE), aucun telechargement.

masque_synth <- function(vals) {
  g <- build_grid(c(xmin = 846000, ymin = 6686000, xmax = 846100, ymax = 6686100), 50)  # 2 x 2
  m <- terra::rast(g, nlyrs = 1, vals = vals)
  names(m) <- "foret"
  m
}

test_that("learning_cells : sans masque d'apprentissage, toutes les cellules (resultat identique)", {
  cells <- data.frame(cell = 1:4, trophic = c(1, 2, 3, 4), synthetic = TRUE)
  expect_identical(learning_cells(cells, NULL), cells)
  # masque d'apprentissage = masque d'application : memes cellules, memes seuils
  m <- masque_synth(c(1, 1, 1, 1))
  expect_identical(learning_cells(cells, m), cells)
  th <- c(trophic = 4L)
  expect_identical(default_thresholds(cells["trophic"], th), default_thresholds(learning_cells(cells, m)["trophic"], th))
})

test_that("learning_cells : seules les cellules du MHC > 5 m servent aux seuils", {
  cells <- data.frame(cell = 1:4, trophic = c(1, 2, 3, 100), hydric = c(1, 2, 3, 100))
  m <- masque_synth(c(1, 1, 1, NA))      # la 4e cellule est hors du masque d'apprentissage
  ap <- learning_cells(cells, m)
  expect_equal(ap$cell, 1:3)
  n <- c(trophic = 2L, hydric = 2L)
  expect_false(isTRUE(all.equal(default_thresholds(cells[c("trophic", "hydric")], n),
                                default_thresholds(ap[c("trophic", "hydric")], n))))
  # la cellule 4 reste typee par les seuils appris (jamais retiree)
  t <- discretise(cells[c("trophic", "hydric")], default_thresholds(ap[c("trophic", "hydric")], n))
  expect_false(anyNA(t$type))
})

test_that("learned_range et flag_out_of_domain : l'extrapolation est signalee, jamais comblee", {
  appris <- data.frame(trophic = c(-1, 0, 1), hydric = c(0, 5, 10))
  d <- learned_range(appris)
  expect_equal(d["min", "trophic"], -1)
  expect_equal(d["max", "hydric"], 10)
  nouv <- data.frame(trophic = c(0, 2, 0, NA), hydric = c(5, 5, -3, 20))
  f <- flag_out_of_domain(nouv, d)
  expect_equal(nrow(f), 4L)
  expect_equal(f$extrapole, c(FALSE, TRUE, TRUE, TRUE))
  expect_equal(f$hors_trophic, c(FALSE, TRUE, FALSE, NA))
  expect_error(learned_range(appris[0, ]), "Aucune cellule")
  expect_error(flag_out_of_domain(nouv["trophic"], d), "absents")
})

test_that("evidence_table_real : la ligne 9 dit les deux masques et la part hors apprentissage", {
  base <- list(offline = TRUE, ser_code = "D11", n_tiles = 1, n_ifn = 100, gnss = FALSE,
               reference = FALSE, forest_mask = TRUE, n_cells = 20000, n_foret = 20000,
               forest_fichier = "forest_mask.gpkg", forest_couche = "forest_mask",
               n_apprentissage = 15000, n_mhc_hors_masque = 9232, n_hors_apprentissage = 5000, n_extrapolees = 4)
  e <- evidence_table_real(base)
  d <- e$detail[startsWith(e[[1]], "9.")]
  expect_match(d, "masque d'APPLICATION", fixed = TRUE)
  expect_match(d, "RECOUVREMENT du MHC > 5 m", fixed = TRUE)
  expect_match(d, "haies, parcs, jardins", fixed = TRUE)
  expect_match(d, "5\u00a0000 sur 20\u00a0000", fixed = TRUE)
  expect_match(d, "15\u00a0000 cellule(s) d'apprentissage", fixed = TRUE)
  expect_match(d, "9\u00a0232 cellule(s) au MHC", fixed = TRUE)
  expect_match(d, "25,0\u00a0%", fixed = TRUE)
  expect_match(d, "dont 4 ont un gradient hors", fixed = TRUE)
  e1 <- evidence_table_real(c(base[setdiff(names(base), "n_extrapolees")], list(n_extrapolees = 1)))
  expect_match(e1$detail[startsWith(e1[[1]], "9.")], "dont 1 a un gradient hors", fixed = TRUE)
  # sans fichier : la ligne ne parle pas de deux masques
  e0 <- evidence_table_real(base[setdiff(names(base), c("forest_fichier", "forest_couche"))])
  expect_false(grepl("APPLICATION", e0$detail[startsWith(e0[[1]], "9.")], fixed = TRUE))
})
