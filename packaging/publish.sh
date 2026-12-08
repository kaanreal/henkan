#!/usr/bin/env bash
set -euo pipefail

: "${VERSION:?set VERSION to a stable release tag, such as v1.9.0}"
if [[ ! "$VERSION" =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  printf 'Invalid release tag: %s\n' "$VERSION" >&2
  exit 2
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
repo=kaanreal/henkan
target="${1:?pass aur, chocolatey, homebrew, nix, winget, or snapshot}"
dry_run="${DRY_RUN:-true}"
if [[ "$dry_run" != true && "$dry_run" != false ]]; then
  printf 'DRY_RUN must be true or false.\n' >&2
  exit 2
fi
case "$target" in
  aur|chocolatey|homebrew|nix|winget|snapshot) ;;
  *) printf 'Unknown package target: %s\n' "$target" >&2; exit 2 ;;
esac

release="$(gh release view "$VERSION" -R "$repo" --json assets,isDraft,isPrerelease,publishedAt)"
if ! jq -e '(.isDraft or .isPrerelease) | not' <<< "$release" >/dev/null; then
  printf '%s is not a published stable release.\n' "$VERSION" >&2
  exit 1
fi

if [[ "$dry_run" == false || "$target" == snapshot ]]; then
  latest="$(gh api --paginate "repos/$repo/releases?per_page=100" --jq '.[] | select(.draft == false and .prerelease == false) | .tag_name | select(test("^v(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)$"))' | sort -V | tail -n 1)"
  if [[ "$VERSION" != "$latest" ]]; then
    printf 'Refusing to publish %s; the latest stable release is %s.\n' "$VERSION" "$latest" >&2
    exit 1
  fi
fi

asset_sha() {
  local name="Henkan-$VERSION-$1"
  jq -er --arg name "$name" '
    [.assets[] | select(.name == $name and .state == "uploaded" and .size > 0) | .digest // ""]
    | if length == 1 and (.[0] | test("^sha256:[a-f0-9]{64}$")) then .[0] | ltrimstr("sha256:")
      else error("Missing uploaded asset with a valid SHA-256 digest: " + $name) end
  ' <<< "$release"
}

args=("--version=$VERSION" "--target=$target")
if [[ "$target" == aur || "$target" == nix || "$target" == snapshot ]]; then
  args+=("--appimageSha=$(asset_sha linux.AppImage)")
fi
if [[ "$target" == winget || "$target" == chocolatey || "$target" == snapshot ]]; then
  args+=("--installerSha=$(asset_sha windows-setup.exe)")
fi
if [[ "$target" == winget || "$target" == snapshot ]]; then
  args+=("--releaseDate=$(jq -er '.publishedAt | split("T")[0]' <<< "$release")")
fi
if [[ "$target" == homebrew || "$target" == snapshot ]]; then
  args+=("--dmgSha=$(asset_sha macos.dmg)")
  source_sha="$(curl -fsSL --retry 3 "https://github.com/$repo/archive/refs/tags/$VERSION.tar.gz" | shasum -a 256 | cut -d' ' -f1)"
  args+=("--sourceSha=$source_sha")
fi

if [[ "$target" == snapshot ]]; then
  args[1]='--target=all'
  exec node "$root/scripts/sync-package-metadata.mjs" "${args[@]}"
fi

work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
node "$root/scripts/sync-package-metadata.mjs" "${args[@]}" "--output=$work/recipes"
if [[ "$dry_run" != false ]]; then
  output="${PACKAGE_OUTPUT:-$PWD/package-output}"
  mkdir -p "$output"
  cp -R "$work/recipes/$target" "$output/"
  if [[ "$target" == chocolatey ]]; then
    (cd "$output/chocolatey" && choco pack henkan.nuspec --no-progress)
  fi
  printf 'Wrote %s to %s; nothing submitted.\n' "$target" "$output"
else
  "$root/packaging/ci-publish.sh" "$target" "$VERSION" "$work"
fi
