#!/bin/bash
set -euo pipefail
dir=openwrt/bin/targets/armsr/armv8
mkdir -p dist
images=("${PACKAGED_OUTPUTPATH:?}"/*.img.gz)
[[ ${#images[@]} == 1 && -s ${images[0]} ]]
gzip -t "${images[0]}"
name="N1-$N1_PROFILE"
cp "${images[0]}" "dist/$name.img.gz"
cp "$dir"/*.manifest "dist/$name.manifest"
cp "$dir/config.buildinfo" "dist/$name.config.buildinfo"
{
  echo "profile=$N1_PROFILE commit=$GITHUB_SHA date=$(date -Iseconds)"
  echo "source_image=$(basename "${images[0]}") bytes=$(stat -c %s "${images[0]}")"
  cat versions.env sources.txt
  grep -E '^(honk|luci-app-homeproxy|sing-box) ' "dist/$name.manifest"
} > "dist/$name.build-info.txt"
cat "dist/$name.build-info.txt" >> "$GITHUB_STEP_SUMMARY"
(cd dist && sha256sum "$name".* > "$name-SHA256SUMS")
