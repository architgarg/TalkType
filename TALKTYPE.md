# TalkType maintainer guide

TalkType is a self-built, rebranded copy of [VoiceInk](https://github.com/Beingpax/VoiceInk) (GPL v3).
This repo tracks upstream VoiceInk unchanged. Branding is applied **on CI at build time**, and CI publishes the app to [Releases](https://github.com/architgarg/TalkType/releases).

`README.md` and everything else outside the files listed below belong to upstream. Don't edit them, or pulls will conflict.

## Update TalkType (start here)

Do this when you want the latest VoiceInk changes in TalkType. You can follow it yourself, or open Claude Code in this repo and say *"follow TALKTYPE.md to update TalkType"*.

1. **Run `scripts/talktype/release.sh`.** If it prints "No upstream changes", you're done: nothing to build.
2. **Otherwise it merges upstream, pushes, and tags a build.** Watch the run: `gh run watch -R architgarg/TalkType` (or the Actions tab). It takes about 20 minutes.
3. **If the run fails**, read the log (`gh run view <id> --log-failed`) and use [When a build fails](#when-a-build-fails). Fix only our files, commit to `main`, then tag again: `git tag tt-v<version>.$(date +%Y%m%d%H%M) && git push origin <tag>`. Repeat until green.
4. **Done when** the release page lists `TalkType-<tag>.zip`. Then install it (see [Installing a build](#installing-a-build)).

Stop and ask the human before: allowing a secret GitHub blocked, force-pushing, deleting tags or releases, or resolving a merge conflict in an upstream file.

## Files that are ours

| Path | What it does |
|---|---|
| `TALKTYPE.md` | This guide |
| `scripts/talktype/release.sh` | One command: pull upstream, push, tag a build |
| `scripts/talktype/rebrand.sh` | Turns the VoiceInk checkout into TalkType. CI runs it before building |
| `branding/talktype/` | Icons: `AppIcon.svg` (source), `AppIcon-1024.png` (used by the build), `menuBarIcon.*`, `AppIcon-animated.svg` (not used yet) |
| `.github/workflows/talktype-release.yml` | Builds on a `tt-v*` tag push and attaches the zip to a release |

Upstream never touches these paths, so `git merge upstream/main` stays conflict-free.

## Remotes

| Remote | Points at | Use |
|---|---|---|
| `origin` | `architgarg/TalkType` | Push here |
| `upstream` | `Beingpax/VoiceInk` | Pull only |

After a fresh clone, add upstream again:

```sh
git remote add upstream git@github.com:Beingpax/VoiceInk.git
```

## What release.sh does

It checks the working tree is clean, fetches upstream, and exits if upstream has nothing newer than the last `tt-*` build. Otherwise it merges `upstream/main` into `main`, pushes, then tags `tt-v<upstream version>` (adding `.YYYYMMDDHHMM` if that tag already exists) and pushes the tag. The tag push starts CI, which publishes `TalkType-<tag>.zip` on the Releases page.

## Rebuild without new upstream code

For example, after changing the icon:

- **Actions → TalkType Release → Run workflow** and enter an existing `tt-*` tag. That builds the code *at that tag*, so the change has to be in the tag.
- Or tag the current `main` yourself: `git tag tt-v2.27.$(date +%Y%m%d%H%M) && git push origin <that tag>`.

## Changing the branding

| Change | Where |
|---|---|
| App icon | Replace `branding/talktype/AppIcon-1024.png` (1024×1024). Keep `AppIcon.svg` as the source and export with `rsvg-convert -w 1024 -h 1024 AppIcon.svg -o AppIcon-1024.png` |
| Menu bar icon | `branding/talktype/menuBarIcon.png`: black on transparent, rendered as a template image |
| App name, bundle ID, update feed | Variables at the top of `scripts/talktype/rebrand.sh` |
| Text in the app | `rebrand.sh` step 3: replaces the word "VoiceInk" in Swift strings, `.xcstrings` catalogs and `Info.plist` |

Commit the change, then build a new tag (see above). To try the rebrand locally without committing it:

```sh
git worktree add /tmp/tt HEAD && (cd /tmp/tt && scripts/talktype/rebrand.sh && git diff --stat)
git worktree remove --force /tmp/tt
```

## Don't

- **Don't commit the output of `rebrand.sh`.** Keeping `main` equal to upstream plus our files is what makes pulls painless.
- **Don't `git push --tags`.** Your clone has all of upstream's tags (`v2.27`, …). Push only `main` and `tt-*` tags.
- **Don't use GitHub's "Create release" for upstream tags.** Upstream commits don't contain our workflow, so nothing builds.
- **Don't edit `README.md`, `Makefile` or other upstream files.** Change them inside `rebrand.sh` at build time instead.
- **Don't make the repo private.** macOS runner minutes are free for public repos and expensive for private ones.

## When a build fails

| Symptom in the Actions log | Fix |
|---|---|
| `rebrand: expected '…' in <file>. Upstream changed` | Upstream moved something `rebrand.sh` depends on. Update the matching step in `rebrand.sh` |
| `is using Swift tools version X but the installed version is Y` | Upstream needs a newer Swift. Bump `runs-on:` in the workflow to a newer `macos-*` image |
| `Could not find built TalkType.app` | The Makefile output path changed. Check step 1 of `rebrand.sh` (the `VoiceInk.app` rename) |
| Push rejected: "Push cannot contain secrets" | Old keys in upstream history. Allow them with the link GitHub prints; don't rewrite history |

## Installing a build

```sh
unzip TalkType-<tag>.zip
xattr -dr com.apple.quarantine TalkType.app   # ad-hoc signed, so Gatekeeper blocks it otherwise
mv TalkType.app /Applications/
```

## Known limits

- **Permissions reset after each update.** Every build gets a new ad-hoc signature, so re-grant Accessibility and Microphone in System Settings. A self-signed certificate stored as a CI secret would fix this (not set up yet).
- **No auto-update.** Sparkle points at `talktype-appcast.xml`, which doesn't exist yet, so "Check for Updates" shows an error. Download new builds from Releases.
- **Leftover upstream text.** "TalkType Pro" (the old licence screen) still appears, and docs links go to tryvoiceink.com. It's cosmetic: local builds are always licensed.
- **No iCloud sync.** Local builds turn it off.
