#!/bin/bash
set -euo pipefail
source "$GITHUB_WORKSPACE/versions.env"

# Remove old packages
rm -rf feeds/luci/applications/luci-app-dae feeds/luci/applications/luci-app-passwall feeds/packages/net/dae

# Clone new packages
# Keep the upstream LuCI, procd and UCI integration paired with the release.
git init -q clone/honk-feed
git -C clone/honk-feed fetch --depth=1 https://github.com/daeuniverse/openwrt-packages.git "$HONK_FEED_COMMIT"
git -C clone/honk-feed checkout -q --detach FETCH_HEAD
python3 "$(dirname "$0")/honk.py" clone/honk-feed/honk
git clone https://github.com/ophub/luci-app-amlogic --single-branch --depth=1 clone/amlogic
if [[ $N1_PROFILE == Full ]]; then
  git clone https://github.com/Zerogiven-OpenWRT-Packages/luci-app-podman --single-branch --depth=1 feeds/luci/applications/luci-app-podman
  echo "podman=$(git -C feeds/luci/applications/luci-app-podman rev-parse HEAD)" >> "$GITHUB_WORKSPACE/sources.txt"
fi

# Adjust source code
sed -i 's/--set=llvm.download-ci-llvm=true/--set=llvm.download-ci-llvm=false/' feeds/packages/lang/rust/Makefile

# Adjust packages
cp -rf clone/amlogic/luci-app-amlogic clone/honk-feed/luci-app-honk feeds/luci/applications/
cp -rf clone/honk-feed/honk clone/honk-feed/vmlinux-btf-builtin feeds/packages/net/
cp -rf clone/honk-feed/luci-lib-daeuniverse feeds/luci/libs/

# VIKINGYFY HomeProxy & Sing-Box
echo "Adding VIKINGYFY HomeProxy and Sing-Box..."

git clone --depth=1 --filter=blob:none --sparse \
  -b main https://github.com/VIKINGYFY/packages.git clone/viking

git -C clone/viking sparse-checkout set luci-app-homeproxy sing-box

# Check downloaded packages
test -f clone/viking/luci-app-homeproxy/Makefile
test -f clone/viking/sing-box/Makefile

# Remove old packages
rm -rf feeds/luci/applications/luci-app-homeproxy
rm -rf feeds/packages/net/sing-box

# Install new packages
cp -a clone/viking/luci-app-homeproxy feeds/luci/applications/
cp -a clone/viking/sing-box feeds/packages/net/

echo "HomeProxy and Sing-Box added successfully."

for repo in clone/{amlogic,viking,honk-feed} feeds/{packages,luci} .; do
  echo "$repo=$(git -C "$repo" rev-parse HEAD)" >> "$GITHUB_WORKSPACE/sources.txt"
done
# Clean packages
rm -rf clone
