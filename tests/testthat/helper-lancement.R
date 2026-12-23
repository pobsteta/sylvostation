# Depot jouet pour les tests de lancement (mission 316) : synth_, aucun calcul reel, aucun
# reseau, aucun GRASS. Le `_targets.R` jouet lit SYLVOSTATION_CONFIG comme le vrai, ecrit
# out_dir/<SER>/ ; `lent: true` (dans la config) fait attendre la cible `c_lente`.
faire_depot_jouet <- function(contrat = TRUE, ser = "C20", lent = FALSE, dossier = tempfile("depot_")) {
  dir.create(dossier)
  writeLines(c(paste0('ser_code: "', ser, '"'), "out_dir: sorties", "offline: true", "demo: true",
               "emprise_test: {xmin: 1007000, ymin: 6790000, xmax: 1022000, ymax: 6805000, crs: 2154}",
               "buffer_m: 5000", "resolution_m: 20", "crs: 2154", "data_dir: data", "laz_dir: data/laz",
               "ifn_precision_m: 700", paste0("lent: ", tolower(lent))), file.path(dossier, "config.yml"))
  writeLines(c(
    "library(targets)",
    'cfg <- yaml::read_yaml(Sys.getenv("SYLVOSTATION_CONFIG", "config.yml"))',
    "list(",
    "  tar_target(a, { cat('a\\n', file = file.path(dirname(Sys.getenv('SYLVOSTATION_CONFIG')), 'executions.txt'), append = TRUE); 1 }),",
    "  tar_target(b, { cat('b\\n', file = file.path(dirname(Sys.getenv('SYLVOSTATION_CONFIG')), 'executions.txt'), append = TRUE); a + 1 }),",
    "  tar_target(c_lente, { if (isTRUE(cfg$lent)) Sys.sleep(60); b + 1 }),",
    "  tar_target(sortie, {",
    "    d <- file.path(cfg$out_dir, cfg$ser_code); dir.create(d, recursive = TRUE, showWarnings = FALSE)",
    if (contrat) 'jsonlite::write_json(list(ser = cfg$ser_code), file.path(d, "synth_station-gradients.json"), auto_unbox = TRUE)' else
      c('utils::write.table(data.frame(etape = "16 bis. Contrat station-gradients.json", etat = "non \u00e9crit",',
        '  dans_ce_run = "non", detail = "contrat non \u00e9crit : axe bioclim absent"), file.path(d, "etat_de_preuve.csv"),',
        '  sep = ";", row.names = FALSE, fileEncoding = "UTF-8")'),
    "    c_lente; file.path(d)",
    "  }, format = \"file\")",
    ")"), file.path(dossier, "_targets.R"))
  dossier
}
