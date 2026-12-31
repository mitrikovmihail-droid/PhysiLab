#!/usr/bin/env bash
# Изтегля последния публикуван PhysiLab.apk от същия процес. Без запазен файл не прави нищо.
set -euo pipefail
runs="repos/$GITHUB_REPOSITORY/actions/workflows/release.yml/runs?branch=$GITHUB_REF_NAME&status=success&per_page=1"
run=$(gh api "$runs" --jq '.workflow_runs[0].id // empty')
[[ -n "$run" ]] || { echo "Няма предишно успешно издание."; exit 0; }
id=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$run/artifacts" --jq '[.artifacts[]|select(.name=="PhysiLab.apk" and .expired==false)][0].id // empty')
[[ -n "$id" ]] || { echo "Файлът от изпълнение $run е с изтекъл срок."; exit 0; }
mkdir -p dist
gh api "repos/$GITHUB_REPOSITORY/actions/artifacts/$id/zip" > dist/previous.apk
echo "Предишно издание: изпълнение $run, артефакт $id"
