#!/usr/bin/env bash
set -euo pipefail

manager="$1"
tag="$2"
version="${tag#v}"
work="$3"
recipe="$work/recipes/$manager"
: "${PACKAGE_PUBLISH_KEY:?configure the publishing credential for this manager}"

commit() {
  git -c user.email='kaanreal@users.noreply.github.com' -c user.name=kaanreal commit -m "$1"
}

github_git() {
  git -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"
}

case "$manager" in
  aur)
    umask 077
    printf '%s\n' "$PACKAGE_PUBLISH_KEY" > "$work/aur-key"
    ssh-keyscan -T 10 -t ed25519 aur.archlinux.org > "$work/known_hosts"
    fingerprint="$(ssh-keygen -lf "$work/known_hosts" | cut -d' ' -f2 | sort -u)"
    if [[ "$fingerprint" != 'SHA256:RFzBCUItH9LZS0cKB5UE6ceAYhBD5C8GeOBip8Z11+4' ]]; then
      printf 'Unexpected AUR SSH host fingerprint: %s\n' "$fingerprint" >&2
      exit 1
    fi
    export GIT_SSH_COMMAND="ssh -o BatchMode=yes -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile='$work/known_hosts' -i '$work/aur-key'"
    git clone --depth 1 ssh://aur@aur.archlinux.org/henkan-bin.git "$work/repo"
    cp "$recipe/PKGBUILD" "$recipe/.SRCINFO" "$recipe/LICENSE" "$work/repo/"
    cd "$work/repo"
    git add PKGBUILD .SRCINFO LICENSE
    if ! git diff --cached --quiet; then
      commit "henkan-bin: update to $tag"
      git push origin HEAD:master
    fi
    ;;

  homebrew)
    export GH_TOKEN="$PACKAGE_PUBLISH_KEY"
    github_git clone --depth 1 https://github.com/kaanreal/homebrew-tap.git "$work/repo"
    cd "$work/repo"
    mkdir -p Formula Casks
    cp "$recipe/Formula/henkan-cli.rb" Formula/
    cp "$recipe/Casks/henkan.rb" Casks/
    git add Formula/henkan-cli.rb Casks/henkan.rb
    if ! git diff --cached --quiet; then
      commit "Henkan $tag"
      github_git push
    fi
    ;;

  winget)
    export GH_TOKEN="$PACKAGE_PUBLISH_KEY"
    upstream=microsoft/winget-pkgs
    fork=kaanreal/winget-pkgs
    branch="henkan-$version"
    package_dir=manifests/k/kaanreal/Henkan
    dir="$package_dir/$version"

    existing="$(gh pr list -R "$upstream" --head "$branch" --json headRepositoryOwner,url --jq '.[] | select(.headRepositoryOwner.login == "kaanreal") | .url')"
    if [[ -n "$existing" ]]; then
      printf 'An open WinGet submission already exists: %s\n' "$existing"
      exit 0
    fi
    github_git clone --depth 1 --filter=blob:none --sparse --branch master "https://github.com/$upstream.git" "$work/repo"
    cd "$work/repo"
    git sparse-checkout set "$package_dir"
    if [[ -d "$dir" ]]; then
      printf 'WinGet already contains kaanreal.Henkan %s.\n' "$version"
      exit 0
    fi
    mkdir -p "$dir"
    cp "$recipe/henkan.yaml" "$dir/kaanreal.Henkan.yaml"
    cp "$recipe/henkan.installer.yaml" "$dir/kaanreal.Henkan.installer.yaml"
    cp "$recipe/henkan.locale.en-US.yaml" "$dir/kaanreal.Henkan.locale.en-US.yaml"
    git add "$dir"
    git remote add fork "https://github.com/$fork.git"
    if [[ -n "$(github_git ls-remote fork "refs/heads/$branch")" ]]; then
      github_git fetch --depth 1 --filter=blob:none fork "refs/heads/$branch"
      if ! git diff --quiet FETCH_HEAD -- "$dir"; then
        printf 'The existing WinGet fork branch %s differs; inspect it before retrying.\n' "$branch" >&2
        exit 1
      fi
    else
      gh api --method POST "repos/$fork/merge-upstream" -f branch=master >/dev/null
      commit "New version: kaanreal.Henkan $version"
      github_git push fork "HEAD:refs/heads/$branch"
    fi
    gh pr create --repo "$upstream" --head "kaanreal:$branch" --base master \
      --title "New version: kaanreal.Henkan version $version" \
      --body "Upstream submission for Henkan $tag."
    ;;

  chocolatey)
    cd "$recipe"
    choco pack henkan.nuspec --no-progress
    choco push "henkan.$version.nupkg" --source 'https://push.chocolatey.org/' --api-key "$PACKAGE_PUBLISH_KEY" --no-progress
    printf 'Submitted Henkan %s to Chocolatey; it must still pass moderation.\n' "$version"
    ;;

  *)
    printf 'Unknown publishing target: %s\n' "$manager" >&2
    exit 2
    ;;
esac
