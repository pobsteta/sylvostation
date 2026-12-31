synth_placettes <- function(n = 200) {
  withr::local_seed(4)
  d <- data.frame(id_placette = seq_len(n), source = "ifn", loc_precision_m = 700,
                  x = stats::runif(n, 700000, 760000), y = stats::runif(n, 6600000, 6660000),
                  coarse_a = stats::rnorm(n), trophic = 5,
                  coarse_litho_700m = sample(c("calcaire", "marne"), n, TRUE),
                  coarse_formation_700m = sample(c("f1", "f2"), n, TRUE))
  d$grad_ph <- 5 + 2 * d$coarse_a + stats::rnorm(n, sd = 0.2)   # prévisible
  d$grad_azote <- stats::rnorm(n, 5)                            # bruit pur
  sf::st_as_sf(d, coords = c("x", "y"), crs = 2154, remove = FALSE)
}
vars <- c("coarse_a", "coarse_litho_enc", "coarse_formation_enc")

test_that("les axes sont séparés et l'axe mal prédit n'est pas livré", {
  skip_if_not_installed("ranger")
  f <- fit_ph_azote(synth_placettes(), vars, block_size = 10000, num_trees = 100)
  expect_identical(f$validation$axe, c("ph", "azote"))
  expect_identical(f$validation$livre, c(TRUE, FALSE))
  expect_true(all(f$validation$seuil_r2 == 0.2))
  ref <- ph_reference(f, data.frame(id_placette = c(1L, 2L, 999L)))
  expect_identical(nrow(ref), 3L)
  expect_true(is.na(ref$ph[3]))
  expect_true(all(is.finite(ref$ph[1:2])))
})

test_that("ph_azote.tif ne porte que les axes livrés, et les bandes de départ ne bougent pas", {
  d <- withr::local_tempdir()
  r <- terra::rast(nrows = 4, ncols = 4, xmin = 0, xmax = 80, ymin = 0, ymax = 80,
                   crs = "EPSG:2154", vals = 1:16)
  v <- data.frame(axe = c("ph", "azote"), livre = c(TRUE, FALSE))
  f <- write_ph_azote(list(ph = r), v, d)
  expect_setequal(basename(f), c("ph_azote.tif", "ph_azote_validation.csv"))
  expect_identical(names(terra::rast(file.path(d, "ph_azote.tif"))), "ph")
  # plus rien de livrable : la carte périmée disparaît, la validation reste
  f <- write_ph_azote(list(), data.frame(axe = "ph", livre = FALSE), d)
  expect_false(file.exists(file.path(d, "ph_azote.tif")))
  expect_identical(basename(f), "ph_azote_validation.csv")
})
