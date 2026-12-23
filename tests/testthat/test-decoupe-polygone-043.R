# Mission 043 : livrables decoupes sur le polygone de l'emprise (decision de Pascal, 2026-11-30).
# Grille synthetique en memoire (aucun telechargement).

cas_decoupe <- function() {
  g <- build_grid(c(xmin = 1000000, ymin = 6800000, xmax = 1000200, ymax = 6800200), 20)   # 10 x 10
  poly <- sf::st_sfc(sf::st_polygon(list(rbind(c(1000000, 6800000), c(1000100, 6800000),
                      c(1000100, 6800200), c(1000000, 6800200), c(1000000, 6800000)))), crs = 2154)
  # 5 colonnes dans le polygone (x < 1000100), 5 dehors
  id <- g; terra::values(id) <- rep(c(1, 1, 2, 2, 3, 3, 3, 3, 4, 4), 10)   # types 3 et 4 : colonnes 5 a 10
  cells <- data.frame(cell = seq_len(terra::ncell(g)), a = seq_len(terra::ncell(g)) / 100)
  tipo <- c("A", "A", "B", "B", "C", "C", "C", "C", "D", "D")[rep(1:10, 10)]
  tt <- data.frame(type = c("A", "B", "C", "D"), id = 1:4, area_ha = c(.4, .4, .8, .4),
                   part_surface = c(.2, .2, .4, .2), a = NA_real_, n_placettes = c(5L, 6L, 7L, 8L))
  list(g = g, poly = poly, id = id, cells = cells, tipo = tipo, tt = tt)
}

test_that("polygon_mask : une cellule est dans le polygone si son centre y est", {
  z <- cas_decoupe()
  m <- polygon_mask(z$g, z$poly)
  v <- terra::values(m, mat = FALSE)
  col <- rep(1:10, 10)
  expect_true(all(v[col <= 5] == 1))
  expect_true(all(is.na(v[col > 5])))
  expect_equal(sum(!is.na(v)), 50L)
})

test_that("clip_raster : hors du polygone NA, dans le polygone inchange ; sans masque, rien ne change", {
  z <- cas_decoupe()
  m <- polygon_mask(z$g, z$poly)
  r <- clip_raster(z$id, m)
  v <- terra::values(r, mat = FALSE); v0 <- terra::values(z$id, mat = FALSE)
  dans <- !is.na(terra::values(m, mat = FALSE))
  expect_true(all(is.na(v[!dans])))
  expect_identical(v[dans], v0[dans])
  # mode SER : masque NULL, identite
  expect_identical(clip_raster(z$id, NULL), z$id)
  expect_null(clip_raster(NULL, m))
  expect_identical(clip_type_table(z$tt, z$id, z$cells, z$tipo, "a", NULL), z$tt)
})

test_that("clip_type_table : surfaces sur le polygone seulement, type absent retire, parts a 1", {
  z <- cas_decoupe()
  m <- polygon_mask(z$g, z$poly)
  tt <- clip_type_table(z$tt, z$id, z$cells, z$tipo, "a", m)
  expect_equal(sort(tt$type), c("A", "B", "C"))                    # D n'a aucune cellule dans le polygone
  ha <- 20 * 20 / 1e4
  expect_equal(tt$area_ha[tt$type == "A"], 20 * ha)                # 2 colonnes x 10 lignes
  expect_equal(tt$area_ha[tt$type == "B"], 20 * ha)
  expect_equal(tt$area_ha[tt$type == "C"], 10 * ha)                # colonne 5 seulement
  expect_equal(sum(tt$part_surface), 1)
  expect_equal(sum(tt$area_ha), 50 * ha)
  # moyenne du gradient sur les cellules du polygone, n_placettes (calibration) inchange
  dans <- !is.na(terra::values(m, mat = FALSE))
  expect_equal(tt$a[tt$type == "C"], mean(z$cells$a[dans & z$tipo == "C"]))
  expect_equal(tt$n_placettes[tt$type == "B"], 6L)
})

test_that("mode SER : l'emprise de real_extent n'est pas touchee par le decoupage des livrables", {
  ser <- get_ser("D11", source = "file",
                 path = system.file("extdata", "ser_extrait.gpkg", package = "sylvostation"))
  cfg <- list(emprise = "ser")
  expect_identical(real_extent(ser, cfg), sf::st_union(sf::st_geometry(ser)))
  # en mode SER le pipeline ne construit pas de masque (p_commune_insee NULL) : clip_* sont des identites
  r <- terra::rast(nrows = 3, ncols = 3, vals = 1:9)
  expect_identical(clip_raster(r, NULL), r)
})

test_that("mesh_cell_counts : cellules renseignees par maille SAFRAN, dans le polygone", {
  s <- read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv", package = "sylvostation"))
  m <- .mailles_safran(s)
  g <- terra::rast(xmin = m$x[1] - 100, xmax = m$x[1] + 100, ymin = m$y[1] - 100, ymax = m$y[1] + 100,
                   resolution = 20, crs = "EPSG:2154", vals = 1)
  n <- mesh_cell_counts(g, NULL, m$maille)
  expect_equal(n[1], terra::ncell(g))                       # toutes les cellules sont a cette maille
  expect_equal(sum(n), terra::ncell(g))
  masque <- g; terra::values(masque) <- rep(c(1, NA), length.out = terra::ncell(g))
  expect_equal(sum(mesh_cell_counts(g, masque, m$maille)), sum(!is.na(terra::values(masque, mat = FALSE))))
})

# fusion 341 : la surface avant retrait azonal (mission 055) est recomptee dans le meme polygone
test_that("clip_type_table : raster_avant recompte les surfaces avant retrait dans le polygone", {
  z <- cas_decoupe()
  m <- polygon_mask(z$g, z$poly)
  z$tt$area_ha_avant_retrait <- 99
  z$tt$part_surface_avant_retrait <- 1
  tt <- clip_type_table(z$tt, z$id, z$cells, z$tipo, "a", m, raster_avant = z$id)
  expect_equal(tt$area_ha_avant_retrait, tt$area_ha)
  expect_equal(tt$part_surface_avant_retrait, tt$part_surface)
})
