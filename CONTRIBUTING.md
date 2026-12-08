# Contributing to Henkan

Thanks for spending time with Henkan. Small, focused changes are easiest to
review and safest to release.

## Before you start

- Node.js 22.12 or newer
- Rust stable
- Platform prerequisites for [Tauri](https://v2.tauri.app/start/prerequisites/)

```bash
git clone https://github.com/kaanreal/henkan.git
cd henkan
npm ci
cp src-tauri/.env.example src-tauri/.env
```

`src-tauri/.env` is local-only. Do not commit keys or analytics credentials.

## Everyday commands

```bash
npm run dev            # run the app in development
npm run build          # type-check and build the web bundle
npm run lint           # lint TypeScript and React
npm run test:updater   # test release-manifest generation
npm run test:release   # test release-manifest and changelog generation
cargo test --manifest-path src-tauri/Cargo.toml
```

If you change Rust formatting, also run `cargo fmt --check` from `src-tauri`.

## Releasing

1. From `main`, run **Prepare Release** with an exact stable version, such as
   `1.10.0`. It synchronizes the app version files, pushes the tag, and opens a
   draft GitHub Release.
2. Write the draft release notes. From `main`, run **Release & Build** with the
   tag and asset upload enabled. It builds from that tag and stages the bundles
   and updater manifest on the draft. The updater uses the draft notes,
   so finalize them before building.
3. Check the draft downloads, then publish it in GitHub. **Publish to Package
   Managers** submits AUR, Chocolatey, Homebrew, and WinGet independently, and
   synchronizes the checked-in recipes and `CHANGELOG.md` on `main`.

Never replace an asset or move a tag after publication: package managers pin the
original checksums. Use a new version for a different build, or **Restore Release
Assets** to recover missing original files. If you publish using the Actions
`GITHUB_TOKEN` (including a recovery workflow), GitHub does not trigger other
workflows; dispatch **Publish to Package Managers** manually.

## A calm contribution flow

1. Open an issue first for a larger change, so the direction is clear.
2. Branch from `main` with a short, descriptive name.
3. Keep one concern per pull request.
4. Add or update tests when behaviour changes.
5. Include a screenshot for visible UI work and list the commands you ran.

## Commit messages

Write concise, human-readable commit subjects. There is no required prefix or
commit format, and an emoji at the beginning is welcome when it helps set the
mood.

```text
🌸 add pack banner preview
🐛 fix preview timing
🧹 simplify converter state
```

Choose a subject that makes sense in the project history. Releases are prepared
manually from GitHub Actions, so commit messages do not control versions,
changelogs, or release notes.

For pull requests, use **Squash and merge** when a single tidy commit makes the
history easier to follow, but do not rewrite a commit just to fit a release
convention.

## Where things live

- `src/` - React interface, state, and desktop/web services
- `src-tauri/` - native application and CLI
- `wasm-core/` - browser-compatible conversion core
- `api/` - hosted endpoints
- `packaging/` - package-manager recipes
- `src/pages/DocsPage.tsx` - in-app converter documentation

Please do not hand-edit generated files in `src/wasm/`; use `npm run build:wasm`.

### Package publication and retries

**Publish to Package Managers** accepts a stable tag and one manager (or `all`).
It defaults to a dry run and saves the generated files as workflow artifacts.
Uncheck **dry run** to submit the newest stable release. Older tags can be
rendered for inspection, not submitted. Each manager needs only its own release
assets, so a failed submission does not block the others.

| Channel | Setup and what success means |
| --- | --- |
| Homebrew | `HOMEBREW_TAP_TOKEN` needs write access to `kaanreal/homebrew-tap`. Success updates the tap; it does not submit to Homebrew core. For Gatekeeper, configure the macOS builder with `APPLE_CERTIFICATE` (single-line base64 Developer ID `.p12`), `APPLE_CERTIFICATE_PASSWORD`, `APPLE_SIGNING_IDENTITY`, `APPLE_ID`, `APPLE_PASSWORD` (app-specific), and `APPLE_TEAM_ID`. Tauri updater signatures alone do not notarize the app. |
| Chocolatey | `CHOCOLATEY_API_KEY` must belong to a maintainer of `henkan`. Windows CI uses `choco pack` and `choco push`. A successful push only submits the version; check the package's moderation and verification status before retrying. Do not disable checksum checks if an older installer has changed. |
| AUR | Register the public half of `AUR_SSH_PRIVATE_KEY` on the AUR account. For the first publication, confirm ownership of the package name and review AUR submission rules. The payload is `packaging/aur/`. |
| WinGet | `WINGET_GITHUB_TOKEN` must be able to synchronize and write to `kaanreal/winget-pkgs` and open upstream PRs. Success opens a PR or finds an existing submission; the new version is available once it merges. |
| Nix | The checked-in `flake.nix` and `flake.lock` provide desktop and CLI packages for x86-64 Linux. Validate with `nix build .#henkan` and `nix run .#henkan-cli -- --help`. Refresh the existing nixpkgs PR separately after testing; don't overwrite reviewer changes. |

`packaging/` contains the checked-in recipes for the latest stable release, not
a registry status report. `scripts/sync-package-metadata.mjs` renders both the
checked-in snapshots and the files sent to each registry. To generate a single
recipe locally without publishing, run `VERSION=v1.9.0 packaging/publish.sh
homebrew` (requires `gh`, `jq`, and Node.js; Chocolatey also requires `choco`).
