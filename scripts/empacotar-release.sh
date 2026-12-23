#!/usr/bin/env bash
# Gera o .deb do doors-release: os textos @...@ dos arquivos vêm do config/doors.env.
#   scripts/empacotar-release.sh <pasta-de-saída>
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); . "$R/config/doors.env"
OUT=${1:?pasta de saída}
BASE=${DOORS_VERSION%%~*}; DEV=""
case "$DOORS_VERSION" in *~dev*) DEV=" dev ${DOORS_VERSION##*~dev}" ;; esac
NOME_BONITO="Doors OS $BASE $DOORS_CODENAME$DEV"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
cp -a "$R/packages/doors-release/raiz/." "$T/"
# só arquivos de texto (a chave em /usr/share/keyrings é binária)
find "$T" -type f -not -path '*/keyrings/*' -exec sed -i \
  -e "s|@NOME_BONITO@|$NOME_BONITO|g" -e "s|@DOORS_VERSION@|$DOORS_VERSION|g" \
  -e "s|@DOORS_CODENAME@|$DOORS_CODENAME|g" -e "s|@MINT_VERSION@|$MINT_VERSION|g" \
  -e "s|@UBUNTU_SUITE@|$UBUNTU_SUITE|g" -e "s|@MINT_SUITE@|$MINT_SUITE|g" -e "s|@DOORS_APT_SUITE@|$DOORS_APT_SUITE|g" -e "s|@DOORS_APT_URL@|$DOORS_APT_URL|g" {} +
"$R/scripts/empacotar-raiz.sh" doors-release "$OUT" "$DOORS_VERSION" "$T"
