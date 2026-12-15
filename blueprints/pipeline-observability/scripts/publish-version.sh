#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

err() { echo "[publish-version] ERROR: $*" >&2; }

version="${1:-}"
image_name="${2:-}"
image_tag="${3:-}"
if [ -z "$version" ] || [ -z "$image_name" ] || [ -z "$image_tag" ]; then
  err "usage: scripts/publish-version.sh <version> <image_name> <image_tag>"
  exit 1
fi

line=$(grep '^module_uuid:' module.yaml || true)
module_uuid=$(echo "$line" | cut -d ':' -f 2- | sed 's/^ *//; s/ *$//')
if [ -z "$module_uuid" ]; then
  err "no module_uuid in module.yaml - run 'make register' once and commit module.yaml"
  exit 1
fi

token=$(scripts/get-token.sh)

payload=$(jq \
  --arg version "$version" \
  --arg image_name "$image_name" \
  --arg image_tag "$image_tag" \
  '. + {version: $version, image_name: $image_name, image_tag: $image_tag}' \
  module_metadata.json)

release_notes_max_bytes=65536
release_notes=$(scripts/extract-release-notes.sh CHANGELOG.md "$version")
if [ -z "$release_notes" ]; then
  echo "[publish-version] No section for $version in CHANGELOG.md, publishing without release notes."
elif [ "$(printf '%s' "$release_notes" | wc -c)" -gt "$release_notes_max_bytes" ]; then
  err "the CHANGELOG.md section for $version exceeds the release notes limit of $release_notes_max_bytes bytes"
  exit 1
elif ! curl --silent --show-error --fail "$HELIN_INSTANCE/api/v1/configuration/" \
    | jq -e '.feature_flags.enable_release_notes == true' > /dev/null; then
  echo "[publish-version] Release notes are not enabled on $HELIN_INSTANCE, publishing without them."
else
  payload=$(jq --arg release_notes "$release_notes" '. + {release_notes: $release_notes}' <<<"$payload")
  echo "[publish-version] Publishing the CHANGELOG.md section for $version as release notes."
fi

response=$(curl --silent --show-error --fail-with-body \
  --header "content-type: application/json" \
  --header "authorization: Bearer $token" \
  --data "$payload" \
  "$HELIN_INSTANCE/api/v1/modules/$module_uuid/versions") \
  || { err "POST /modules/$module_uuid/versions failed: $response"; exit 1; }

echo "[publish-version] Version $version published (image $image_name:$image_tag)."
