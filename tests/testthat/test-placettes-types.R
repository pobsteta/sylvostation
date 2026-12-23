p <- data.frame(id_placette = c("synth_1", "synth_2", "synth_3", "synth_4"),
                CAMPAGNE = 2020, IDP = 1:4, SER = c("C20", "C30", "C20", "C20"), GRECO = "C",
                retenu = c(TRUE, TRUE, TRUE, FALSE), synthetic = TRUE)
g <- data.frame(id_placette = c("synth_2", "synth_1"), trophic = c(6, 3), hydric = c(-10, -50))
th <- list(trophic = c(4, 6), hydric = -30)
av <- data.frame(id_placette = c("synth_1", "synth_2"), type = c("T1-H1", "T3-H2"))
ap <- data.frame(id_placette = c("synth_1", "synth_2"), type = c("T1-H1", "T2-H2"))

test_that("plot_types_table : une ligne par placette retenue, classes et types", {
  x <- plot_types_table(p, g, th, av, ap, training_ids = "synth_1", version = "0")
  expect_named(x, c("id_placette", "campagne", "idp", "ser", "greco", "trophic", "hydric",
                    "trophic_cl", "hydric_cl", "type_avant_fusion", "type", "retenu",
                    "source_trophic", "apprentissage_trophique", "sylvostation_version"))
  expect_equal(x$id_placette, c("synth_1", "synth_2", "synth_3"))
  # valeur egale a un seuil : classe superieure
  expect_equal(x$trophic_cl, c(1L, 3L, NA))
  expect_equal(x$hydric_cl, c(1L, 2L, NA))
  expect_equal(x$type_avant_fusion, c("T1-H1", "T3-H2", NA))
  expect_equal(x$type, c("T1-H1", "T2-H2", NA))
  expect_equal(x$source_trophic, c("flore_observee", "flore_observee", "aucune"))
  expect_equal(x$apprentissage_trophique, c(TRUE, FALSE, FALSE))
  expect_error(plot_types_table(p[-4], g, th, av, ap, "synth_1"), "SER")
})

test_that("thresholds_table : bornes en pleine precision", {
  b <- c(1 / 3, 2 / 3)
  x <- thresholds_table(list(trophic = b), source = "essai")
  expect_equal(x$n_classes, 3L)
  expect_identical(as.numeric(strsplit(x$bornes, " | ", fixed = TRUE)[[1]]), b)
  expect_error(thresholds_table(list(), "essai"), "seuils")
})
