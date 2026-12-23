# Mission 048 : bornes de classes calculees sur les placettes IFN de la GRECO.
# Jeux d'essai fabriques (synthetic = TRUE) : aucun reseau.

synth_placettes_greco <- function(n = 400, seed = 7) {
  set.seed(seed)
  data.frame(trophic = stats::rnorm(n, 4.5, 1), hydric = stats::rnorm(n, -25, 8),
             bioclim = stats::rnorm(n), synthetic = TRUE)
}

test_that("greco_thresholds : quartiles des placettes, strictement croissants, source et effectif", {
  p <- synth_placettes_greco()
  th <- greco_thresholds(p, source = "synth_placettes")
  expect_equal(lengths(th), c(trophic = 3L, hydric = 3L, bioclim = 3L))
  for (nm in names(th)) {
    expect_false(is.unsorted(th[[nm]], strictly = TRUE))
    expect_equal(th[[nm]], unname(stats::quantile(p[[nm]], 1:3 / 4, names = FALSE)))
  }
  expect_equal(attr(th, "n")[["hydric"]], 400L)
  expect_equal(attr(th, "source")[["trophic"]], "synth_placettes")
})

test_that("une placette de valeur connue tombe dans la bonne classe (quartile)", {
  # quartiles de 1:400 = 100.75, 200.5, 300.25
  p <- data.frame(trophic = 1:400, hydric = 1:400, bioclim = 1:400)
  th <- greco_thresholds(p)
  expect_equal(th$trophic, c(100.75, 200.5, 300.25))
  x <- data.frame(trophic = c(50, 100.75, 150, 250, 399), hydric = c(1, 100, 101, 300, 400),
                  bioclim = c(400, 1, 200, 201, 300.25))
  d <- discretise(x, th)
  expect_equal(d$trophic_cl, c(1L, 2L, 2L, 3L, 4L))   # valeur egale a une borne : classe superieure
  expect_equal(d$hydric_cl, c(1L, 1L, 2L, 3L, 4L))
  expect_equal(d$bioclim_cl, c(4L, 1L, 2L, 3L, 4L))
  expect_equal(d$type[1], "T1-H1-B4")
})

test_that("greco_thresholds refuse trop peu de placettes, bornes confondues, entrees fausses", {
  expect_error(greco_thresholds(synth_placettes_greco(20)), "placette\\(s\\) seulement")
  q <- synth_placettes_greco()
  q$trophic <- rep(c(1, 1, 1, 2), 100)  # valeurs identiques : bornes confondues
  expect_error(greco_thresholds(q), "strictement croissantes")
  expect_error(greco_thresholds(q[, -1]), "absents")
  expect_error(greco_thresholds(synth_placettes_greco(), c(4, 4, 4)), "nomm")
  r <- synth_placettes_greco()
  r$hydric[1:20] <- NA                # NA ecartes gradient par gradient
  expect_equal(attr(greco_thresholds(r), "n")[["hydric"]], 380L)
})

test_that("thresholds_table : gradient, bornes, source, nombre de placettes", {
  th <- greco_thresholds(synth_placettes_greco(), source = "synth_placettes")
  tb <- thresholds_table(th)
  expect_equal(names(tb), c("gradient", "n_classes", "bornes", "source", "n_placettes"))
  expect_equal(tb$gradient, c("trophic", "hydric", "bioclim"))
  expect_equal(tb$n_classes, rep(4L, 3))
  expect_equal(lengths(strsplit(tb$bornes, " | ", fixed = TRUE)), rep(3L, 3))
  expect_equal(tb$n_placettes, rep(400L, 3))
  tb2 <- thresholds_table(default_thresholds(synth_placettes_greco()))
  expect_match(tb2$source, "cellules")
  expect_error(thresholds_table(1), "liste")
})

test_that("type_labels : le statut dit la source des bornes, le vocabulaire n = 4 suit", {
  p <- synth_placettes_greco()
  th <- greco_thresholds(p, source = "placettes IFN de la GRECO D")
  l <- type_labels("T1-H4-B2", th, gradient_info(), gradients = p[, 1:3])
  expect_equal(l$libelle_statut, "provisoire, quartiles des placettes IFN de la GRECO")
  expect_match(l$libelle_court, "(1/4)", fixed = TRUE)
  expect_match(l$libelle_court, "bonne (4/4)", fixed = TRUE)
  l2 <- type_labels("T1-H1-B1", default_thresholds(p), gradient_info(), gradients = p[, 1:3])
  expect_equal(l2$libelle_statut, "provisoire, seuils par quantiles")
})

test_that("greco_plot_values : prediction hors sac du trophique, indices calcules ailleurs", {
  skip_if_not_installed("ranger")
  set.seed(3)
  n <- 120
  d <- sf::st_as_sf(data.frame(
    id_placette = paste0("P", seq_len(n)), x = stats::runif(n, 8e5, 9e5),
    y = stats::runif(n, 68e5, 69e5), trophic = stats::rnorm(n), coarse_v1 = stats::rnorm(n),
    hydric = stats::rnorm(n), bioclim = stats::rnorm(n), synthetic = TRUE),
    coords = c("x", "y"), crs = 2154, remove = FALSE)
  d$trophic <- d$trophic + d$coarse_v1
  d$trophic[5] <- NA
  m <- suppressWarnings(fit_gradient(d, "trophic", "coarse_v1", points_source = "ifn",
                                     num_trees = 50, seed = 1))
  v <- suppressWarnings(greco_plot_values(d, m, d))
  expect_equal(nrow(v), n)
  expect_true(is.na(v$trophic[5]))                 # placette hors modele : NA, pas inventee
  expect_equal(v$hydric, d$hydric)
  expect_equal(v$bioclim, d$bioclim)
  expect_equal(v$trophic[m$rows], as.numeric(m$fit$predictions))
  expect_error(greco_plot_values(d, "zzz", d), "ranger")
})
