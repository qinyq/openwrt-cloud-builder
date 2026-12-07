#!/bin/bash
# 从同一次上游检出更新 Xray 和 Go 构建配方；在 feeds install 之前调用。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/lib/resolve-versions.sh"

XRAY_TMP="$(mktemp -d)"
trap 'rm -rf "$XRAY_TMP"' EXIT

echo "Updating Xray and Go from ${XRAY_PACKAGES_REPO} (${XRAY_PACKAGES_BRANCH})..."
git clone --depth 1 --filter=blob:none --sparse \
  --branch "$XRAY_PACKAGES_BRANCH" "$XRAY_PACKAGES_REPO" "$XRAY_TMP/packages"
git -C "$XRAY_TMP/packages" sparse-checkout set net/xray-core lang/golang

XRAY_SOURCE="$XRAY_TMP/packages/net/xray-core"
GO_SOURCE="$XRAY_TMP/packages/lang/golang"
for makefile in "$XRAY_SOURCE/Makefile" "$GO_SOURCE/golang-package.mk" "$GO_SOURCE/golang-values.mk"; do
  if [ ! -f "$makefile" ]; then
    echo "ERROR: upstream is missing $makefile" >&2
    exit 1
  fi
done

# 上游使用泛称 golang/host 时，改成该源默认的明确版本。
# 同时保留基础 feed 的默认 Go，避免其他现有 Go 包被连带切换工具链。
XRAY_GO_VERSION="$(sed -n 's/^GO_DEFAULT_VERSION:=//p' "$GO_SOURCE/golang-values.mk" | head -1)"
BASE_GO_VERSION="$(sed -n 's/^GO_DEFAULT_VERSION:=//p' feeds/packages/lang/golang/golang-values.mk | head -1)"
if [[ ! "$XRAY_GO_VERSION" =~ ^[0-9]+\.[0-9]+$ ]]; then
  echo "ERROR: cannot determine upstream default Go version" >&2
  exit 1
fi
sed -i "s#golang/host#golang${XRAY_GO_VERSION}/host#g" "$XRAY_SOURCE/Makefile"
if [ -n "$BASE_GO_VERSION" ]; then
  sed -i "s/^GO_DEFAULT_VERSION:=.*/GO_DEFAULT_VERSION:=${BASE_GO_VERSION}/" "$GO_SOURCE/golang-values.mk"
fi

XRAY_VERSION="$(sed -n 's/^PKG_VERSION:=//p' "$XRAY_SOURCE/Makefile" | head -1)"
XRAY_VERSION="${XRAY_VERSION#"${XRAY_VERSION%%[![:space:]]*}"}"
XRAY_VERSION="${XRAY_VERSION%"${XRAY_VERSION##*[![:space:]]}"}"
XRAY_GO_DEP="$(sed -n 's/^PKG_BUILD_DEPENDS:=//p' "$XRAY_SOURCE/Makefile" | head -1)"
XRAY_GO_DEP="${XRAY_GO_DEP#"${XRAY_GO_DEP%%[![:space:]]*}"}"
XRAY_GO_DEP="${XRAY_GO_DEP%"${XRAY_GO_DEP##*[![:space:]]}"}"
if [ -z "$XRAY_VERSION" ] || [ -z "$XRAY_GO_DEP" ]; then
  echo "ERROR: cannot read Xray version or build dependencies" >&2
  exit 1
fi

# 保留稳定 feed 中仍可能被其他包显式依赖的旧版 Go 配方。
# bootstrap、共享 .mk 和脚本随上游更新，避免只复制一个版本目录。
for old_go in feeds/packages/lang/golang/golang[0-9]*; do
  [ -d "$old_go" ] || continue
  if [ ! -e "$GO_SOURCE/${old_go##*/}" ]; then
    cp -a "$old_go" "$GO_SOURCE/"
  fi
done

rm -rf feeds/packages/net/xray-core feeds/packages/lang/golang
rm -rf package/custom/xray-core
cp -a "$XRAY_SOURCE" feeds/packages/net/xray-core
cp -a "$GO_SOURCE" feeds/packages/lang/golang

# 后续统一刷新 feed 索引并 install，自动注册 Xray、Go 及 bootstrap 的依赖。
echo "xray-core ready: version=${XRAY_VERSION} build-depends=${XRAY_GO_DEP}"
if [ -n "${GITHUB_ENV:-}" ]; then
  printf 'XRAY_VERSION=%s\nXRAY_GO_DEP=%s\n' "$XRAY_VERSION" "$XRAY_GO_DEP" >> "$GITHUB_ENV"
fi
