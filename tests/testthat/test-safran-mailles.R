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
