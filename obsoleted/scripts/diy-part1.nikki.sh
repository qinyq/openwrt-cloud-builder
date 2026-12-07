#!/bin/bash
# Archived: was in scripts/diy-part1.sh — add Nikki feed before feeds update.
# Restore: append this line (or source this file) from scripts/diy-part1.sh.

echo 'src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki' >> feeds.conf.default
