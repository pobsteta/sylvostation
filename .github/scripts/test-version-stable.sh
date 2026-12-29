#!/bin/sh
# Test de version-stable.sh dans un dépôt git jetable.
set -eu
ici=$(cd "$(dirname "$0")" && pwd)
racine=$(cd "$ici/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q .
git -c user.name=t -c user.email=t@example.org commit -q --allow-empty -m init
git tag v2026.12.8

cas() { # version attendu
  printf 'Package: x\nVersion: %s\n' "$1" > DESCRIPTION
  obtenu=$("$ici/version-stable.sh")
  case "$obtenu" in
    "$2"*) echo "ok $1 -> $obtenu" ;;
    *) echo "ECHEC $1 : attendu « $2 », obtenu « $obtenu »" >&2; exit 1 ;;
  esac
}
cas 2026.12.8.9000 "pas de release : version non stable"
cas 2026.12.8 "pas de release : le tag"
cas 2026.12.9 "v2026.12.9"

# La version du dépôt : en développement (.9000), elle ne publie rien.
reel=$(sed -n 's/^Version:[[:space:]]*//p' "$racine/DESCRIPTION")
case "$reel" in
  *.9000) cas "$reel" "pas de release" ;;
esac
