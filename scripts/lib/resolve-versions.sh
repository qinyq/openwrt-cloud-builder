#!/bin/bash
# 共享版本解析逻辑：ImmortalWrt / Argon 稳定 tag、daeuniverse Makefile 默认 pin
# 供 diy-part2.sh 与 smoke-test-versions.sh 复用，避免两处漂移。

# 每次构建跟随最新配方；Xray 与 Go 必须来自同一个 packages 源。
XRAY_PACKAGES_REPO="${XRAY_PACKAGES_REPO:-https://github.com/immortalwrt/packages.git}"
XRAY_PACKAGES_BRANCH="${XRAY_PACKAGES_BRANCH:-master}"

resolve_immortalwrt_stable_tag() {
  local repo_url="${1:-https://github.com/immortalwrt/immortalwrt}"
  git ls-remote --tags --refs "$repo_url" 'v*' \
    | awk -F/ '{print $NF}' \
    | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' \
    | sort -V \
    | tail -1
}

# jerrykuku/luci-theme-argon 最新正式版 tag（vX.Y.Z）
resolve_argon_stable_tag() {
  local repo_url="${1:-https://github.com/jerrykuku/luci-theme-argon}"
  git ls-remote --tags --refs "$repo_url" 'v*' \
    | awk -F/ '{print $NF}' \
    | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' \
    | sort -V \
    | tail -1
}

# stackia/rtp2httpd 最新正式版 tag（vX.Y.Z，排除 beta/rc）
resolve_rtp2httpd_stable_tag() {
  local repo_url="${1:-https://github.com/stackia/rtp2httpd}"
  git ls-remote --tags --refs "$repo_url" 'v*' \
    | awk -F/ '{print $NF}' \
    | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' \
    | sort -V \
    | tail -1
}

# 从 dae/Makefile 解析默认 PKG_VERSION，并变成 git tag（补 v 前缀）
parse_dae_git_tag_from_makefile() {
  local makefile="$1"
  local version
  version="$(sed -n 's/^PKG_VERSION:=.*\$(if[^,]*,[^,]*,\([^)]*\)).*/\1/p' "$makefile" | head -1)"
  [ -n "$version" ] || version="$(sed -n 's/^PKG_VERSION:=//p' "$makefile" | head -1)"
  version="${version#"${version%%[![:space:]]*}"}"
  version="${version%"${version##*[![:space:]]}"}"
  [ -n "$version" ] || return 1
  printf 'v%s\n' "${version#v}"
}

# 从 honk/Makefile 解析默认 HONK_GIT_TAG
parse_honk_git_tag_from_makefile() {
  local makefile="$1"
  local tag
  tag="$(sed -n 's/^HONK_GIT_TAG:=.*\$(if[^,]*,[^,]*,\([^)]*\)).*/\1/p' "$makefile" | head -1)"
  [ -n "$tag" ] || tag="$(sed -n 's/^HONK_GIT_TAG:=//p' "$makefile" | head -1)"
  tag="${tag#"${tag%%[![:space:]]*}"}"
  tag="${tag%"${tag##*[![:space:]]}"}"
  [ -n "$tag" ] || return 1
  printf '%s\n' "$tag"
}

# 供独立的版本查询脚本使用；正式构建从实际检出的 Makefile 读取版本。
resolve_immortalwrt_xray_core_version() {
  local branch="${1:-$XRAY_PACKAGES_BRANCH}"
  local repo_path="${XRAY_PACKAGES_REPO#https://github.com/}"
  repo_path="${repo_path%.git}"
  local makefile_url="https://raw.githubusercontent.com/${repo_path}/${branch}/net/xray-core/Makefile"
  local version
  version="$(curl -fsSL "$makefile_url" | sed -n 's/^PKG_VERSION:=//p' | head -1)"
  version="${version#"${version%%[![:space:]]*}"}"
  version="${version%"${version##*[![:space:]]}"}"
  [ -n "$version" ] || return 1
  printf '%s\n' "$version"
}

# 确认远端存在该 tag（不 clone）
git_remote_tag_exists() {
  local repo_url="$1"
  local tag="$2"
  git ls-remote --tags --refs "$repo_url" "refs/tags/${tag}" | grep -q .
}
