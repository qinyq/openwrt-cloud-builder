#!/bin/bash
# Archived: was in scripts/diy-part2.sh — extract local Passwall2 package after feeds update.
# Expects openwrt-passwall2.tgz at ../local-packages/ relative to the openwrt/ build tree
# (i.e. repo root local-packages/). Archive copy lives in obsoleted/local-packages/.

set -euo pipefail

if [ -f ../local-packages/openwrt-passwall2.tgz ]; then
  echo "Found openwrt-passwall2.tgz, extracting..."
  mkdir -p package/custom
  tar -zxf ../local-packages/openwrt-passwall2.tgz -C package/custom/
else
  echo "Warning: openwrt-passwall2.tgz not found!"
fi
