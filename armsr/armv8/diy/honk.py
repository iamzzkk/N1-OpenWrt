"""Use the verified N1 release with the pinned OpenWrt service files."""
from pathlib import Path
import sys
import re

package = Path(sys.argv[1])
makefile = package / "Makefile"
source = makefile.read_text()
pins = dict(line.split("=", 1) for line in
            (Path(__file__).resolve().parents[3] / "versions.env").read_text().splitlines())
tag = pins["HONK_VERSION"]
digest = pins["HONK_SHA256"]
if not re.fullmatch(r"v[0-9]+[.][0-9]+[.][0-9]+(-beta[.][0-9]+)?", tag) or not re.fullmatch("[a-f0-9]{64}", digest):
    raise SystemExit("Invalid release pin")
if "," + tag + ")" not in source:
    raise SystemExit("Review the Honk feed and release together")

# OpenWrt's default Build/Prepare unpacks the release into PKG_BUILD_DIR.
header = """# Honk Full for N1. Keep upstream service and installation recipes.
PKG_DIR:=$(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))
include $(TOPDIR)/rules.mk

PKG_NAME:=honk
PKG_VERSION:=@VERSION@
PKG_RELEASE:=1
HONK_TAG:=@TAG@
HONK_DIST:=honk-core-$(HONK_TAG)-aarch64-unknown-linux-musl-full
PKG_SOURCE:=$(HONK_DIST).tar.gz
PKG_SOURCE_URL:=https://github.com/daeuniverse/honk/releases/download/$(HONK_TAG)/
PKG_HASH:=@HASH@
PKG_BUILD_DIR:=$(BUILD_DIR)/$(HONK_DIST)
PKG_LICENSE:=GPL-3.0-only
PKG_LICENSE_FILES:=LICENSE

include $(INCLUDE_DIR)/package.mk

"""
header = header.replace("@TAG@", tag).replace("@HASH@", digest).replace(
    "@VERSION@", tag[1:].replace("-beta.", "_beta"))
metadata = source[source.index("define Package/honk\n"):source.index("define Build/Prepare")]
metadata = metadata[:metadata.index("  # honk-core")] + metadata[metadata.index("  DEPENDS:="):]
metadata = metadata.replace("+libstdcpp", "@aarch64")
recipes = source[source.index("define Package/honk/conffiles"):]
makefile.write_text(header + metadata + """define Build/Configure
endef

define Build/Compile
	test -x $(PKG_BUILD_DIR)/honk-core
	test -f $(PKG_BUILD_DIR)/doona/NOTICE
endef

""" + recipes)

config = package / "files/config.dae"
settings = config.read_text().replace("0.0.0.0:9527", "127.0.0.1:9527")
settings = settings.replace("br-lan", "eth0")
settings = settings[:settings.index("# Open http")] + """# Use the SSH tunnel documented in LuCI before creating the administrator.
""" + settings[settings.index("# The first visit"):]
for expected in ("listen: '127.0.0.1:9527'", "ui: 'embedded'", "lan_interface: eth0",
                 "wan_interface: auto", "password_auth: true", "enabled: true"):
    if not re.search(r"^\s*" + re.escape(expected) + r"\s*$", settings, re.M):
        raise SystemExit("Unexpected Honk defaults: " + expected)
config.write_text(settings)
