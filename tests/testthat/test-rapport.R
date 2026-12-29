# Mission 022 : rapport PDF (en plus du HTML). Aucun téléchargement : les sorties sont
# fabriquées ici (préfixe synth_, synthetic = TRUE) ou posées à la main. Le PDF n'est
# jamais obligatoire : sans Quarto ou sans LaTeX, les tests de rendu sont sautés (motif
# dit) et le test du repli vérifie que le HTML est livré seul, avec un avertissement.

rendre_src <- function() {
  f <- system.file("rapport", "rendre_rapport.R", package = "sylvostation")
  if (!nzchar(f)) f <- testthat::test_path("..", "..", "inst", "rapport", "rendre_rapport.R")
  e <- new.env()
  sys.source(f, e)
  e
}

modele_rapport <- function() {
  f <- system.file("rapport", "rapport.qmd", package = "sylvostation")
  if (!nzchar(f)) f <- testthat::test_path("..", "..", "inst", "rapport", "rapport.qmd")
  f
}

# Sorties minimales du pipeline, en Lambert-93 (x = est, y = nord), 4 x 4 cellules de 25 m.
sorties_rapport <- function(synthetic = TRUE) {
  g <- terra::rast(nrows = 4, ncols = 4, xmin = 1007000, xmax = 1007100,
                   ymin = 6790000, ymax = 6790100, crs = "EPSG:2154")
  ty <- g
  terra::values(ty) <- rep(c(1, 1, 2, 2), 4)
  gr <- c(g, g, g)
  terra::values(gr) <- cbind(seq_len(16), rev(seq_len(16)), rep(1:4, 4))
  names(gr) <- c("trophic", "hydric", "bioclim")
  inc <- c(g, g)
  terra::values(inc) <- cbind(rep(0.5, 16), rep(c(1, 0), 8))
  names(inc) <- c("sd_cv_trophic", "aoa_trophic")
  tt <- data.frame(type = c("T1-H1-B1", "T2-H1-B1"), id = 1:2, azonal = FALSE,
                   area_ha = c(0.05, 0.05), part_surface = c(0.5, 0.5), n_placettes = c(3L, 4L))
  out <- tempfile("sorties_rapport")
  write_outputs(out, "D11", ty, data.frame(id = 1:2, type = tt$type, azonal = FALSE), gr, inc,
                tables = list(types = tt), synthetic = synthetic, cog = FALSE)
  file.path(out, "D11")
}

test_that("le modèle de rapport a les trois parties demandées et les deux formats", {
  q <- paste(readLines(modele_rapport(), encoding = "UTF-8", warn = FALSE), collapse = "\n")
  expect_match(q, "^---\n")
  expect_match(q, "\n  html:\n", fixed = TRUE)
  expect_match(q, "\n  pdf:\n", fixed = TRUE)
  expect_match(q, "pdf-engine: xelatex", fixed = TRUE)
  for (t in c("## Données d'entrée", "## Calculs réalisés", "## Cartes produites",
              "### Carte du gradient hydrique", "### Carte de l'incertitude",
              "## État de preuve", "## Limites")) {
    expect_true(grepl(t, q, fixed = TRUE), info = t)
  }
  # le rapport ne lit que les fichiers écrits : il n'appelle ni le paquet ni le réseau
  expect_false(grepl("sylvostation::", q, fixed = TRUE))
  expect_false(grepl("download\\.file|curl::|httr|rgbif::|fetch_|url\\(", q))
  expect_match(q, "EPSG:2154", fixed = TRUE)
})

test_that("latex_disponible() rend un logique unique (TRUE ou FALSE, jamais NA)", {
  e <- rendre_src()
  expect_type(e$latex_disponible(), "logical")
  expect_length(e$latex_disponible(), 1L)
  expect_false(is.na(e$latex_disponible()))
})

test_that("fixture : un point connu tombe dans la bonne cellule de la grille (EPSG:2154)", {
  d <- sorties_rapport()
  ty <- terra::rast(file.path(d, "synth_type_station.tif"))
  expect_error(assert_crs_2154(ty), NA)
  # x = est 1007010, y = nord 6790010 : coin sud-ouest, ligne 4, colonne 1, cellule 13
  cel <- terra::cellFromXY(ty, cbind(1007010, 6790010))
  expect_equal(cel, 13)
  expect_equal(unname(terra::rowColFromCell(ty, cel)), cbind(4, 1))
})

test_that("mode démo : le PDF est rendu à côté du HTML, avec la mention synthétique", {
  skip_on_cran()
  skip_if_not_installed("quarto")
  skip_if(is.null(quarto::quarto_path()), "Quarto absent : le rapport n'est pas rendu")
  e <- rendre_src()
  skip_if(!isTRUE(e$latex_disponible()), "LaTeX (xelatex) absent : le PDF n'est pas rendu")
  d <- sorties_rapport(TRUE)
  res <- e$rendre_rapport(d, "synth_", "D11", FALSE, modele = modele_rapport())
  expect_setequal(basename(res), c("rapport.html", "rapport.pdf"))
  expect_null(attr(res, "pdf_message"))
  pdf <- file.path(d, "rapport.pdf")
  expect_gt(file.size(pdf), 10000)
  expect_equal(rawToChar(readBin(pdf, "raw", 5)), "%PDF-")
  html <- paste(readLines(file.path(d, "rapport.html"), warn = FALSE), collapse = "\n")
  expect_match(html, "DONNÉES SYNTHÉTIQUES", fixed = TRUE)
  expect_match(html, "Calculs réalisés", fixed = TRUE)
  # valeurs conditionnées au mode : démo = 200 arbres, essence fictive
  expect_match(html, "200 arbres", fixed = TRUE)
  expect_match(html, "essence fictive", fixed = TRUE)
  expect_false(grepl("500 arbres", html, fixed = TRUE))
  skip_if(!nzchar(Sys.which("pdftotext")) || !nzchar(Sys.which("pdfinfo")),
          "pdftotext/pdfinfo absents : contenu du PDF non contrôlé")
  info <- system2("pdfinfo", pdf, stdout = TRUE)
  pages <- as.integer(sub("^Pages:\\s+", "", grep("^Pages:", info, value = TRUE)))
  expect_gte(pages, 5)
  txt <- paste(system2("pdftotext", c("-layout", shQuote(pdf), "-"), stdout = TRUE), collapse = "\n")
  txt <- gsub("\\s+", " ", txt)
  expect_match(txt, "DONNÉES SYNTHÉTIQUES", fixed = TRUE)
  for (t in c("Données d’entrée", "Calculs réalisés", "Cartes produites",
              "Figure 1", "Figure 2", "Figure 3", "Figure 4", "EPSG :2154|EPSG:2154")) {
    expect_true(grepl(t, txt), info = t)
  }
  # les cartes (types, hydrique, incertitude) sont présentes : leurs légendes aussi
  expect_match(txt, "Carte des types de stations", fixed = TRUE)
  expect_match(txt, "Gradient hydrique", fixed = TRUE)
  expect_match(txt, "Zone d’applicabilité", fixed = TRUE)
})

test_that("sans LaTeX : HTML seul, avertissement, aucun PDF ; mode réel avec la carte hydrique", {
  skip_on_cran()
  skip_if_not_installed("quarto")
  skip_if(is.null(quarto::quarto_path()), "Quarto absent : le rapport n'est pas rendu")
  e <- rendre_src()
  d <- sorties_rapport(FALSE)
  # carte hydrique posée à la main (couches is_topo et k_sv), EPSG:2154
  g <- terra::rast(nrows = 4, ncols = 4, xmin = 1007000, xmax = 1007100,
                   ymin = 6790000, ymax = 6790100, crs = "EPSG:2154")
  h <- c(g, g)
  terra::values(h) <- cbind(seq(70, 85, length.out = 16), rep(c(0.9, 1.1), 8))
  names(h) <- c("is_topo", "k_sv")
  terra::writeRaster(h, file.path(d, "hydrique.tif"), overwrite = TRUE)
  file.create(file.path(d, "rapport.pdf"))  # un PDF d'un run précédent ne doit pas rester
  expect_warning(
    res <- e$rendre_rapport(d, "", "D11", TRUE, modele = modele_rapport(),
                            pdf_disponible = function() FALSE),
    "PDF non produit")
  expect_equal(basename(res), "rapport.html")
  expect_match(attr(res, "pdf_message"), "HTML seul", fixed = TRUE)
  expect_false(file.exists(file.path(d, "rapport.pdf")))
  html <- paste(readLines(file.path(d, "rapport.html"), warn = FALSE), collapse = "\n")
  expect_match(html, "MODE RÉEL HORS LIGNE", fixed = TRUE)
  expect_false(grepl("DONNÉES SYNTHÉTIQUES", html, fixed = TRUE))
  expect_match(html, "Carte du gradient hydrique", fixed = TRUE)
  expect_match(html, "Gradient hydrique", fixed = TRUE)
  expect_match(html, "500 arbres", fixed = TRUE)
  expect_false(grepl("essence fictive", html, fixed = TRUE))
  expect_match(html, "Données d.entrée")
})

# --- Mission 046 : texte de la RU et colonne « IC 95 % du R² » (extraits du modele, sans rendu) ----
extrait_qmd <- function(debut, fin) {
  l <- readLines(modele_rapport(), encoding = "UTF-8")
  i <- grep(debut, l)[1]; j <- grep(fin, l)[1]
  expect_false(is.na(i)); expect_false(is.na(j))
  paste(l[i:j], collapse = "\n")
}

test_that("rapport : ru_carte_txt dit RU apprise avec la table de validation, RU par maille sans", {
  code <- extrait_qmd("^ru_apprise <- ", "^  \"SAFRAN l")
  evalue <- function(lire) { e <- new.env(); e$lire <- lire; eval(parse(text = code, encoding = "UTF-8"), e); e }
  avec <- evalue(function(nom) data.frame(validation = "principal", r2 = 0.1))
  sans <- evalue(function(nom) NULL)
  expect_true(avec$ru_apprise); expect_false(sans$ru_apprise)
  expect_match(avec$ru_carte_txt, "apprise")
  expect_false(grepl("uniforme", avec$ru_carte_txt))
  expect_match(sans$ru_carte_txt, "uniforme par maille SAFRAN")
})

test_that("rapport : colonne « IC 95 % du R² » avec IC, « - » en demo (IC absents)", {
  code <- extrait_qmd("^vs_aff <- NULL", "^tab\\(vs_aff\\)")
  code <- sub("\ntab\\(vs_aff\\)$", "", code)
  evalue <- function(vs) { e <- new.env(); e$vs <- vs; eval(parse(text = code, encoding = "UTF-8"), e); e$vs_aff }
  base <- data.frame(gradient = c("trophic", "hydric"), n = c(10L, 10L), r2 = c(0.231, 0.325),
                     rmse = c(0.9, 12))
  avec <- cbind(base[1:3], r2_ic_bas = c(0.122, -0.178), r2_ic_haut = c(0.317, 0.456),
                niveau_ic = 0.95, base[4])
  a <- evalue(avec)
  expect_true("IC 95 % du R²" %in% names(a))
  expect_equal(a[["IC 95 % du R²"]], c("[0.12 ; 0.32]", "[-0.18 ; 0.46]"))
  expect_false(any(c("r2_ic_bas", "r2_ic_haut", "niveau_ic") %in% names(a)))
  expect_equal(match("IC 95 % du R²", names(a)), match("r2", names(a)) + 1L)
  demo <- avec; demo$r2_ic_bas <- NA_real_; demo$r2_ic_haut <- NA_real_; demo$niveau_ic <- NA_real_
  expect_equal(evalue(demo)[["IC 95 % du R²"]], c("-", "-"))
})

# --- Mission 049 : couleurs et légende des types dans le modèle de rapport ----------------------
test_that("rapport : la palette copiée dans le modèle est celle de type_colours()", {
  code <- paste0(extrait_qmd("^couleurs_types <- function", "^  grDevices::hcl\\(h = teinte"), "\n}")
  e <- new.env(); eval(parse(text = code, encoding = "UTF-8"), e)
  g <- expand.grid(T = 1:4, H = 1:4, B = 1:4)
  t <- sprintf("T%d-H%d-B%d", g$T, g$H, g$B)
  expect_identical(e$couleurs_types(t), type_colours(t))
  expect_identical(e$couleurs_types(c("A", "B")), type_colours(c("A", "B")))
  # classes azonales (mission 055) : memes couleurs fixes, melange permis
  m <- c("alluviale", "T1-H1-B2", "tourbeuse", "T4-H3-B3")
  expect_identical(e$couleurs_types(m), type_colours(m))
})

test_that("rapport : la légende des types a son propre cadre, une colonne, corps d'au moins 7 points", {
  q <- extrait_qmd("^#\\| label: legende-types", "x.intersp")
  expect_match(q, "ncol = 1", fixed = TRUE)
  expect_match(q, "col_types", fixed = TRUE)
  expect_false(grepl("xjust", q, fixed = TRUE))
  cex <- as.numeric(sub(".*cex = ([0-9.]+).*", "\\1", regmatches(q, regexpr("cex = [0-9.]+", q))))
  expect_gte(cex * 12, 7)      # corps en points (pointsize 12 du device pdf de Quarto)
  cm <- extrait_qmd("^#\\| label: carte-types", "^reperes_types\\(tp")
  expect_false(grepl("graphics::legend", cm, fixed = TRUE))
})

# --- Mission 050 : repere hors couleur sur la carte des types ----------------------------------
env_reperes <- function() {
  code <- extrait_qmd("^zones_exclues <- function", "^col_types <- couleurs_types")
  code <- paste(utils::head(strsplit(code, "\n", fixed = TRUE)[[1]], -1L), collapse = "\n")
  e <- new.env(); eval(parse(text = code, encoding = "UTF-8"), e)
  e
}
# grille de 100 x 100 cellules de 20 m en Lambert-93 (x de 1000000 a 1002000, y de 6800000 a 6802000)
raster_reperes <- function(m) {
  r <- terra::rast(nrows = 100, ncols = 100, xmin = 1000000, xmax = 1002000, ymin = 6800000,
                   ymax = 6802000, crs = "EPSG:2154")
  terra::values(r) <- as.vector(t(m))
  r
}

test_that("positions_reperes : le numero est au centre de sa plage (x = est, y = nord), repetable", {
  skip_if_not_installed("terra")
  e <- env_reperes()
  # type 3 : carre colonnes 11-50 (x 1000200-1001000), lignes 11-50 (y 6801800-6801000) ;
  # type 7 : 4 cellules isolees (x 1001780-1001820, y 6800200-6800220)
  m <- matrix(1L, 100, 100); m[11:50, 11:50] <- 3L; m[90:91, 90:91] <- 7L
  r <- raster_reperes(m)
  pos <- e$positions_reperes(r, c(3L, 7L, 9L))
  expect_setequal(pos$id, c(3L, 7L))        # le type 9 est absent : pas de repere
  p3 <- pos[pos$id == 3L, ]
  expect_equal(nrow(p3), 1L)
  expect_lt(abs(p3$x - 1000600), 20); expect_lt(abs(p3$y - 6801400), 20)
  p7 <- pos[pos$id == 7L, ]               # une petite plage est numerotee si c'est la seule
  expect_lt(abs(p7$x - 1001800), 30); expect_lt(abs(p7$y - 6800200), 30)
  expect_identical(e$positions_reperes(r, c(3L, 7L, 9L)), pos)   # repetable
})

test_that("positions_reperes : rien dans la zone de la fleche et de l'echelle, un numero par type present", {
  skip_if_not_installed("terra")
  e <- env_reperes()
  m <- matrix(1L, 100, 100)
  m[1:20, 1:20] <- 5L          # type 5 : a cheval sur la zone de la fleche (haut gauche)
  m[1:8, 1:8] <- 6L; m[60:61, 60:61] <- 6L   # type 6 : sa grande plage est toute dans la zone
  m[95:100, 1:6] <- 8L         # type 8 : seule plage dans la zone de la barre d'echelle
  r <- raster_reperes(m)
  z <- e$zones_exclues(r)
  expect_equal(nrow(z), 2L)
  pos <- e$positions_reperes(r, c(5L, 6L, 8L))
  dans <- vapply(seq_len(nrow(pos)), function(i) any(pos$x[i] >= z$xmin & pos$x[i] <= z$xmax &
                                                         pos$y[i] >= z$ymin & pos$y[i] <= z$ymax), logical(1))
  expect_false(any(dans))
  expect_true(5L %in% pos$id)                       # decale hors de la zone
  p6 <- pos[pos$id == 6L, ]                         # repli sur la plage suivante du type
  expect_equal(nrow(p6), 1L)
  expect_lt(abs(p6$x - 1001200), 30); expect_lt(abs(p6$y - 6800800), 30)
  expect_false(8L %in% pos$id)   # entierement sous l'echelle : aucune cellule libre (cas limite assume)
})

test_that("reperes_types : tous les numeros calcules sont dessines, meme apres une decoupe reduite", {
  skip_if_not_installed("terra")
  skip_if_not_installed("png")
  e <- env_reperes()
  m <- matrix(1L, 100, 100)
  m[11:50, 11:50] <- 3L; m[80:99, 10:40] <- 4L; m[10:40, 70:95] <- 5L; m[85:95, 85:95] <- 6L
  r <- raster_reperes(m)
  f <- tempfile(fileext = ".png")
  grDevices::png(f, width = 400, height = 400, bg = "white")
  graphics::par(mar = c(0, 0, 0, 0))
  graphics::plot.new(); graphics::plot.window(xlim = c(1000000, 1002000), ylim = c(6800000, 6802000),
                                              xaxs = "i", yaxs = "i")
  graphics::clip(1000000, 1000100, 6800000, 6800100)   # decoupe reduite, comme apres sbar()/north()
  pos <- e$reperes_types(r, c(3L, 4L, 5L, 6L), cex = 1)
  px <- graphics::grconvertX(pos$x, "user", "device"); py <- graphics::grconvertY(pos$y, "user", "device")
  grDevices::dev.off()
  img <- png::readPNG(f)[, , 1]
  expect_equal(nrow(pos), 4L)
  usr <- attr(pos, "clip")
  expect_true(all(pos$x >= usr[1] & pos$x <= usr[2] & pos$y >= usr[3] & pos$y <= usr[4]))
  for (i in seq_len(nrow(pos))) {
    fen <- img[max(1, round(py[i]) - 6):min(400, round(py[i]) + 6), max(1, round(px[i]) - 6):min(400, round(px[i]) + 6)]
    expect_true(any(fen < 0.5), info = paste("numero", pos$id[i], "non dessine"))
  }
})

# --- Mission 055 : trames des annotations azonales et section « Stations azonales » -------------
env_trames <- function() {
  code <- extrait_qmd("^motifs_azonaux <- ", "^col_types <- couleurs_types")
  code <- paste(utils::head(strsplit(code, "\n", fixed = TRUE)[[1]], -1L), collapse = "\n")
  e <- new.env(); eval(parse(text = code, encoding = "UTF-8"), e)
  e
}
# image 600 x 600 d'une carte 100 x 100 cellules de 20 m (x de 1000000 a 1002000, y de 6800000 a 6802000)
# annotee par `m` ; renvoie le masque des pixels noirs (ligne 1 = haut = nord)
pixels_trames <- function(m) {
  e <- env_trames()
  r <- raster_reperes(m)
  f <- tempfile(fileext = ".png")
  grDevices::png(f, width = 600, height = 600, bg = "white", res = 288)
  graphics::par(mar = c(0, 0, 0, 0))
  graphics::plot.new(); graphics::plot.window(xlim = c(1000000, 1002000), ylim = c(6800000, 6802000),
                                              xaxs = "i", yaxs = "i")
  e$trames_azonales(r)
  grDevices::dev.off()
  png::readPNG(f)[, , 1] < 0.6
}

test_that("trames_azonales : les hachures tombent dans les cellules annotees (x = est, y = nord), pas ailleurs", {
  skip_if_not_installed("terra"); skip_if_not_installed("png")
  m <- matrix(0L, 100, 100)
  m[11:50, 11:50] <- 1L         # terrasse : x 1000200-1001000, y 6801000-6801800
  noir <- pixels_trames(m)
  # pixel (ligne i depuis le haut, colonne j) : x = 1000000 + j / 600 * 2000, y = 6802000 - i / 600 * 2000
  dedans <- noir[60:300, 60:300]
  expect_gt(sum(dedans), 200)
  dehors <- noir; dehors[30:330, 30:330] <- FALSE   # le masque est elargi de 4 cellules au dessin
  expect_equal(sum(dehors), 0)
  # cellules a 0 : aucune hachure
  expect_equal(sum(pixels_trames(matrix(0L, 100, 100))), 0)
})

test_that("trames_azonales : trois motifs distincts (45, -45 degres, horizontal), lisibles sans la couleur", {
  skip_if_not_installed("terra"); skip_if_not_installed("png")
  carre_bit <- function(b) { m <- matrix(0L, 100, 100); m[11:90, 11:90] <- b; pixels_trames(m)[30:570, 30:570] }
  h <- carre_bit(4L)   # horizontal : une ligne de pixels est noire sur toute la largeur du carre
  expect_gt(max(rowSums(h)), 0.7 * ncol(h))
  mont <- carre_bit(1L); desc <- carre_bit(2L)
  # obliques : aucune ligne de pixels n'est noire sur toute la largeur
  expect_lt(max(rowSums(mont)), 0.5 * ncol(mont))
  expect_lt(max(rowSums(desc)), 0.5 * ncol(desc))
  expect_false(identical(mont, desc))
  # les deux obliques sont l'image l'une de l'autre dans un miroir gauche-droite
  expect_gt(mean(mont[, rev(seq_len(ncol(mont)))] == desc), 0.9)
  # montee : le trait monte vers le nord quand x croit, donc le premier pixel noir d'une colonne est plus haut a droite
  # (pas de tableau de reference : la mesure est la position du centre de gravite d'une bande)
})

# extrait le code d'un chunk du modele, de la ligne `debut` a la cloture ``` suivante
code_chunk <- function(debut) {
  l <- readLines(modele_rapport(), encoding = "UTF-8")
  i <- grep(debut, l)[1]; expect_false(is.na(i))
  j <- i + which(l[(i + 1):length(l)] == "```")[1]
  paste(l[i:(j - 1)], collapse = "\n")
}
section_azonale <- function(lire_fun) {
  code <- code_chunk("^sa <- lire\\(\"azonal_surfaces\"\\)")
  e <- new.env()
  e$lire <- lire_fun
  e$tab <- function(x, ...) sprintf("[TABLEAU %d lignes]", nrow(x))
  e$lignes <- function(x) if (is.null(x)) 0L else nrow(x)
  paste(utils::capture.output(eval(parse(text = code, encoding = "UTF-8"), e)), collapse = "\n")
}

test_that("rapport : sans azonal_surfaces (demo ou azonal: false), la section dit que rien n'est traite", {
  out <- section_azonale(function(nom) NULL)
  expect_match(out, "ne sont pas traitées")
  expect_match(out, "fusionné")
})

test_that("rapport : la section azonale dit la classe tourbeuse vide et recalcule le critere de 1 %", {
  fam <- azonal_families()
  sa <- data.frame(code = fam$code, role = fam$role, libelle = fam$libelle,
                   surface_emprise_ha = c(473.5, 0, 619.5, 587, 117.9), surface_foret_ha = c(112.8, 0, 170.9, 504.2, 112.8),
                   surface_appliquee_ha = c(112.8, 0, 170.9, 504.2, 112.8), part_foret_pct = c(0.72, 0, 1.08, 3.2, 0.72),
                   source = fam$source, motif = fam$motif)
  ty <- data.frame(type = c("T1-H1-B1", "T2-H1-B1", "T3-H1-B1", "alluviale"), id = 1:4,
                   azonal = c(FALSE, FALSE, FALSE, TRUE),
                   part_surface = c(0.60, 0.3925, 0.0075, 0.0071), part_surface_avant_retrait = c(0.61, 0.3825, 0.0075, 0))
  out <- section_azonale(function(nom) switch(nom, azonal_surfaces = sa, types = ty, NULL))
  expect_match(out, "[TABLEAU 5 lignes]", fixed = TRUE)
  expect_match(out, "La classe tourbeuse est vide", fixed = TRUE)
  expect_match(out, "tourbières de moins de 0,2 ha")
  expect_match(out, "2 type(s) sur 3 couvrent au moins 1 %", fixed = TRUE)
  expect_match(out, "T3-H1-B1 (0,75 %, 0,75 % avant retrait)", fixed = TRUE)
  expect_match(out, "non atteint", fixed = TRUE)
  expect_match(out, "alluviale 0,71 %", fixed = TRUE)
  # tourbe presente : plus de phrase de classe vide
  sa$surface_foret_ha[2] <- 5; sa$surface_appliquee_ha[2] <- 5
  out2 <- section_azonale(function(nom) switch(nom, azonal_surfaces = sa, types = ty, NULL))
  expect_false(grepl("classe tourbeuse est vide", out2, fixed = TRUE))
})

test_that("trames_azonales : ni halo blanc ni trait sous un numero ; hachures dessinees avant les numeros (055)", {
  skip_if_not_installed("terra"); skip_if_not_installed("png")
  e <- env_reperes()
  m <- matrix(1L, 100, 100); m[11:90, 11:90] <- 3L
  r <- raster_reperes(m)
  a <- raster_reperes(matrix(1L, 100, 100))             # annotation partout : hachures sur toute la carte
  dessine <- function(avec_trames) {
    f <- tempfile(fileext = ".png")
    grDevices::png(f, width = 600, height = 600, bg = "white", res = 288)
    graphics::par(mar = c(0, 0, 0, 0))
    graphics::plot.new(); graphics::plot.window(xlim = c(1000000, 1002000), ylim = c(6800000, 6802000),
                                                xaxs = "i", yaxs = "i")
    pos <- e$positions_reperes(r, c(1L, 3L))
    if (avec_trames) e$trames_azonales(a, pos = pos)
    e$reperes_types(r, c(1L, 3L), cex = 1)
    grDevices::dev.off()
    list(img = png::readPNG(f)[, , 1], pos = pos)
  }
  A <- dessine(TRUE); B <- dessine(FALSE)
  expect_gt(sum(A$img != B$img), 500)                   # des hachures sont bien dessinees
  expect_true(all(A$img >= 0 & A$img <= 1))
  for (i in seq_len(nrow(A$pos))) {
    px <- round((A$pos$x[i] - 1000000) / 2000 * 600); py <- round((6802000 - A$pos$y[i]) / 2000 * 600)
    fen <- (py - 7):(py + 7); col <- (px - 7):(px + 7)
    fen <- fen[fen >= 1 & fen <= 600]; col <- col[col >= 1 & col <= 600]
    expect_identical(A$img[fen, col], B$img[fen, col], info = paste("numero", A$pos$id[i]))
  }
})

test_that("contour_classe : contour vectoriel a tampon, jamais plus loin que le tampon du masque (055)", {
  skip_if_not_installed("terra"); skip_if_not_installed("sf"); skip_if_not_installed("png")
  e <- env_reperes()
  m <- matrix(1L, 100, 100); m[40:42, 10:90] <- 9L      # bande etroite : 3 cellules de 20 m
  r <- raster_reperes(m)
  f <- tempfile(fileext = ".png")
  grDevices::png(f, width = 600, height = 600, bg = "white", res = 288)
  graphics::par(mar = c(0, 0, 0, 0))
  graphics::plot.new(); graphics::plot.window(xlim = c(1000000, 1002000), ylim = c(6800000, 6802000), xaxs = "i", yaxs = "i")
  e$contour_classe(r, 9L, "black", tampon_m = 50, simplifie_m = 10, lwd = 1)
  grDevices::dev.off()
  noir <- png::readPNG(f)[, , 1] < 0.5
  expect_gt(sum(noir), 200)
  # bande : y de 6801160 a 6801220 ; le contour reste a moins de 50 m + 10 m de simplification
  lig <- which(rowSums(noir) > 0)
  yb <- 6802000 - lig / 600 * 2000
  expect_true(all(yb > 6801160 - 55 & yb < 6801220 + 55))
})

test_that("rendre_rapport : sans type_station.tif, arrêt clair avant toute copie ou suppression (mission 384)", {
  e <- rendre_src()
  d <- tempfile("ancien_nom")
  dir.create(d)
  file.create(file.path(d, c("types.tif", "rapport.pdf")))
  expect_error(e$rendre_rapport(d, "", "D11", TRUE, modele = modele_rapport()),
               "type_station\\.tif absent de .*ancien_nom.* \\(ancien nom : types\\.tif\\)\\. Voir docs/pipeline\\.md\\.")
  expect_true(file.exists(file.path(d, "rapport.pdf")))
  expect_false(file.exists(file.path(d, "rapport.qmd")))
})
