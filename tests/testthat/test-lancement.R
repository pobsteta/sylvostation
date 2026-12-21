test_that("check_station_prereqs : chaque prerequis manquant donne une erreur classee", {
  expect_error(check_station_prereqs(file.path(tempdir(), "absent_316")),
               class = "sylvostation_prerequis_depot")
  vide <- tempfile(); dir.create(vide)
  expect_error(check_station_prereqs(vide), class = "sylvostation_prerequis_script")
  d <- faire_depot_jouet()
  expect_error(check_station_prereqs(d, "nexiste.yml"), class = "sylvostation_prerequis_config")
  writeLines("pas: [une config", file.path(d, "mauvaise.yml"))
  expect_error(check_station_prereqs(d, "mauvaise.yml"), class = "sylvostation_prerequis_config")
  # SYLVIGENESE_DIR lu par la config (directement ou par `base`)
  writeLines(c('ser_code: "C20"', 'out_dir: "${SYLVIGENESE_DIR}/x"'), file.path(d, "syl.yml"))
  withr::with_envvar(c(SYLVIGENESE_DIR = NA), {
    expect_error(check_station_prereqs(d, "syl.yml"), class = "sylvostation_prerequis_sylvigenese")
    writeLines(c("base: syl.yml"), file.path(d, "fils.yml"))
    expect_error(check_station_prereqs(d, "fils.yml"), class = "sylvostation_prerequis_sylvigenese")
  })
  withr::with_envvar(c(SYLVIGENESE_DIR = file.path(tempdir(), "pas_la_316")), {
    expect_error(check_station_prereqs(d, "syl.yml"), class = "sylvostation_prerequis_sylvigenese")
  })
  expect_s3_class(tryCatch(check_station_prereqs(vide), error = identity), "sylvostation_prerequis")
})

test_that("check_station_prereqs : GRASS et reseau sont dits, pas exiges, rien n'est telecharge", {
  d <- faire_depot_jouet()
  r <- check_station_prereqs(d)
  expect_identical(r$depot, normalizePath(d, winslash = "/"))
  expect_false(r$reseau_requis)  # demo: true
  writeLines(c("base: config.yml", "demo: false", "offline: false"), file.path(d, "ligne.yml"))
  expect_true(check_station_prereqs(d, "ligne.yml")$reseau_requis)
  withr::with_path(character(0), action = "replace", {
    expect_false(check_station_prereqs(d)$grass)
    expect_true(any(grepl("GRASS", check_station_prereqs(d)$avertissements)))
  })
})

test_that("run_station rend sortie, ser, contrat, duree_s sans toucher au dossier courant", {
  d <- faire_depot_jouet()
  avant <- getwd(); env <- Sys.getenv("SYLVOSTATION_CONFIG", NA)
  r <- run_station(d, "config.yml", store = file.path(tempfile("magasin_")), reporter = "silent")
  expect_identical(getwd(), avant)
  expect_identical(Sys.getenv("SYLVOSTATION_CONFIG", NA), env)
  expect_identical(r$ser, "C20")
  expect_identical(r$sortie, normalizePath(file.path(d, "sorties", "C20"), winslash = "/"))
  expect_true(file.exists(r$contrat))
  expect_match(basename(r$contrat), "station-gradients.json")
  expect_gte(r$duree_s, 0)
})

test_that("run_station : contrat non ecrit -> NA et raison lue a la ligne 16 bis", {
  d <- faire_depot_jouet(contrat = FALSE, ser = "D11")
  r <- run_station(d, store = tempfile("magasin_"), reporter = "silent")
  expect_identical(r$ser, "D11")
  expect_true(is.na(r$contrat))
  expect_match(attr(r$contrat, "raison"), "axe bioclim absent")
})

test_that("run_station : erreur de prerequis avant tout calcul", {
  expect_error(run_station(tempfile(), store = tempfile()), class = "sylvostation_prerequis_depot")
})

test_that("station_progress : lecture seule, avant et apres le calcul", {
  s <- tempfile("magasin_")
  expect_identical(station_progress(s)$etat, "absent")
  d <- faire_depot_jouet()
  run_station(d, store = s, reporter = "silent")
  p <- station_progress(s)
  expect_identical(p$etat, "termine")
  expect_identical(p$terminees, p$total)
  expect_equal(p$part, 1)
  expect_identical(p$derniere, "sortie")
  expect_length(p$erreurs, 0)
})

test_that("station_progress : une cible en erreur est dite", {
  d <- faire_depot_jouet()
  writeLines(c("library(targets)", "list(tar_target(a, 1), tar_target(b, stop('boum')))"),
             file.path(d, "_targets.R"))
  s <- tempfile("magasin_")
  expect_error(run_station(d, store = s, reporter = "silent"))
  p <- station_progress(s)
  expect_identical(p$etat, "erreur")
  expect_identical(p$erreurs, "b")
})

test_that("annulation : un magasin interrompu reste relisable et le relancement reprend", {
  skip_if_not_installed("callr")
  skip_if_not(file.exists(testthat::test_path("..", "..", "DESCRIPTION")), "paquet source absent")
  src <- normalizePath(testthat::test_path("..", ".."))
  d <- faire_depot_jouet(lent = TRUE)
  s <- tempfile("magasin_")
  p <- callr::r_bg(function(src, d, s) {
    Sys.setenv(TAR_ASK = "false")
    pkgload::load_all(src, quiet = TRUE)
    sylvostation::run_station(d, store = s, reporter = "silent")
  }, args = list(src = src, d = d, s = s), stderr = "2>&1")
  on.exit(if (p$is_alive()) p$kill(), add = TRUE)  # NOTRE processus, par son identifiant
  t0 <- Sys.time()
  repeat {  # on attend que `a` et `b` soient finies et `c_lente` en cours
    pr <- station_progress(s)
    if (pr$terminees >= 2L && "c_lente" %in% pr$en_cours) break
    if (!p$is_alive() || difftime(Sys.time(), t0, units = "secs") > 90) break
    Sys.sleep(0.3)
  }
  expect_true(p$is_alive())
  expect_identical(station_progress(s)$etat, "en_cours")
  p$kill(); p$wait(5000)
  # interrompu : le magasin se relit
  pi <- station_progress(s)
  expect_true(pi$terminees >= 2L)
  expect_false(pi$etat == "termine")
  expect_no_error(targets::tar_meta(store = s))
  # a et b ont tourne une fois et ne sont pas perimees avant le relancement
  expect_identical(readLines(file.path(d, "executions.txt")), c("a", "b"))
  perimees <- withr::with_dir(d, withr::with_envvar(c(SYLVOSTATION_CONFIG = file.path(d, "config.yml")),
    targets::tar_outdated(script = file.path(d, "_targets.R"), store = s, callr_function = NULL)))
  expect_false(any(c("a", "b") %in% perimees))
  expect_true("c_lente" %in% perimees)
  # relancement sans `lent` : reprend, a et b ne sont pas refaites
  writeLines(sub("lent: true", "lent: false", readLines(file.path(d, "config.yml"))),
             file.path(d, "config.yml"))
  r <- run_station(d, store = s, reporter = "silent")
  expect_identical(r$ser, "C20")
  expect_identical(station_progress(s)$etat, "termine")
  # reprise prouvee : a et b n'ont tourne qu'une fois en tout
  expect_identical(readLines(file.path(d, "executions.txt")), c("a", "b"))
})

test_that("run_station : un deuxieme lancement a l'identique rend encore la sortie", {
  d <- faire_depot_jouet(); s <- tempfile("magasin_")
  r1 <- run_station(d, store = s, reporter = "silent")
  Sys.sleep(1.2)
  r2 <- run_station(d, store = s, reporter = "silent")
  expect_identical(readLines(file.path(d, "executions.txt")), c("a", "b"))  # rien refait
  expect_identical(r2$sortie, r1$sortie)
  expect_identical(r2$ser, "C20")
  expect_true(file.exists(r2$contrat))
})

test_that("run_station : des options targets laissees par ailleurs ne font pas refaire les cibles", {
  d <- faire_depot_jouet(); s <- tempfile("magasin_")
  run_station(d, store = s, reporter = "silent")
  targets::tar_option_set(format = targets::tar_format(
    read = function(path) readRDS(path), write = function(object, path) saveRDS(object, path)))
  withr::defer(targets::tar_option_reset())
  run_station(d, store = s, reporter = "silent")
  expect_identical(readLines(file.path(d, "executions.txt")), c("a", "b"))
})
