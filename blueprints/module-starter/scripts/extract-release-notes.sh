#!/usr/bin/env bash
set -euo pipefail

if [ $# -ne 2 ]; then
  echo "usage: scripts/extract-release-notes.sh <changelog> <version>" >&2
  exit 2
fi

changelog="$1"
version="${2#[vV]}"

if [ ! -f "$changelog" ]; then
  exit 0
fi

release_version="${version%%[-+]*}"
major_minor="$(echo "$release_version" | cut -d . -f 1-2)"

section_for() {
  awk -v wanted="$1" '
    /^##? / {
      if (found) exit
      heading = $0
      sub(/^##?[ \t]+/, "", heading)
      sub(/^\[/, "", heading)
      sub(/^[vV]/, "", heading)
      gsub(/\]/, " ", heading)
      split(heading, words, /[ \t]+/)
      found = (words[1] == wanted)
      next
    }
    /^\[[^]]+\]: / { next }
    found {
      lines[++count] = $0
      if ($0 ~ /[^ \t]/) {
        if (!first) first = count
        last = count
      }
    }
    END {
      for (i = first; first && i <= last; i++) print lines[i]
    }
  ' "$changelog"
}

for candidate in "$version" "$release_version" "$major_minor"; do
  section="$(section_for "$candidate")"
  if [ -n "$section" ]; then
    printf '%s\n' "$section"
    exit 0
  fi
done
