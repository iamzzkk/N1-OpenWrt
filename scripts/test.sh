#!/bin/bash
set -eu
root=$(pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for profile in Lite Full; do
  cp armsr/armv8/N1/.config "$tmp/.config"
  if [[ $profile == Full ]]; then cat armsr/armv8/N1/full.config >> "$tmp/.config"; fi
  (cd "$tmp" && PROFILE=$profile bash "$root/scripts/verify.sh" config)
  echo CONFIG_PACKAGE_luci-app-passwall=y >> "$tmp/.config"
  if (cd "$tmp" && PROFILE=$profile bash "$root/scripts/verify.sh" config); then exit 1; fi
  echo "$profile accepted, PassWall rejected"
done
python3 - <<'PY'
import runpy
v = runpy.run_path('scripts/check-honk.py')['version']
assert v('v0.1.0-beta.7') < v('v0.1.0-beta.10') < v('v0.1.0') < v('v0.2.0-beta.1')
assert not v('debug.2026.12.14.1')
PY
