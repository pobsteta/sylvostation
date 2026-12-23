# Anciennes versions (origin/main avant la mission 043) des fonctions reecrites en 043,
# gardees ICI comme references : les tests test-equivalence-043.R verifient que les versions
# actuelles rendent les memes valeurs. Copie fidele (deparse), noms prefixes `.ancien`.
# Deux reserves : (1) les messages (stop/warning) different par l'encodage : l'ancien code porte des
# caracteres accentues, le nouveau des \u00e9, le texte est le meme ; (2) `.ancien_climat_bilineaire`
# appelle la `.mailles_safran` ACTUELLE : l'equivalence de l'ensemble se prouve par transitivite
# (`.mailles_safran` est testee contre `.ancien_mailles_safran`, puis `.climat_bilineaire` contre
# `.ancien_climat_bilineaire`).

.ancien_climat_mailles <- function(safran, months) {
    d <- as.data.frame(safran)
    d$an <- as.integer(substr(as.character(d$DATE), 1, 4))
    d$mois <- as.integer(substr(as.character(d$DATE), 5, 6))
    d$cle <- paste(d$LAMBX, d$LAMBY, sep = "_")
    sv <- d[d$mois %in% months, , drop = FALSE]
    p <- stats::aggregate(cbind(p = PRELIQ + PRENEI, etp = ETP) ~ cle + an, data = sv, FUN = sum)
    p <- stats::aggregate(cbind(p, etp) ~ cle, data = p, FUN = mean)
    if ("T" %in% names(d) && any(!is.na(d$T))) {
        t <- stats::aggregate(T ~ cle + an, data = d, FUN = mean)
        t <- stats::aggregate(T ~ cle, data = t, FUN = mean)
    }
    else {
        t <- data.frame(cle = p$cle, T = NA_real_)
    }
    m <- unique(d[, c("cle", "LAMBX", "LAMBY")])
    merge(merge(m, p, by = "cle"), t, by = "cle", all.x = TRUE)
}

.ancien_climat_bilineaire <- function(r, m) {
    mailles <- .mailles_safran(m[, c("LAMBX", "LAMBY")])
    xy <- terra::xyFromCell(r, seq_len(terra::ncell(r)))
    W <- .safran_poids(xy[, 1], xy[, 2], mailles)
    val <- m[match(mailles$maille, m$cle), c("p", "etp", "T")]
    v <- vapply(val, function(z) as.numeric(.safran_interp(rbind(z), W)), numeric(nrow(xy)))
    v <- matrix(v, ncol = 3)
    if (all(is.na(val$T))) 
        v[, 3] <- NA_real_
    terra::values(r) <- v
    r
}

.ancien_t_mailles <- function(safran, months = 1:12) {
    d <- .safran_norm(safran)
    if (!"T" %in% names(d) || all(is.na(d$T))) {
        stop("`safran` n'a pas de temp<U+00E9>rature (colonne T ou T_Q).", call. = FALSE)
    }
    d <- d[!is.na(d$T), , drop = FALSE]
    d$an <- as.integer(substr(as.character(d$DATE), 1, 4))
    d$mois <- as.integer(substr(as.character(d$DATE), 5, 6))
    d <- d[d$mois %in% months, , drop = FALSE]
    if (!nrow(d)) 
        stop("Aucune journ<U+00E9>e SAFRAN pour les mois demand<U+00E9>s.", call. = FALSE)
    d$maille <- paste(d$LAMBX, d$LAMBY, sep = "_")
    ma <- tapply(d$T, list(d$maille, d$an), mean)
    data.frame(maille = rownames(ma), T = rowMeans(ma, na.rm = TRUE), stringsAsFactors = FALSE)
}

.ancien_mailles_safran <- function(safran) {
    m <- unique(safran[, c("LAMBX", "LAMBY")])
    m <- m[stats::complete.cases(m), , drop = FALSE]
    p <- sf::st_as_sf(data.frame(m, x = m$LAMBX * 100, y = m$LAMBY * 100), coords = c("x", "y"), crs = 27572)
    xy <- sf::st_coordinates(sf::st_transform(p, 2154))
    data.frame(maille = paste(m$LAMBX, m$LAMBY, sep = "_"), LAMBX = m$LAMBX, LAMBY = m$LAMBY, x = xy[, 
        1], y = xy[, 2], stringsAsFactors = FALSE)
}

.ancien_read_safran <- function(paths) {
    if (!is.character(paths) || !length(paths) || !all(file.exists(paths))) {
        stop("`paths` doit d<U+00E9>signer des fichiers SAFRAN existants.", call. = FALSE)
    }
    lire <- function(p) {
        d <- utils::read.csv2(p, dec = ".", stringsAsFactors = FALSE, check.names = FALSE, colClasses = "character")
        req <- c("LAMBX", "LAMBY", "DATE", "PRENEI", "PRELIQ", "ETP")
        if (!all(req %in% names(d))) {
            stop("Colonnes SAFRAN absentes de ", basename(p), " : ", paste(setdiff(req, names(d)), collapse = ", "), 
                call. = FALSE)
        }
        d <- d[, intersect(c(req, "T", "FF", "HU", "SSI"), names(d)), drop = FALSE]
        for (v in setdiff(names(d), "DATE")) d[[v]] <- suppressWarnings(as.numeric(d[[v]]))
        d
    }
    l <- lapply(paths, lire)
    cols <- Reduce(intersect, lapply(l, names))
    do.call(rbind, lapply(l, function(d) d[, cols, drop = FALSE]))
}

