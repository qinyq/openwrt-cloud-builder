# Obsoleted（备用归档）

在保留 **dae / honk** 的同时，这里只归档了你当前不想进正式构建的
**Nikki / Passwall2 上层栈**。像 `xray-core`、`smartdns`、`haproxy`、`nginx` 这类你仍在独立使用的基础能力包，不应因为归档 Passwall2/Nikki 就顺手删掉。

## 归档内容

| 路径 | 说明 |
|---|---|
| `seed.proxy-stack.config` | 仅归档 nikki / passwall2 及其直接绑定的配套选项 |
| `seed.zerotier.config` | ZeroTier 及其 LuCI；恢复时合并回 `seed.config` 即可，无需其他脚本 |
| `scripts/diy-part1.nikki.sh` | 往 `feeds.conf.default` 挂 nikki 源 |
| `scripts/diy-part2.passwall2.sh` | 解压 `openwrt-passwall2.tgz` 到 `package/custom/` |
| `local-packages/openwrt-passwall2.tgz` | Passwall2 本地源码包 |

## 体积影响（粗估，进镜像后）

| 组件 | 大致体积 | 备注 |
|---|---:|---|
| `sing-box` | ~15–25 MB | Passwall2 INCLUDE |
| `nikki` + `mihomo-meta` | ~20–30 MB | Clash Meta 系 |
| Passwall2 LuCI + 插件链 | 数 MB + 依赖 | 主要是 UI、本地包和若干配套客户端 |

如果只移除这批真正重复的上层栈，固件通常仍能瘦一截，但不会像连 `xray-core` / `smartdns` 一起删那样激进。

**本仓库当前没有 Docker / dockerd / luci-app-dockerman**；若以后加上，那才是更大的体积杀手（常 >50–100 MB）。

## 恢复方法（备用）

1. 把 `seed.proxy-stack.config` 的内容合并回根目录 `seed.config`。
2. 把 `scripts/diy-part1.nikki.sh` 的内容合回 `scripts/diy-part1.sh`（或在 part1 里 `source` 它）。
3. 把 `scripts/diy-part2.passwall2.sh` 合回 `scripts/diy-part2.sh`，并把 `local-packages/openwrt-passwall2.tgz` 移回仓库根下的 `local-packages/`。
4. 重新跑 workflow。

注意：dae/honk 与 Passwall2 / Nikki **不要同时开透明代理**，会抢 nft/路由。
