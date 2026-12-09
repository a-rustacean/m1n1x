#!/bin/bash
set -euo pipefail

die() {
  printf 'm1n1x: %s\n' "$*" >&2
  exit 1
}

download() {
  curl --fail --show-error --location --retry 3 --connect-timeout 15 \
    --proto '=https' --proto-redir '=https' "$@"
}

main() (
  output=
  if [[ ${1:-} == --download-only ]]; then
    [[ $# == 2 && $2 == /* ]] || die 'Usage: --download-only /absolute/path/to/new-kit'
    output=$2
    shift 2
  fi
  size=${1:-60}
  if (( $# > 1 )) || [[ ! $size =~ ^[1-9][0-9]{0,3}$ ]]; then
    die 'Pass the desired Linux size in decimal GB, for example: bash -s -- 80.'
  fi

  [[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || die 'Run from native arm64 macOS.'
  model=$(sysctl -n hw.model)
  if [[ -z $output ]] && ! { exec 3<>/dev/tty; } 2>/dev/null; then
    die 'Open Terminal to run the interactive installer.'
  fi

  repo=https://github.com/a-rustacean/m1n1x
  # Resolve the tag once so the archive and its checksum use the same release.
  release=$(download --silent --head --output /dev/null --write-out '%{url_effective}' "$repo/releases/latest") ||
    die "Could not find a published installer release. See $repo/releases."
  release_prefix="$repo/releases/tag/"
  tag=${release#"$release_prefix"}
  if [[ $release != "$release_prefix"* || ! $tag =~ ^installer-[a-f0-9]{40}$ ]]; then
    die "Could not find a published installer release. See $repo/releases."
  fi

  work=$(mktemp -d "${TMPDIR:-/tmp}/m1n1x-download.XXXXXXXX")
  incomplete=
  trap 'rm -rf -- "$work"; if [[ -n $incomplete ]]; then rm -rf -- "$incomplete"; fi' EXIT
  cd "$work"

  asset_url="$repo/releases/download/$tag"
  if download --silent --output boards.json "$asset_url/boards.json"; then
    board=$(/usr/bin/plutil -extract "$model" raw -o - boards.json 2>/dev/null) ||
      die "There is no published installer kit for $model."
  else
    # Older releases published kits for these two models without an index.
    case "$model" in
      Mac16,10) board=j773g ;;
      Mac16,12) board=j713 ;;
      *) die "There is no published installer kit for $model in $tag." ;;
    esac
  fi
  [[ $board =~ ^[a-z][a-z0-9]*$ ]] || die 'The release has an invalid board index.'
  archive="m1n1x-$board.tar.gz"
  printf 'Downloading the %s installer kit from %s.\n' "$board" "$tag"
  download --silent --output "$archive.sha256" "$asset_url/$archive.sha256"
  download --output "$archive" "$asset_url/$archive"
  expected=$(cat "$archive.sha256")
  actual=$(shasum -a 256 "$archive")
  [[ $actual == "$expected" ]] || die 'The downloaded kit failed its SHA-256 check.'

  kit=${output:-kit}
  mkdir "$kit" || die 'Could not create the kit destination.'
  if [[ -n $output ]]; then incomplete=$output; fi
  tar -xzf "$archive" -C "$kit"
  [[ $(cat "$kit/board") == "$board" && $(cat "$kit/model") == "$model" ]] ||
    die 'The downloaded kit targets a different Mac.'
  if [[ -n $output ]]; then
    incomplete=
    printf 'Saved installer kit to %s.\n' "$output"
    exit 0
  fi
  /bin/bash kit/preflight.command "$size"

  printf '\nHave you verified your backup and want to start the installer? [y/N] ' >&3
  IFS= read -r answer <&3 || exit 0
  case "$answer" in
    y|Y|yes|Yes|YES) /bin/bash kit/Install.command <&3 3>&- ;;
    *) printf 'Installation cancelled.\n' ;;
  esac
)

main "$@"
