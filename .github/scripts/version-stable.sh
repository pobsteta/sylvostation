#!/bin/sh
# Décide de la publication d'après la Version de DESCRIPTION, comme nemeton (ADR 0005).
# Usage : version-stable.sh [DESCRIPTION]
# Écrit « vAAAA.M.N » si la version est stable et sans tag, sinon « pas de release : <raison> ».
set -eu
v=$(sed -n 's/^Version:[[:space:]]*//p' "${1:-DESCRIPTION}" | tr -d '[:space:]')
if ! printf '%s\n' "$v" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
  echo "pas de release : version non stable ($v)"
elif git rev-parse -q --verify "refs/tags/v$v" >/dev/null; then
  echo "pas de release : le tag v$v existe déjà"
else
  echo "v$v"
fi
