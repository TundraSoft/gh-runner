#!/usr/bin/env bash
# Registers one ephemeral runner, runs ONE job, then exits; the orchestrator
# (Swarm, compose `restart: always`) starts a fresh container for the next job,
# so nothing carries over between jobs.
set -euo pipefail

if [ -n "${GH_REPO:-}" ]; then
  API="https://api.github.com/repos/${GH_REPO}/actions/runners"
  URL="https://github.com/${GH_REPO}"
elif [ -n "${GH_ORG:-}" ]; then
  API="https://api.github.com/orgs/${GH_ORG}/actions/runners"
  URL="https://github.com/${GH_ORG}"
else
  echo "Set GH_REPO (owner/name) or GH_ORG" >&2
  exit 1
fi

PAT_FILE="${GH_PAT_FILE:-/run/secrets/gh_runner_pat}"
if [ -n "${GH_PAT:-}" ]; then
  PAT="$GH_PAT"
elif [ -r "$PAT_FILE" ]; then
  PAT="$(tr -d '[:space:]' < "$PAT_FILE")"
else
  echo "No token: set GH_PAT, or mount one at $PAT_FILE" >&2
  exit 1
fi
unset GH_PAT

NAME="${RUNNER_NAME_PREFIX:-runner}-$(hostname)-$(head -c4 /dev/urandom | od -An -tx1 | tr -d ' \n')"

token() { # $1 = registration-token | remove-token
  local t
  t="$(curl -fsS -X POST -H "Authorization: Bearer ${PAT}" \
    -H "Accept: application/vnd.github+json" "${API}/$1" | jq -r .token)"
  [ -n "$t" ] && [ "$t" != "null" ] || { echo "Could not get a $1" >&2; return 1; }
  printf '%s' "$t"
}

cleanup() {
  echo "Removing runner ${NAME}"
  ./config.sh remove --token "$(token remove-token)" || true
}

./config.sh --unattended --ephemeral --disableupdate --replace \
  --url "$URL" \
  --token "$(token registration-token)" \
  --name "$NAME" \
  --labels "${RUNNER_LABELS:-docker}" \
  ${RUNNER_GROUP:+--runnergroup "$RUNNER_GROUP"} \
  --work _work

trap 'cleanup; exit 130' INT
trap 'cleanup; exit 143' TERM

./run.sh & wait $!
