#!/usr/bin/env bash
# Asserts the image's contract without registering anything with GitHub.
set -euo pipefail
IMAGE="$1"; EXPECTED="${2:-}"

run() { docker run --rm --platform linux/amd64 --entrypoint bash "$IMAGE" -c "$1"; }

version="$(run './config.sh --version 2>/dev/null' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | tail -n1)"
echo "runner $version"
[ -z "$EXPECTED" ] || [ "$version" = "$EXPECTED" ] || { echo "expected runner $EXPECTED"; exit 1; }
[ "$(run 'id -un')" = "runner" ] || { echo "not running as runner"; exit 1; }
run 'google-chrome --version'
run 'google-chrome --headless=new --no-sandbox --disable-gpu --dump-dom "data:text/html,<p>ok</p>"' | grep -q '<p>ok</p>'
run 'git --version && unzip -v | head -1 && jq --version && curl --version | head -1 && gh --version | head -1 && openssl version'
run 'sudo -n true' || { echo "runner has no passwordless sudo"; exit 1; }

# Without a target the entrypoint must refuse, not hang.
if out="$(docker run --rm --platform linux/amd64 "$IMAGE" 2>&1)"; then echo "entrypoint ran without GH_REPO/GH_ORG"; exit 1; fi
echo "$out" | grep -q 'Set GH_REPO' || { echo "unexpected: $out"; exit 1; }
echo "smoke ok"
