#!/usr/bin/env bash
# Starts the deploy workflow in the private server repo and waits for the result.
set -euo pipefail
[[ -n ${DEPLOY_REPO:-} ]] || { echo "::error::the DEPLOY_REPO variable is not set"; exit 1; }

source="mastodon run $GITHUB_RUN_ID.$GITHUB_RUN_ATTEMPT"
gh api --method POST "repos/$DEPLOY_REPO/actions/workflows/deploy.yml/dispatches" \
  -f ref=main -f "inputs[commit]=$COMMIT" -f "inputs[allow_new_series]=$ALLOW_NEW_SERIES" -f "inputs[source]=$source"
echo "Asked for a deploy of $COMMIT"

id=
for _ in {1..24}; do
  sleep 5
  id=$(gh api "repos/$DEPLOY_REPO/actions/workflows/deploy.yml/runs?event=workflow_dispatch&per_page=30" |
    jq -r --arg source "($source)" 'first(.workflow_runs[] | select(.display_title | endswith($source)) | .id) // empty') || id=
  [[ -z $id ]] || break
done
[[ -n $id ]] || { echo "::error::the deploy did not start"; exit 1; }
echo "Details, for people with access: https://github.com/$DEPLOY_REPO/actions/runs/$id"

while true; do
  sleep 15
  result=$(gh api "repos/$DEPLOY_REPO/actions/runs/$id" --jq '.status + " " + (.conclusion // "")') || continue
  case $result in
    "completed success") echo "Deployed"; exit 0 ;;
    completed*) echo "::error::the deploy finished with: ${result#completed }"; exit 1 ;;
  esac
done
