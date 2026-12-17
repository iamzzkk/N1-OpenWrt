"""Use the verified N1 release with the pinned OpenWrt service files."""
from pathlib import Path
import sys

package = Path(sys.argv[1])
makefile = package / "Makefile"
source = makefile.read_text()
if "v0.1.0-beta.7" not in source:
    raise SystemExit("Review the Honk feed and release together")

# OpenWrt's default Build/Prepare unpacks the release into PKG_BUILD_DIR.
header = """# Honk Full for N1. Keep upstream service and installation recipes.
PKG_DIR:=$(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))
include $(TOPDIR)/rules.mk

PKG_NAME:=honk
PKG_VERSION:=0.1.0_beta7
PKG_RELEASE:=1
HONK_TAG:=v0.1.0-beta.7
HONK_DIST:=honk-core-$(HONK_TAG)-aarch64-unknown-linux-musl-full
PKG_SOURCE:=$(HONK_DIST).tar.gz
PKG_SOURCE_URL:=https://github.com/daeuniverse/honk/releases/download/$(HONK_TAG)/
PKG_HASH:=27f7ec240766f0147f309dcd46393bb8a20c7661140523a202574d89309e398d
PKG_BUILD_DIR:=$(BUILD_DIR)/$(HONK_DIST)
PKG_LICENSE:=GPL-3.0-only
PKG_LICENSE_FILES:=LICENSE

include $(INCLUDE_DIR)/package.mk

"""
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
if "listen: '127.0.0.1:9527'" not in settings or "ui: 'embedded'" not in settings:
    raise SystemExit("Unexpected native API defaults")
config.write_text(settings)
