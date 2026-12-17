#!/bin/bash
set -eu
root=$(pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for profile in Lite Full; do
  cp armsr/armv8/N1/.config "$tmp/.config"
  if [[ $profile == Full ]]; then cat armsr/armv8/N1/full.config >> "$tmp/.config"; fi
  (cd "$tmp" && N1_PROFILE=$profile bash "$root/scripts/verify.sh" config)
  (
    cd "$tmp"
    export N1_PROFILE=$profile
    dir=bin/targets/armsr/armv8
    mkdir -p "$dir" fixture/usr/bin fixture/etc/honk
    touch fixture/usr/bin/honk-core fixture/etc/honk/config.dae
    sed -n 's/^CONFIG_PACKAGE_\(.*\)=y$/\1 - 1/p' .config > "$dir/test.manifest"
    generic="$dir/immortalwrt-armsr-armv8-generic-targz-rootfs.tar.gz"
    tar -czf "$generic" -C fixture .
    extra="$dir/immortalwrt-armsr-armv8-${profile}-rootfs.tar.gz"
    echo invalid > "$extra"
    bash "$root/scripts/verify.sh" rootfs
    cmp "$generic" n1-rootfs.tar.gz
    mv "$generic" "$dir/other-rootfs.tar.gz"
    if bash "$root/scripts/verify.sh" rootfs 2>/dev/null; then exit 1; fi
    mv "$extra" ignored
    bash "$root/scripts/verify.sh" rootfs
    mv "$dir/other-rootfs.tar.gz" ignored
  )
  echo CONFIG_PACKAGE_luci-app-passwall=y >> "$tmp/.config"
  if (cd "$tmp" && N1_PROFILE=$profile bash "$root/scripts/verify.sh" config); then exit 1; fi
  echo "$profile accepted, PassWall rejected"
done
python3 - <<'PY'
import runpy
v = runpy.run_path('scripts/check-honk.py')['version']
assert v('v0.1.0-beta.7') < v('v0.1.0-beta.10') < v('v0.1.0') < v('v0.2.0-beta.1')
assert not v('debug.2026.12.14.1')
PY
