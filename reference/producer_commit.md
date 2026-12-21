# Commit du producteur

`git rev-parse HEAD` du dossier du paquet quand ce dossier est la
**racine** d'un dépôt git (un dépôt englobant étranger est ignoré) ;
sinon le `RemoteSha` du paquet installé (`DESCRIPTION`). Sans l'un ni
l'autre : erreur, jamais un faux hash. Si l'arbre a des modifications
non commitées, le hash est gardé et l'attribut `modifie` vaut `TRUE`
([`write_station_contract()`](https://pobsteta.github.io/sylvostation/reference/write_station_contract.md)
écrit alors `producteur.modifie = true`).

## Usage

``` r
producer_commit(dir = find.package("sylvostation"))
```

## Arguments

- dir:

  Dossier du paquet (par défaut celui de sylvostation).

## Value

Une chaîne hexadécimale de 7 à 40 caractères.

## Examples

``` r
if (FALSE) { # \dontrun{
producer_commit()
} # }
```
