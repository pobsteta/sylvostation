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
  skip_on_cran()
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

# Evalue les definitions du modele dont le nom est donne (fonctions commencant en tete de ligne).
charger_fonctions <- function(noms) {
  q <- strsplit(lire_qmd(), "\n", fixed = TRUE)[[1]]
  e <- new.env()
  for (n in noms) {
    i <- grep(paste0("^", n, " <- function"), q)
    expect_length(i, 1L)
    j <- if (grepl("\\}$", q[i])) i else i + which(q[i:length(q)] == "}")[1] - 1L
    eval(parse(text = q[i:j], encoding = "UTF-8"), e)
  }
  e
}

test_that("le modele pose les titres des cartes en panneaux avec titre_carte()", {
  q <- lire_qmd()
  expect_match(q, "titre_carte <- function(titre, r)", fixed = TRUE)
  # plus de titre natif de terra (qui recouvrait l'etiquette haute de l'axe y)
  expect_false(grepl("terra::plot(r, main = titre", q, fixed = TRUE))
  expect_match(q, "titre_carte(titre, r)", fixed = TRUE)
  expect_match(q, "titre_carte(paste(\"Applicabilit", fixed = TRUE)
})

test_that("pos_titre() part du bord haut reel du raster, pas de par('usr'), dans un panneau haut", {
  e <- charger_fonctions("pos_titre")
  # carte 15 km x 15 km (x = est, y = nord, Lambert-93) dans un panneau plus haut que large
  r <- terra::rast(nrows = 4, ncols = 4, xmin = 1007000, xmax = 1022000,
                   ymin = 6790000, ymax = 6805000, crs = "EPSG:2154", vals = 1:16)
  grDevices::png(tempfile(fileext = ".png"), 200, 600)
  on.exit(grDevices::dev.off(), add = TRUE)
  terra::plot(r, main = "", mar = c(3, 4.6, 3, 5))
  usr <- graphics::par("usr")
  # la zone de trace garde les proportions : son bord haut n'est PAS celui de la carte
  expect_gt(usr[4], 6805000 + 1000)
  p <- e$pos_titre(r)
  expect_equal(unname(p[["x"]]), 1014500)            # centre est de la carte
  expect_gt(p[["y"]], 6805000)                       # au-dessus du bord haut reel
  expect_lt(p[["y"]], 6805000 + 0.1 * 15000)         # et collee a lui
  expect_lt(p[["y"]], usr[4])                        # donc plus bas que usr[4]
})

test_that("nom_gradient() donne les noms francais des libelles 047, sans changer les couches", {
  e <- charger_fonctions(c("nom_gradient", "minuscule1"))
  expect_equal(e$nom_gradient("trophic"), "Richesse du sol (trophique)")
  expect_equal(e$nom_gradient("hydric"), "Alimentation en eau (hydrique)")
  expect_equal(e$nom_gradient("bioclim"), "Climat (bioclimat)")
  expect_equal(e$nom_gradient("aoa_trophic"), "Richesse du sol (trophique)")
  expect_equal(e$nom_gradient("sd_cv_hydric"), "Alimentation en eau (hydrique)")
  expect_equal(e$nom_gradient("autre"), "autre")
  expect_equal(e$minuscule1(e$nom_gradient("trophic")), "richesse du sol (trophique)")
})

test_that("barre_echelle() : une seule etiquette (pas de '01000'), fond dans la carte", {
  e <- charger_fonctions("barre_echelle")
  r <- terra::rast(nrows = 4, ncols = 4, xmin = 1007000, xmax = 1022000,
                   ymin = 6790000, ymax = 6805000, crs = "EPSG:2154", vals = 1:16)
  grDevices::png(tempfile(fileext = ".png"), 600, 400)
  on.exit(grDevices::dev.off(), add = TRUE)
  terra::plot(r, main = "")
  expect_no_error(e$barre_echelle(r, 1000))
  q <- lire_qmd()
  expect_false(grepl("terra::sbar", q, fixed = TRUE))
  expect_match(q, "paste0(format(d, trim = TRUE), \" m\")", fixed = TRUE)
  # le fond blanc (donc l'etiquette) commence a l'interieur de la carte : x0 - (demi - d/2) >= xmin
  expect_match(q, "demi - d / 2", fixed = TRUE)
})

test_that("fichiers_modele_rapport() renvoie les deux fichiers ou s'arrete clairement", {
  skip_if(!nzchar(racine_depot()), "_targets.R absent (paquet installe)")
  q <- readLines(file.path(racine_depot(), "_targets.R"), encoding = "UTF-8", warn = FALSE)
  i <- grep("^fichiers_modele_rapport <- function", q)
  j <- i + which(q[i:length(q)] == "}")[1] - 1L
  e <- new.env()
  eval(parse(text = q[i:j], encoding = "UTF-8"), e)
  expect_length(e$fichiers_modele_rapport(), 2L)
  # modele introuvable : arret clair
  environment(e$fichiers_modele_rapport) <- list2env(
    list(system.file = function(...) ""), parent = globalenv())
  expect_error(e$fichiers_modele_rapport(), "Modele du rapport introuvable")
})
