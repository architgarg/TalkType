#!/usr/bin/env bash
# Pulls the latest upstream VoiceInk into main, pushes it, and tags a TalkType build.
# The tag push triggers .github/workflows/talktype-release.yml, which builds and publishes the release.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

[ -z "$(git status --porcelain)" ] || { echo "Working tree has changes; commit or stash first." >&2; exit 1; }

git checkout main
git pull --ff-only origin main
# Upstream tags stay local (used for the version number); they are never pushed to origin.
git fetch upstream --tags
git merge --no-edit upstream/main
git push origin main

if git tag --points-at HEAD | grep -q '^tt-'; then
  echo "This commit is already tagged ($(git tag --points-at HEAD | grep '^tt-')). Nothing new to build."
  exit 0
fi

UPSTREAM_VERSION="$(git describe --tags --abbrev=0 --match 'v*' upstream/main)"
TAG="tt-$UPSTREAM_VERSION"
# Upstream commits after their last tag: keep the version, add a timestamp.
if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null; then
  TAG="$TAG.$(date +%Y%m%d%H%M)"
fi

git tag "$TAG"
git push origin "$TAG"
echo "Pushed $TAG. Build: https://github.com/architgarg/TalkType/actions"
