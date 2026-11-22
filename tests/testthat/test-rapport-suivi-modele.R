# Mission 051 : la cible `rapport` suit son modele (rapport.qmd, rendre_rapport.R) et les
# titres des cartes en panneaux ne recouvrent plus les axes. Aucun reseau, aucun rendu Quarto.

racine_depot <- function() {
  f <- testthat::test_path("..", "..", "_targets.R")
  if (file.exists(f)) normalizePath(dirname(f)) else ""
}

lire_qmd <- function() {
  paste(readLines(system.file("rapport", "rapport.qmd", package = "sylvostation"),
                  encoding = "UTF-8", warn = FALSE), collapse = "\n")
}

test_that("_targets.R declare une cible fichier du modele dont depend rapport", {
  skip_if(!nzchar(racine_depot()), "_targets.R absent (paquet installe)")
  src <- paste(readLines(file.path(racine_depot(), "_targets.R"), encoding = "UTF-8",
                         warn = FALSE), collapse = "\n")
  expect_match(src, 'tar_target(rapport_modele_fichiers, fichiers_modele_rapport(), format = "file")',
               fixed = TRUE)
  # la cible rapport cite la cible fichier (dependance suivie par targets)
  i <- regexpr("tar_target(rapport, {", src, fixed = TRUE)
  expect_true(i > 0)
  expect_match(substr(src, i, i + 400), "rapport_modele_fichiers", fixed = TRUE)
})

test_that("les fichiers du modele existent, avec le paquet charge par load_all comme installe", {
  f <- system.file("rapport", c("rapport.qmd", "rendre_rapport.R"), package = "sylvostation")
  expect_length(f, 2L)
  expect_true(all(file.exists(f)))
})

test_that("un changement du modele rend `rapport` perime (tar_outdated), tar_make le remet a jour", {
  skip_if_not_installed("targets")
  withr::local_envvar(TAR_ASK = "false")
  proj <- withr::local_tempdir()
  dir.create(file.path(proj, "inst", "rapport"), recursive = TRUE)
  modele <- file.path(proj, "inst", "rapport", "rapport.qmd")
  rendu <- file.path(proj, "inst", "rapport", "rendre_rapport.R")
  writeLines("version 1", modele)
  writeLines("rendre <- 1", rendu)
  # meme structure que _targets.R : cible fichier du modele, `rapport` en dependance
  writeLines(c(
    "library(targets)",
    "tar_option_set(packages = character(0))",
    "list(",
    "  tar_target(outputs, 1),",
    sprintf("  tar_target(rapport_modele_fichiers, c(%s, %s), format = \"file\"),",
            deparse(modele), deparse(rendu)),
    "  tar_target(rapport, { outputs; rapport_modele_fichiers; 'rendu' })",
    ")"), file.path(proj, "_targets.R"))
  withr::with_dir(proj, {
    targets::tar_make(callr_function = NULL, reporter = "silent")
    expect_length(targets::tar_outdated(callr_function = NULL), 0L)
    Sys.sleep(1.1)  # horodatage du fichier different
    writeLines("version 2", modele)
    out <- targets::tar_outdated(callr_function = NULL)
    expect_true("rapport" %in% out)
    expect_true("rapport_modele_fichiers" %in% out)
    targets::tar_make(callr_function = NULL, reporter = "silent")
    expect_false("rapport" %in% targets::tar_outdated(callr_function = NULL))
    # le script de rendu est suivi lui aussi
    Sys.sleep(1.1)
    writeLines("rendre <- 2", rendu)
    expect_true("rapport" %in% targets::tar_outdated(callr_function = NULL))
  })
})

test_that("le modele pose les titres des cartes en panneaux avec titre_carte()", {
  q <- lire_qmd()
  expect_match(q, "titre_carte <- function(titre)", fixed = TRUE)
  # plus de titre natif de terra (qui recouvrait l'etiquette haute de l'axe y)
  expect_false(grepl("terra::plot(r, main = titre", q, fixed = TRUE))
  expect_false(grepl('terra::plot(a, main = paste("Applicabilit', q, fixed = TRUE))
  expect_match(q, "titre_carte(titre)", fixed = TRUE)
  expect_match(q, 'titre_carte(paste("Applicabilit', fixed = TRUE)
})

test_that("titre_carte() pose le titre au-dessus du bord haut de la carte (Lambert-93)", {
  q <- strsplit(lire_qmd(), "\n", fixed = TRUE)[[1]]
  i <- grep("^titre_carte <- function", q)
  j <- i + which(q[(i + 1):length(q)] == "}")[1]
  e <- new.env()
  eval(parse(text = q[i:j], encoding = "UTF-8"), e)
  # carte synthetique 4 x 4 de 25 m (x = est, y = nord)
  r <- terra::rast(nrows = 4, ncols = 4, xmin = 1007000, xmax = 1007100,
                   ymin = 6790000, ymax = 6790100, crs = "EPSG:2154", vals = 1:16)
  grDevices::png(tempfile(fileext = ".png"), 400, 300)
  on.exit(grDevices::dev.off(), add = TRUE)
  terra::plot(r, main = "", mar = c(3, 3, 3, 5))
  u <- graphics::par("usr")
  expect_no_error(e$titre_carte("Titre test"))
  # le titre est pose a y = bord haut + 3,5 % de la hauteur : au-dessus de la carte, centre en x
  expect_gt(u[4] + 0.035 * (u[4] - u[3]), 6790100)
  expect_equal(mean(u[1:2]), 1007050, tolerance = 1)
})
