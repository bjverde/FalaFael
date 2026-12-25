#!/usr/bin/env bash
# Cria a tag e a release de cada commit "🚀  v x.y.z" que chegou à main.
# Quando este arquivo muda, ou em uma execução manual (sem o commit anterior),
# cria também as das versões anteriores à automação que ainda faltarem.
# Uso: publicar_versao.sh <commit anterior da main> <commit atual da main>
# Codificação deste arquivo: UTF-8 sem BOM, com fim de linha LF.
set -euo pipefail

antes=$1
depois=$2
falhas=0

# Versões anteriores à automação, da mais antiga para a mais nova.
# A 0.5.0 não saiu separada.
antigas=(
  0.1.0:c7532c3a4c655bf8964478b37c67e34ac9cac3db
  0.2.0:e84ce4619d33b9413f8d04b230af61adf4cb3dec
  0.3.0:4290c824691a2c990a83f60b850ef6caf2261ab6
  0.4.0:9d4224037d7c794a831b02450e7b640abbf4103c
  0.6.0:e6528e9506bf8af471868a5e7048b31c977c5182
)

falha() {
  echo "::error::$1"
  falhas=1
}

# Todas as issues fechadas, uma por linha: número, momento do fechamento e título.
fechadas=$(gh api --paginate "repos/$GITHUB_REPOSITORY/issues?state=closed&per_page=100" \
  --jq '.[] | select(.pull_request == null) | "\(.number) \(.closed_at | fromdateiso8601) \(.title)"')

# publicar <versão> <commit> <fechadas até este momento, em segundos>
publicar() {
  local versao=$1 commit=$2 limite=$3 tag="v$1"
  local anterior mudancas citadas issues

  if gh release view "$tag" >/dev/null 2>&1; then
    echo "A release $tag já existe."
    return
  fi

  mudancas=$(git show "$depois:CHANGELOG.md" |
    awk -v v="$versao" '/^## /{dentro = ($2 == v); next} dentro')
  if [[ -z ${mudancas//[[:space:]]/} ]]; then
    falha "O CHANGELOG.md não tem as mudanças da versão $versao."
    return
  fi

  # Issues citadas nos commits desde a versão anterior e já fechadas.
  anterior=$(git describe --tags --abbrev=0 --match 'v[0-9]*' "$commit^" 2>/dev/null || true)
  citadas=$(git log --format=%B "${anterior:+$anterior..}$commit" |
    { grep -oE '#[0-9]+' || true; } | tr -d '#' | sort -nu)
  issues=$(awk -v limite="$limite" '
    NR == FNR { citada[$1]; next }
    ($1 in citada) && $2 <= limite {
      numero = $1; sub(/^[0-9]+ [0-9]+ /, ""); print "- #" numero " " $0
    }' <(echo "$citadas") <(echo "$fechadas" | sort -n))
  if [[ -z $issues ]]; then
    falha "Nenhuma issue fechada foi citada nos commits da versão $versao."
    return
  fi

  if printf '## O que mudou\n%s\n\n## Issues desta versão\n\n%s\n' "$mudancas" "$issues" |
    gh release create "$tag" --target "$commit" --title "$tag" --notes-file -; then
    echo "Release $tag criada no commit $commit."
    git tag "$tag" "$commit" 2>/dev/null || true
  else
    falha "O GitHub recusou a release $tag."
  fi
}

# Marca as versões antigas só nesta cópia, para achar sempre a versão anterior.
for item in "${antigas[@]}"; do
  git tag "v${item%%:*}" "${item##*:}" 2>/dev/null || true
done

if git cat-file -e "$antes^{commit}" 2>/dev/null; then
  commits=$(git rev-list --reverse "$antes..$depois")
  mudou=$(git diff --name-only "$antes" "$depois" -- .github/scripts/publicar_versao.sh)
else
  commits=$depois
  mudou=sim
fi

if [[ -n $mudou ]]; then
  for item in "${antigas[@]}"; do
    commit=${item##*:}
    # O GitHub fecha as issues alguns segundos depois do merge; 5 minutos bastam e
    # deixam de fora as que só foram concluídas em versões seguintes.
    publicar "${item%%:*}" "$commit" $(($(git log -1 --format=%ct "$commit") + 300))
  done
fi

# O final opcional "(#12)" é o que o GitHub acrescenta em um squash.
padrao='^🚀 +v ?([0-9]+\.[0-9]+\.[0-9]+)( \(#[0-9]+\))?$'

for commit in $commits; do
  titulo=$(git log -1 --format=%s "$commit")
  [[ $titulo =~ $padrao ]] || continue
  versao=${BASH_REMATCH[1]}

  no_app=$(git show "$commit:app/pubspec.yaml" | sed -n 's/^version: *\([0-9.]*\).*/\1/p')
  if [[ $no_app != "$versao" ]]; then
    falha "O commit fecha a $versao, mas o app/pubspec.yaml diz $no_app."
    continue
  fi
  publicar "$versao" "$commit" "$(date +%s)"
done

exit "$falhas"
