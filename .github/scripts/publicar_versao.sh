#!/usr/bin/env bash
# Cria a tag e a release de cada commit "🚀  v x.y.z" que chegou à main.
# Uso: publicar_versao.sh <commit anterior da main> <commit atual da main>
# Codificação deste arquivo: UTF-8 sem BOM, com fim de linha LF.
set -euo pipefail

antes=$1
depois=$2

erro() {
  echo "::error::$1"
  exit 1
}

if git cat-file -e "$antes^{commit}" 2>/dev/null; then
  commits=$(git rev-list --reverse "$antes..$depois")
else
  commits=$depois
fi

# O final opcional "(#12)" é o que o GitHub acrescenta em um squash.
padrao='^🚀 +v ?([0-9]+\.[0-9]+\.[0-9]+)( \(#[0-9]+\))?$'

for commit in $commits; do
  titulo=$(git log -1 --format=%s "$commit")
  [[ $titulo =~ $padrao ]] || continue
  versao=${BASH_REMATCH[1]}
  tag="v$versao"

  if gh release view "$tag" >/dev/null 2>&1; then
    echo "A release $tag já existe."
    continue
  fi

  no_app=$(git show "$commit:app/pubspec.yaml" | sed -n 's/^version: *\([0-9.]*\).*/\1/p')
  [[ $no_app == "$versao" ]] ||
    erro "O commit fecha a $versao, mas o app/pubspec.yaml diz $no_app."

  mudancas=$(git show "$commit:CHANGELOG.md" |
    awk -v v="$versao" '/^## /{dentro = ($2 == v); next} dentro')
  [[ -n ${mudancas//[[:space:]]/} ]] ||
    erro "O CHANGELOG.md não tem as mudanças da versão $versao."

  issues=$({ git log -1 --format=%b "$commit"; echo "$mudancas"; } |
    { grep -oE '#[0-9]+' || true; } | sort -t '#' -k 2 -n -u | paste -sd ' ' | sed 's/ /, /g')
  [[ -n $issues ]] || erro "Nenhuma issue citada na versão $versao."

  printf '## O que mudou\n%s\n\n**Issues desta versão:** %s\n' "$mudancas" "$issues" |
    gh release create "$tag" --target "$commit" --title "$tag" --notes-file -
  echo "Release $tag criada no commit $commit."
done
