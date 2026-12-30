# Calcul complet de Couchey à partir de son seul contour (mission 416). Lancé depuis la racine du
# dépôt : Rscript inst/scripts/station_couchey.R <dossier> <cache>
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L)
devtools::load_all(quiet = TRUE)
contour <- get_commune("21200", source = "wfs", data_dir = args[2])
r <- station_from_contour(contour, args[1], args[2])
print(r[c("statut", "message", "livrable", "type_station")])
print(r$carhab$message)
