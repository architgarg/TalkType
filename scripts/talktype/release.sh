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

LAST_BUILD="$(git describe --tags --abbrev=0 --match 'tt-*' 2>/dev/null || true)"
if [ -n "$LAST_BUILD" ] && git merge-base --is-ancestor upstream/main "$LAST_BUILD"; then
  echo "No upstream changes since $LAST_BUILD. Nothing to build."
  exit 0
fi

git merge --no-edit upstream/main
git push origin main

UPSTREAM_VERSION="$(git describe --tags --abbrev=0 --match 'v*' upstream/main)"
TAG="tt-$UPSTREAM_VERSION"
# Upstream commits after their last tag: keep the version, add a timestamp.
if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null; then
  TAG="$TAG.$(date +%Y%m%d%H%M)"
fi

git tag "$TAG"
git push origin "$TAG"
echo "Pushed $TAG. Build: https://github.com/architgarg/TalkType/actions"
