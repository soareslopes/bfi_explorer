#!/usr/bin/env bash
# Publica o site no GitHub Pages (soareslopes/bfi_explorer, ramo main, raiz).
# Corre dentro do clone local do repositorio.
#
#   ./_build/publicar.sh                       gera e mostra o que mudaria, sem commit
#   ./_build/publicar.sh --enviar              gera, faz commit e envia
#   ./_build/publicar.sh --enviar "mensagem"   idem, com mensagem de commit
#
# O repositorio e publico. Os dados de detalhe (indicadores, valores normalizados, pesos)
# vivem na pasta privada dados_site (ver _build/1_dados.py) e nunca entram aqui.
# Este script recusa publicar se encontrar na pasta dados/ algo fora da lista dos cinco
# ficheiros permitidos, ficheiros privados em qualquer sitio, ou rasto desses dados.
set -euo pipefail

BASE=https://soareslopes.github.io/bfi_explorer/
SITE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENVIAR=${1:-}
MSG=${2:-Actualiza o site}
cd "$SITE"

ramo=$(git rev-parse --abbrev-ref HEAD)
[ "$ramo" = main ] || { echo "ERRO: estou no ramo $ramo, nao em main"; exit 1; }

echo "==> a actualizar o clone (git pull)"
git pull --ff-only --quiet origin main

echo "==> a gerar o site com BASE_URL=$BASE"
python3 _build/1_dados.py
BFI_BASE_URL="$BASE" python3 _build/2_paginas.py

echo "==> a verificar que nenhum dado de detalhe vai para o repositorio publico"
PERMITIDOS="bfi_2018_metodo2025.geojson bfi_2018_original.geojson bfi_2025.geojson bfi_municipios.csv portugal.json"
for f in dados/*; do
  nome=$(basename "$f")
  case " $PERMITIDOS " in *" $nome "*) ;; *) echo "ERRO: dados/$nome nao esta na lista permitida"; exit 1;; esac
done
proibidos=$(find . -path ./.git -prune -o \( -type l -o -name 'bfi_indicadores.csv' -o -name 'fonte_contexto_*' \
             -o -name 'build_dados_site.py' -o -name 'bfi_full.csv' -o -name 'dados_site' \) -print)
if [ -n "$proibidos" ]; then
  echo "ERRO: ficheiros privados ou ligacoes simbolicas dentro do repositorio:"; echo "$proibidos"; exit 1
fi
if grep -rlE 'norm_20(18|25)|peso_na_dimensao|bruto_2025|valor_2025' . --exclude-dir=.git \
     --include='*.html' --include='*.js' --include='*.csv' --include='*.json' --include='*.geojson' | grep -q .; then
  echo "ERRO: encontrei colunas de detalhe nos ficheiros do site"; exit 1
fi

if [ -z "$(git status --porcelain)" ]; then
  echo "==> nada mudou, nada a publicar"; exit 0
fi

echo "==> alteracoes:"
git status --short | head -20
git diff --stat | tail -1

if [ "$ENVIAR" != "--enviar" ]; then
  echo
  echo "==> simulacao (nada foi enviado). Para publicar mesmo: ./_build/publicar.sh --enviar"
  exit 0
fi

git add -A
git commit --quiet -m "$MSG

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
git push --quiet origin main
echo "==> enviado. O Pages leva cerca de um minuto a reconstruir."
echo "    $BASE"
