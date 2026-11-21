# Mission 044 : polygones des mailles SAFRAN (contour rouge des cartes du rapport).
# Extrait reel de 12 mailles (Licence Ouverte 2.0) ; aucun telechargement.

s12 <- function() {
  read_safran(system.file("extdata", "safran_sim2_12mailles_extrait.csv", package = "sylvostation"))
}

# centre d'une maille SAFRAN en Lambert-93 (x = est, y = nord) : LAMBX/LAMBY en hm, EPSG:27572
centre_27572 <- function(lambx, lamby) {
  p <- sf::st_as_sf(data.frame(x = lambx * 100, y = lamby * 100), coords = c("x", "y"),
                    crs = 27572)
  unname(sf::st_coordinates(sf::st_transform(p, 2154))[1, ])
}

test_that("safran_cell_polygons : une maille connue donne le bon carre de 8 km en Lambert-93", {
  s <- s12()
  p <- safran_cell_polygons(s)
  expect_s3_class(p, "sf")
  expect_equal(sf::st_crs(p)$epsg, 2154)
  expect_equal(nrow(p), nrow(unique(s[, c("LAMBX", "LAMBY")])))
  expect_true("maille" %in% names(p))
  i <- which(p$maille == "9640_23690")
  expect_length(i, 1)
  c0 <- centre_27572(9640, 23690)   # x = est ~ 1 014 550, y = nord ~ 6 799 283
  expect_lt(max(abs(c0 - c(1014550, 6799283))), 2)
  ce <- unname(sf::st_coordinates(sf::st_centroid(sf::st_geometry(p)[i]))[1, 1:2])
  expect_lt(max(abs(ce - c0)), 20)
  # carre de 8 km : aire 64 km2 (a la deformation Lambert II -> Lambert-93 pres)
  expect_equal(as.numeric(sf::st_area(p[i, ])), 8000^2, tolerance = 0.01)
  bb <- unname(sf::st_bbox(p[i, ]))
  expect_true(bb[1] < c0[1] && bb[3] > c0[1] && bb[2] < c0[2] && bb[4] > c0[2])
  expect_true(all(sf::st_is_valid(p)))
  expect_error(safran_cell_polygons(data.frame(a = 1)), "LAMBX")
})

test_that("safran_cell_altitude et safran_cell_polygons partagent les memes carres", {
  s <- s12()
  m <- sylvostation:::.mailles_safran(s)
  dem <- terra::rast(xmin = min(m$x) - 6000, xmax = max(m$x) + 6000, ymin = min(m$y) - 6000,
                     ymax = max(m$y) + 6000, resolution = 250, crs = "EPSG:2154", vals = 400)
  a <- safran_cell_altitude(s, dem)
  expect_equal(a$maille, safran_cell_polygons(s)$maille)
  expect_true(all(abs(a$z_moy - 400) < 1e-6))
})

# --- Mission 046 (mineur M1 de 044) : filtre « mailles qui touchent l'emprise » et ecriture ----

test_that("safran_cells_touching : une emprise ne garde que les mailles qu'elle touche (Lambert-93)", {
  m <- safran_cell_polygons(s12())
  i <- which(m$maille == "9640_23690")
  c0 <- unname(sf::st_coordinates(sf::st_centroid(sf::st_geometry(m[i, ])))[1, 1:2])  # x = est, y = nord
  b <- sf::st_bbox(c(xmin = c0[1] - 100, ymin = c0[2] - 100, xmax = c0[1] + 100, ymax = c0[2] + 100),
                   crs = sf::st_crs(2154))
  r <- safran_cells_touching(m, b)
  expect_equal(r$maille, "9640_23690")
  expect_equal(sf::st_crs(r)$epsg, 2154)
  # SpatExtent de terra accepte, meme resultat
  e <- terra::ext(c0[1] - 100, c0[1] + 100, c0[2] - 100, c0[2] + 100)
  expect_equal(safran_cells_touching(m, e)$maille, "9640_23690")
  # emprise qui s'etend de 8 km vers l'est : au moins deux mailles
  b2 <- sf::st_bbox(c(xmin = c0[1], ymin = c0[2], xmax = c0[1] + 8000, ymax = c0[2] + 1),
                    crs = sf::st_crs(2154))
  expect_gte(nrow(safran_cells_touching(m, b2)), 2)
  # emprise loin de toute maille : zero ligne, aucune erreur
  loin <- sf::st_bbox(c(xmin = 0, ymin = 6000000, xmax = 1000, ymax = 6001000), crs = sf::st_crs(2154))
  expect_equal(nrow(safran_cells_touching(m, loin)), 0)
  # emprise franchement a l'est de la maille : cette maille n'est pas gardee
  bb <- sf::st_bbox(m[i, ])
  est <- sf::st_bbox(c(xmin = bb[["xmax"]] + 1000, ymin = c0[2], xmax = bb[["xmax"]] + 2000,
                       ymax = c0[2] + 100), crs = sf::st_crs(2154))
  expect_false("9640_23690" %in% safran_cells_touching(m, est)$maille)
})

test_that("safran_cells_touching : refuse un autre systeme de coordonnees et une entree invalide", {
  m <- safran_cell_polygons(s12())
  b4326 <- sf::st_bbox(c(xmin = 5, ymin = 45, xmax = 6, ymax = 46), crs = sf::st_crs(4326))
  expect_error(safran_cells_touching(m, b4326), "2154")
  expect_error(safran_cells_touching(m, 1:4), "bbox")
  expect_error(safran_cells_touching(data.frame(a = 1), sf::st_bbox(m)), "sf")
})

test_that("write_safran_mailles : ecrit <dossier>/<SER>/safran_mailles.gpkg relu identique en EPSG:2154", {
  m <- safran_cell_polygons(s12())
  d <- tempfile("sortie_safran")
  f <- write_safran_mailles(m, d, "D11")
  expect_equal(f, file.path(d, "D11", "safran_mailles.gpkg"))
  expect_true(file.exists(f))
  r <- sf::st_read(f, layer = "safran_mailles", quiet = TRUE)
  expect_equal(nrow(r), nrow(m))
  expect_equal(sf::st_crs(r)$epsg, 2154)
  expect_setequal(r$maille, m$maille)
  # le rapport le relit avec terra::vect() : meme nombre d'entites
  expect_equal(nrow(terra::vect(f)), nrow(m))
  # reecriture : remplace, ne duplique pas
  write_safran_mailles(m[1:2, ], d, "D11")
  expect_equal(nrow(sf::st_read(f, quiet = TRUE)), 2)
  expect_error(write_safran_mailles(data.frame(a = 1), d, "D11"), "sf")
})

test_that("safran_cells_touching : CRS sans code EPSG (EPSG NA) -> message prevu, pas d'erreur obscure", {
  m <- safran_cell_polygons(s12())
  wkt_local <- 'ENGCRS["local",EDATUM["local"],CS[Cartesian,2],AXIS["x",east],AXIS["y",north],LENGTHUNIT["metre",1]]'
  b <- sf::st_bbox(c(xmin = 0, ymin = 0, xmax = 1, ymax = 1), crs = sf::st_crs(wkt_local))
  expect_error(safran_cells_touching(m, b), "Lambert-93")
  b0 <- sf::st_bbox(c(xmin = 0, ymin = 0, xmax = 1, ymax = 1))   # sans CRS
  expect_error(safran_cells_touching(m, b0), "Lambert-93")
})
