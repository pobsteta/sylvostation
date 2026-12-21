# Point d'entree de lancement (mission 316, ADR 0007 de nemetonplateforme, « Le mecanisme de
# relance »). Une application tierce (nemetonshiny, mission 317) lance le pipeline par un seul
# appel documente et sait ou est la sortie, quelle SER elle porte, ou en est le calcul.
# Aucun signal n'est envoye a un processus : l'annulation est le fait de l'appelant.

.erreur_lancement <- function(classe, message) {
  stop(structure(class = c(paste0("sylvostation_prerequis_", classe), "sylvostation_prerequis",
                           "error", "condition"),
                 list(message = message, call = NULL)))
}

# Textes bruts de la configuration et de son `base` (pour reperer ${SYLVIGENESE_DIR}).
.config_texte <- function(config) {
  txt <- paste(readLines(config, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  cfg <- tryCatch(yaml::read_yaml(config), error = function(e) NULL)
  if (is.list(cfg) && is.character(cfg$base) && length(cfg$base) == 1L) {
    b <- file.path(dirname(config), cfg$base)
    if (file.exists(b)) txt <- paste(txt, paste(readLines(b, warn = FALSE, encoding = "UTF-8"),
                                                collapse = "\n"), sep = "\n")
  }
  txt
}

#' Vérifier les prérequis d'un lancement du pipeline
#'
#' Contrôle, **sans rien télécharger ni calculer**, ce qu'il faut pour lancer
#' [run_station()] : le dossier du dépôt cloné avec son `_targets.R` (le script est exclu du
#' paquet par `.Rbuildignore`), une configuration lisible par [read_config()],
#' `SYLVIGENESE_DIR` défini et existant si la configuration (ou son `base`) s'en sert, et le
#' paquet `targets`. GRASS est **facultatif** (MRVBF) et le réseau n'est pas sondé : ils sont
#' dits dans le résultat, pas exigés.
#'
#' Chaque prérequis manquant donne une erreur de classe `sylvostation_prerequis_<cause>`
#' (aussi `sylvostation_prerequis`) : `depot`, `script`, `config`, `sylvigenese`, `targets`.
#'
#' @param depot Dossier du dépôt cloné de sylvostation (contient `_targets.R`).
#' @param config Fichier de configuration (relatif au dépôt, ou absolu). Par défaut
#'   `"config.yml"`.
#' @param script Nom du script du pipeline dans `depot`. Par défaut `"_targets.R"`.
#' @return Une liste (invisible) : `depot` et `config` (chemins absolus), `cfg` (configuration
#'   lue), `grass` (logique : GRASS trouvé ; facultatif), `reseau_requis` (logique :
#'   `offline` est faux ; connexion **non** vérifiée), `avertissements` (texte).
#' @examples
#' d <- tempfile(); dir.create(d)
#' try(check_station_prereqs(d))  # erreur de classe sylvostation_prerequis_script
#' @export
check_station_prereqs <- function(depot, config = "config.yml", script = "_targets.R") {
  if (!is.character(depot) || length(depot) != 1L || !dir.exists(depot)) {
    .erreur_lancement("depot", paste0("Dossier du d\u00e9p\u00f4t introuvable : ",
                                      paste(depot, collapse = ", "), "."))
  }
  depot <- normalizePath(depot, winslash = "/")
  if (!file.exists(file.path(depot, script))) {
    .erreur_lancement("script", paste0("Le d\u00e9p\u00f4t ", depot, " ne contient pas `", script,
                                       "` : il faut le d\u00e9p\u00f4t clon\u00e9, le paquet install\u00e9 ne l'a pas."))
  }
  if (!requireNamespace("targets", quietly = TRUE)) {
    .erreur_lancement("targets", "Le paquet `targets` est requis (Suggests) : install.packages(\"targets\").")
  }
  cfgf <- if (grepl("^(/|[A-Za-z]:)", config)) config else file.path(depot, config)
  if (!file.exists(cfgf)) {
    .erreur_lancement("config", paste0("Configuration introuvable : ", cfgf, "."))
  }
  cfgf <- normalizePath(cfgf, winslash = "/")
  avert <- character(0)
  sylv <- grepl("${SYLVIGENESE_DIR}", .config_texte(cfgf), fixed = TRUE)
  if (sylv) {
    d <- Sys.getenv("SYLVIGENESE_DIR")
    if (!nzchar(d) || !dir.exists(d)) {
      .erreur_lancement("sylvigenese", paste0("La configuration ", basename(cfgf),
        " lit `${SYLVIGENESE_DIR}` : la variable d'environnement est absente ou ne d\u00e9signe pas un dossier."))
    }
  }
  cfg <- withr::with_dir(depot, tryCatch(read_config(cfgf), error = function(e) {
    .erreur_lancement("config", paste0("Configuration illisible : ", conditionMessage(e)))
  }))
  grass <- nzchar(Sys.which("grass"))
  if (!grass) avert <- c(avert, "GRASS absent : le MRVBF (facultatif) sera d\u00e9clar\u00e9 non calcul\u00e9 dans l'\u00e9tat de preuve.")
  reseau <- !isTRUE(cfg$demo) && !isTRUE(cfg$offline)
  if (reseau) avert <- c(avert, "`offline: false` : le calcul t\u00e9l\u00e9charge des donn\u00e9es ; la connexion n'est pas v\u00e9rifi\u00e9e ici.")
  invisible(list(depot = depot, config = cfgf, cfg = cfg, grass = grass,
                 reseau_requis = reseau, avertissements = avert))
}

#' Lancer le calcul de station depuis une autre application
#'
#' Un seul appel : vérifie les prérequis ([check_station_prereqs()]), puis lance
#' `targets::tar_make()` **dans le dossier du dépôt** avec la configuration et le magasin
#' donnés, puis dit où est la sortie. Le dossier courant et la variable `SYLVOSTATION_CONFIG`
#' de l'appelant sont rétablis à la sortie. Le calcul s'exécute dans le processus appelant
#' (`callr_function = NULL`, comme `README.md`) : pour ne pas bloquer une application, la lancer
#' dans un processus à part, par exemple `callr::r_bg()`. Les options de `targets`
#' (`tar_option_set()`) sont remises à zéro avant et après le calcul.
#'
#' **Progression** : [station_progress()] lit le magasin sans lancer de calcul, depuis un autre
#' processus. **Annulation** : c'est l'appelant qui arrête **son** processus par son identifiant
#' (`p <- callr::r_bg(...)` puis `p$kill()`) ; sylvostation n'envoie aucun signal. Un magasin
#' interrompu reste relisable, et un nouveau [run_station()] reprend : les cibles déjà
#' terminées ne sont pas refaites.
#'
#' @param depot Dossier du dépôt cloné de sylvostation.
#' @param config Fichier de configuration (relatif au dépôt, ou absolu).
#' @param store Magasin `targets` (relatif au dépôt, ou absolu). Par défaut `"_targets"`.
#' @param script Script du pipeline dans `depot`. Par défaut `"_targets.R"`.
#' @param ... Arguments passés à `targets::tar_make()` (par exemple `names`, `reporter`).
#' @return Une liste (invisible) : `sortie` (chemin absolu du dossier `out_dir/<SER>/`, `NA` si
#'   introuvable ; après une relance à l'identique, où rien n'est réécrit, le dossier de la SER de la
#'   configuration), `ser` (code de la SER portée par la sortie, lu dans le contrat sinon déduit
#'   du dossier ; `NA` si inconnue), `contrat` (chemin du `station-gradients.json` écrit, sinon
#'   `NA` avec, dans l'attribut `raison`, la raison lue dans la ligne « 16 bis » de l'état de
#'   preuve), `duree_s`, `prerequis` (résultat de [check_station_prereqs()] sans `cfg`).
#' @examples
#' \dontrun{
#' r <- run_station("~/dev/sylvostation", "config.yml", store = "data/_targets")
#' r$sortie; r$ser; r$contrat
#' # sans bloquer : p <- callr::r_bg(function(...) sylvostation::run_station(...), args = list(...))
#' # annuler : p$kill()
#' }
#' @export
run_station <- function(depot, config = "config.yml", store = "_targets", script = "_targets.R", ...) {
  pre <- check_station_prereqs(depot, config, script)
  debut <- Sys.time()
  store_abs <- if (grepl("^(/|[A-Za-z]:)", store)) store else file.path(pre$depot, store)
  # Le calcul tourne dans ce processus (`callr_function = NULL`) : les options `targets` laissees
  # par un appel precedent (format, envir...) changeraient les reglages des cibles, qui seraient
  # jugees perimees et refaites (essai rouge puis vert, mission 316 reprise 1). On part donc d'options
  # neuves, et on les remet a zero ensuite pour ne rien laisser a l'appelant.
  targets::tar_option_reset()
  on.exit(targets::tar_option_reset(), add = TRUE)
  withr::with_dir(pre$depot, withr::with_envvar(c(SYLVOSTATION_CONFIG = pre$config), {
    # environnement vierge (enfant de l'environnement global) : sinon `targets` voit les variables
    # locales de cette fonction (`pre`, `debut`...) comme des objets globaux du pipeline
    args <- list(script = file.path(pre$depot, script), store = store_abs, callr_function = NULL, ...)
    eval(as.call(c(list(quote(targets::tar_make)), args)), envir = new.env(parent = globalenv()))
  }))
  res <- .localiser_sortie(pre$cfg, pre$depot, debut)
  pre$cfg <- NULL
  invisible(c(res, list(duree_s = as.numeric(difftime(Sys.time(), debut, units = "secs")),
                        prerequis = pre)))
}

# Dossier de sortie, SER et contrat. La SER peut etre deduite du contour (emprise: commune) :
# on regarde donc les dossiers de out_dir ecrits depuis `debut` (le plus recent), et on lit la
# SER dans le contrat s'il existe.
.localiser_sortie <- function(cfg, depot, debut) {
  out <- if (grepl("^(/|[A-Za-z]:)", cfg$out_dir)) cfg$out_dir else file.path(depot, cfg$out_dir)
  noms <- c("station-gradients.json", "synth_station-gradients.json", "etat_de_preuve.csv",
            "synth_etat_de_preuve.csv")
  cand <- if (dir.exists(out)) list.dirs(out, recursive = FALSE) else character(0)
  mt <- vapply(cand, function(d) {
    f <- file.path(d, noms); f <- f[file.exists(f)]
    if (length(f)) max(as.numeric(file.mtime(f))) else NA_real_
  }, numeric(1))
  tous <- cand[!is.na(mt)]; mt_tous <- mt[!is.na(mt)]
  recent <- mt_tous >= as.numeric(debut) - 1
  # relance a l'identique (tout « skipped ») : rien n'est reecrit, on se rabat sur out_dir/<SER> de
  # la configuration, sinon (SER deduite du contour) sur le dossier le plus recemment ecrit.
  cand <- if (any(recent)) tous[recent] else {
    dc <- tous[basename(tous) %in% cfg$ser_code]
    if (length(dc)) dc else tous
  }
  mt <- if (any(recent)) mt_tous[recent] else mt_tous[match(cand, tous)]
  if (!length(cand)) {
    return(list(sortie = NA_character_, ser = NA_character_, contrat = structure(NA_character_,
                raison = "aucun fichier de sortie dans out_dir")))
  }
  sortie <- normalizePath(cand[which.max(mt)], winslash = "/")
  jf <- file.path(sortie, c("station-gradients.json", "synth_station-gradients.json"))
  jf <- jf[file.exists(jf)]
  if (length(jf)) {
    ser <- tryCatch(jsonlite::read_json(jf[1])$ser, error = function(e) NULL)
    return(list(sortie = sortie, ser = if (is.character(ser) && length(ser) == 1L) ser else basename(sortie),
                contrat = jf[1]))
  }
  raison <- "ligne \u00ab 16 bis \u00bb absente de l'\u00e9tat de preuve"
  ep <- file.path(sortie, c("etat_de_preuve.csv", "synth_etat_de_preuve.csv"))
  ep <- ep[file.exists(ep)]
  if (length(ep)) {
    t <- tryCatch(utils::read.table(ep[1], sep = ";", header = TRUE, quote = "\"",
                                    fileEncoding = "UTF-8", stringsAsFactors = FALSE),
                  error = function(e) NULL)
    i <- if (is.null(t)) integer(0) else grep("^16 bis", t$etape)
    if (length(i)) raison <- t$detail[i[1]]
  }
  list(sortie = sortie, ser = basename(sortie), contrat = structure(NA_character_, raison = raison))
}

#' Lire la progression d'un calcul, sans lancer de calcul
#'
#' Lecture seule du magasin `targets` : peut être appelée depuis un autre processus pendant
#' qu'un [run_station()] calcule. Rien n'est écrit ni exécuté.
#'
#' Le total est le nombre de cibles que le magasin connaît (progression ou métadonnées) : il
#' peut croître au fil d'un premier calcul. Un magasin absent donne `etat = "absent"`.
#'
#' @param store Magasin `targets` (par défaut `"_targets"`, relatif au dossier courant).
#' @return Une liste : `etat` (`"absent"`, `"en_cours"`, `"erreur"` ou `"termine"`), `total`,
#'   `terminees`, `en_cours` (noms), `erreurs` (noms), `derniere` (nom de la dernière cible
#'   terminée ou en cours, `NA` si aucune), `part` (terminées / total, `NA` si total nul).
#' @examples
#' station_progress(tempfile())$etat
#' @export
station_progress <- function(store = "_targets") {
  vide <- list(etat = "absent", total = 0L, terminees = 0L, en_cours = character(0),
               erreurs = character(0), derniere = NA_character_, part = NA_real_)
  if (!requireNamespace("targets", quietly = TRUE)) {
    stop("Le paquet `targets` est requis (Suggests).", call. = FALSE)
  }
  if (!dir.exists(file.path(store, "meta"))) return(vide)
  p <- tryCatch(targets::tar_progress(store = store), error = function(e) NULL)
  if (is.null(p) || !NROW(p)) return(vide)
  # fichier ecrit par un autre processus : l'ordre des lignes suit l'ecriture
  nom <- as.character(p$name); pr <- as.character(p$progress)
  fin <- nom[pr %in% c("completed", "skipped")]
  cours <- nom[pr %in% c("dispatched", "started")]
  err <- nom[pr %in% c("errored", "canceled")]
  actifs <- nom[!pr %in% "queued"]
  total <- length(unique(nom))
  etat <- if (length(err)) "erreur" else if (length(cours)) "en_cours" else
    if (length(fin) >= total) "termine" else "en_cours"
  list(etat = etat, total = total, terminees = length(unique(fin)), en_cours = cours,
       erreurs = err, derniere = if (length(actifs)) utils::tail(actifs, 1L) else NA_character_,
       part = if (total) length(unique(fin)) / total else NA_real_)
}
