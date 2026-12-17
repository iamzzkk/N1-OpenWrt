#!/bin/bash
set -euo pipefail
required=(honk luci-app-honk luci-app-homeproxy sing-box bpftool-minimal ethtool htop iperf3 tcpdump-mini conntrack)
if [[ $PROFILE == Full ]]; then
  required+=(podman luci-app-podman luci-app-samba4)
fi
for pkg in "${required[@]}"; do
  grep -Fxq "CONFIG_PACKAGE_$pkg=y" .config || { echo "Missing $pkg"; exit 1; }
done
if grep -Ei '^CONFIG_PACKAGE_.*passwall.*=y$' .config; then exit 1; fi
if [[ $PROFILE == Lite ]] && grep -E '^CONFIG_PACKAGE_.*(podman|samba4).*=y$' .config; then exit 1; fi
if [[ $1 == rootfs ]]; then
  dir=bin/targets/armsr/armv8
  for pkg in "${required[@]}"; do
    grep -Eq "^${pkg}([[:space:]]|-[0-9])" "$dir"/*.manifest || { echo "Missing from manifest: $pkg"; exit 1; }
  done
  if grep -i passwall "$dir"/*.manifest; then exit 1; fi
  tar -tzf "$dir"/*rootfs.tar.gz > rootfs.list
  grep -Eq '^(\./)?usr/bin/honk-core$' rootfs.list
  grep -Eq '^(\./)?etc/honk/config.dae$' rootfs.list
fi
