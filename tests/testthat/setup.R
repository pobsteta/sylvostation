# targets refuse de relire un store contenant du code tar_format() hors session interactive
# sans confirmation (mission 195) : les tests ne dependent plus de l'environnement.
withr::local_envvar(TAR_ASK = "false", .local_envir = testthat::teardown_env())
