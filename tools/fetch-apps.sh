#!/bin/bash
# Puts the newest released DotBase, Surf and Raven .debs in config/packages.chroot, so every ISO
# build ships the latest versions with no hand work. Run by build.sh before live-build.
#   config/apps.txt                                what went in (repo, tag, file), for the release notes
#   config/includes.chroot/usr/share/dotos/github-apps.json
#                                                  the same list for dotos-update on installed computers
#   config/includes.chroot/root/raven-api/         Raven's server source of that release (the hook builds it)
# Set GITHUB_TOKEN to avoid GitHub's limit for anonymous requests.
set -euo pipefail
cd "$(dirname "$0")/.."
out=config/packages.chroot
mkdir -p "$out" config/includes.chroot/usr/share/dotos
auth=(-H "Accept: application/vnd.github+json" -H "User-Agent: dotos-build")
[ -n "${GITHUB_TOKEN:-}" ] && auth+=(-H "Authorization: Bearer $GITHUB_TOKEN")

: > config/apps.txt
json="["
# app name | repo | regular expression of the .deb on the release | old files to take away
while IFS='|' read -r app repo rx old; do
  [ -n "$app" ] || continue
  rel=$(curl -fsSL --retry 4 "${auth[@]}" "https://api.github.com/repos/$repo/releases/latest")
  tag=$(jq -r .tag_name <<<"$rel")
  line=$(jq -r --arg rx "$rx" '[.assets[] | select(.name | test($rx))][0] | "\(.name) \(.browser_download_url) \(.digest // "")"' <<<"$rel")
  read -r name url digest <<<"$line"
  if [ -z "$url" ] || [ "$url" = null ]; then echo "NO .deb FOR $app IN $repo $tag"; exit 1; fi
  for g in $old; do rm -f "$out"/$g; done
  curl -fsSL --retry 4 -H "User-Agent: dotos-build" -o "$out/$name" "$url"
  if [[ "$digest" == sha256:* ]]; then
    echo "${digest#sha256:}  $out/$name" | sha256sum -c --quiet -
  fi
  pkg=$(dpkg-deb -f "$out/$name" Package)
  ver=$(dpkg-deb -f "$out/$name" Version)
  echo "$app $pkg $ver ($repo $tag)"
  echo "$app $repo $tag $name" >> config/apps.txt
  [ "$json" = "[" ] || json+=","
  json+=$(jq -nc --arg app "$app" --arg pkg "$pkg" --arg repo "$repo" --arg rx "$rx" '{app: $app, package: $pkg, repo: $repo, asset: $rx}')
  if [ "$app" = Raven ]; then
    rm -rf config/includes.chroot/root/raven-api && mkdir -p config/includes.chroot/root/raven-api
    curl -fsSL --retry 4 -H "User-Agent: dotos-build" "https://codeload.github.com/$repo/tar.gz/refs/tags/$tag" |
      tar -xz -C config/includes.chroot/root/raven-api --strip-components=2 --wildcards '*/api/*'
  fi
done <<'APPS'
DotBase|vagres91/Dotbase|^DotBase_.*_amd64\.deb$|dot-base_*.deb DotBase_*.deb
Surf|vagres91/db-surf|^db-surf_.*_amd64\.deb$|db-surf_*.deb
Raven|vagres91/Raven|^Raven_.*_amd64\.deb$|raven_*.deb Raven_*.deb
APPS
echo "$json]" | jq . > config/includes.chroot/usr/share/dotos/github-apps.json
cat config/apps.txt
