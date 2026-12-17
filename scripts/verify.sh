#!/bin/bash
set -euo pipefail
required=(honk luci-app-honk luci-app-homeproxy sing-box bpftool-minimal ethtool htop iperf3 tcpdump-mini conntrack)
if [[ $N1_PROFILE == Full ]]; then
  required+=(podman luci-app-podman luci-app-samba4)
fi
for pkg in "${required[@]}"; do
  grep -Fxq "CONFIG_PACKAGE_$pkg=y" .config || { echo "Missing $pkg"; exit 1; }
done
if grep -Ei '^CONFIG_PACKAGE_.*passwall.*=y$' .config; then exit 1; fi
if [[ $N1_PROFILE == Lite ]] && grep -E '^CONFIG_PACKAGE_.*(podman|samba4).*=y$' .config; then exit 1; fi
if [[ $1 == rootfs ]]; then
  dir=bin/targets/armsr/armv8
  for pkg in "${required[@]}"; do
    grep -Eq "^${pkg}([[:space:]]|-[0-9])" "$dir"/*.manifest || { echo "Missing from manifest: $pkg"; exit 1; }
  done
  if grep -i passwall "$dir"/*.manifest; then exit 1; fi
  # OpenWrt may also emit a profile-specific archive.
  shopt -s nullglob
  archives=("$dir"/*-generic-targz-rootfs.tar.gz)
  if (( ${#archives[@]} == 0 )); then archives=("$dir"/*rootfs.tar.gz); fi
  if (( ${#archives[@]} != 1 )); then
    echo "Expected one generic or unambiguous rootfs in $dir" >&2
    ls -l "$dir" >&2
    exit 1
  fi
  echo "Using ${archives[0]}"
  cp "${archives[0]}" n1-rootfs.tar.gz
  tar -tzf n1-rootfs.tar.gz > rootfs.list
  grep -Eq '^(\./)?usr/bin/honk-core$' rootfs.list
  grep -Eq '^(\./)?etc/honk/config.dae$' rootfs.list
fi
