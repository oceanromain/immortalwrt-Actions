# immortalwrt-Actions

使用 GitHub Actions 云编译 [ImmortalWrt](https://github.com/immortalwrt/immortalwrt)（master，x86/64 generic）固件。基于 [P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt) 模板。

<!-- BEGIN BUILD_META -->
- 源码版本：ImmortalWrt SNAPSHOT `r44751-b84931d5b19`（随 master 更新）
- 内核：Linux 6.18.68
- 目标：x86/64 generic（BIOS + EFI）
- Web：LuCI master（默认简体中文）
<!-- END BUILD_META -->

## 默认定制

| 项 | 值 |
|---|---|
| 默认 LAN IP | `192.168.10.1/24` |
| 默认主机名 | `StarNetWrt` |
| 时区 | Asia/Shanghai（CST-8，含 zoneinfo-asia） |
| 连接数上限 | `net.netfilter.nf_conntrack_max=165535` |
| Kernel 分区 | 256 MiB |
| RootFS 分区 | 512 MiB |

<!-- BEGIN PACKAGE_VERSIONS -->

## 内置软件与版本

> **表更新时间（北京）**：`2027-01-02 11:56 CST`  ·  **触发**：ImmortalWrt Builder  ·  **版本来源 Release**：[`2027.01.02-1156`](https://github.com/oceanromain/immortalwrt-Actions/releases/tag/2027.01.02-1156) （发布于 `2027-01-02 11:56 CST`）  
> **官方 feed pin**：2027-01-02 07:27 CST · packages=`d24cf88c4424` luci=`d350e7c51abb` routing=`519acc39b13a`  
> 版本以该 Release 的 `*.manifest` 为准；Feed Pin Sync 会刷新本表。pin 变更后若尚未编出新固件，表内仍为最近一次成功构建的版本。

### LuCI 应用

| 软件 | 版本 | 更新时间 | 说明 |
|---|---|---|---|
| luci-app-openclash | 0.48.002 | 2027-01-02 11:56 CST | OpenClash 代理 |
| luci-app-passwall | 26.12.13-r1 | 2027-01-02 11:56 CST | PassWall 代理 |
| luci-app-homeproxy | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | ImmortalWrt 官方 sing-box 代理平台 |
| luci-app-honk | 2026.12.04.3-r1 | 2027-01-02 11:56 CST | Honk eBPF 透明代理（kenzok8/openwrt-honk；内核需 DEBUG_INFO_BTF） |
| luci-app-tower | 2026.11.05-r7 | 2027-01-02 11:56 CST | Tower 订阅/规则整理与客户端配置导出（oceanromain/openwrt-tower） |
| luci-app-tailscale-community | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | Tailscale 组网 |
| luci-app-zerotier | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | ZeroTier 组网 |
| luci-app-softethervpn | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | SoftEther VPN（server/client/bridge） |
| luci-proto-wireguard | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | WireGuard 协议支持 |
| luci-app-vlmcsd | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | KMS 激活服务 |
| luci-app-lucky | 2.2.2-r1 | 2027-01-02 11:56 CST | Lucky（动态域名/端口转发等） |
| luci-app-pushbot | 6.00-r29 | 2027-01-02 11:56 CST | 多渠道消息推送 |
| luci-app-turboacc | 1.4-r1 | 2027-01-02 11:56 CST | 流量转发加速/BBR/FullCONE |
| luci-theme-lxinwrt | 1.0.0-r1 | 2027-01-02 11:56 CST | LxinWrt 极简主题（52Lxcloud dist；打包可选，不默认启用） |
| luci-app-upnp | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | UPnP（miniupnpd-nftables） |
| luci-app-nlbwmon | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | 流量带宽统计 |
| luci-app-advanced-reboot | 1.1.2-r6 | 2027-01-02 11:56 CST | 高级重启/备用分区 |
| luci-app-filemanager | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | 文件管理 |
| luci-app-ramfree | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | 释放内存 |
| luci-app-tcpdump | 1.0-r2 | 2027-01-02 11:56 CST | 抓包 |
| luci-app-snmpd | 26.358.33286~d350e7c | 2027-01-02 11:56 CST | SNMP |
| luci-app-zabbix-agent | 1.0.0-r1 | 2027-01-02 11:56 CST | Zabbix Agent 配置界面（compat patched） |

### 后端 / 核心组件

| 软件 | 版本 | 更新时间 | 说明 |
|---|---|---|---|
| tailscale | 1.106.5-r1 | 2027-01-02 11:56 CST |  |
| zerotier | 1.16.2-r2 | 2027-01-02 11:56 CST |  |
| softethervpn5（server/client/bridge/libs） | 5.2.5188-r1 | 2027-01-02 11:56 CST |  |
| wireguard-tools / kmod-wireguard | 1.0.20260223-r5 / 6.18.68-r1 | 2027-01-02 11:56 CST |  |
| vlmcsd | 2020.03.30~e5990804-r8 | 2027-01-02 11:56 CST |  |
| lucky | 2.27.2-r1 | 2027-01-02 11:56 CST |  |
| honk | 2026.12.04.3-r2 | 2027-01-02 11:56 CST |  |
| tower | 1.1.7-r3 | 2027-01-02 11:56 CST |  |
| xray-core | 26.11.9-r1 | 2027-01-02 11:56 CST |  |
| sing-box | 1.14.10-r1 | 2027-01-02 11:56 CST |  |
| chinadns-ng | 2025.08.09-r1 | 2027-01-02 11:56 CST |  |
| haproxy | 3.4.9-r1 | 2027-01-02 11:56 CST |  |
| shadowsocks-rust（sslocal/ssserver） | 1.24.0-r3 | 2027-01-02 11:56 CST |  |
| miniupnpd-nftables | 2.3.11-r1 | 2027-01-02 11:56 CST |  |
| nlbwmon | 2025.06.02~29236be6-r2 | 2027-01-02 11:56 CST |  |
| qemu-ga | 11.1.3-r1 | 2027-01-02 11:56 CST |  |
| zabbix-agentd | 8.0.0-r1 | 2027-01-02 11:56 CST |  |
| snmpd-nossl | 5.9.5.2-r8 | 2027-01-02 11:56 CST |  |
| tcpdump | 4.99.7-r1 | 2027-01-02 11:56 CST |  |
| curl | 8.24.0-r1 | 2027-01-02 11:56 CST |  |
| wget-ssl | 1.25.0-r5 | 2027-01-02 11:56 CST |  |
| openssh-client / -client-utils / -sftp-server / -keygen | 10.6_p2-r3 | 2027-01-02 11:56 CST |  |
| kmod-nft-offload / kmod-tcp-bbr | 6.18.68-r1 / 6.18.68-r1 | 2027-01-02 11:56 CST |  |
| kmod-nft-fullcone | 6.18.68.2023.05.17~07d93b62-r4 | 2027-01-02 11:56 CST |  |
| zoneinfo-asia | 2026f-r1 | 2027-01-02 11:56 CST |  |
| wrtbwmon / iptables-nft | 1.2.1-r3 / 1.8.10-r3 | 2027-01-02 11:56 CST | PushBot 客户端流量统计（iptables 记账后端） |

<!-- END PACKAGE_VERSIONS -->
## 固件产物

仅生成 squashfs 与虚拟机镜像（**不生成 ext4 镜像**）：

- `immortalwrt-x86-64-generic-squashfs-combined.img.gz`（BIOS）
- `immortalwrt-x86-64-generic-squashfs-combined-efi.img.gz`（EFI）
- `immortalwrt-x86-64-generic-squashfs-combined.qcow2`（PVE/KVM，BIOS）
- `immortalwrt-x86-64-generic-squashfs-combined-efi.qcow2`（PVE/KVM，EFI）
- 另含 rootfs、kernel.bin、manifest、sha256sums 等

## 使用

Actions → **ImmortalWrt Builder** → Run workflow。编译约 2–3 小时，产物在该次运行的 Artifacts（`ImmortalWrt_firmware_*`），并自动发布到 Releases（保留最近 3 个）。刷写或启动前用 `sha256sums` 校验。

## 自定义

- `.config`：软件包选择（本地源码树 `make defconfig` 两轮幂等校验）
- `feeds.conf.default`：官方 packages/luci/routing（`URL^commit` 钉死；用 `scripts/sync-feed-pins.sh` / **Feed Pin Sync** 工作流跟随 tip）
- `diy-part1.sh`：feeds 更新前（第三方插件 clone，全部固定到已验证 commit SHA，不随 feed-sync 自动升）
- `files/`：rootfs 覆盖文件（模板原生机制，构建时整体并入固件：默认 IP/主机名/时区、conntrack、SoftEther procd 包装、首启 uci-defaults）
- `custom/<包名>/`：第三方包源码覆盖层（如 Zabbix Agent 兼容层：现代菜单/ACL/视图/翻译/配置同步服务）
- `patches/*.sh`：动态补丁，按文件名序执行（Zabbix 旧文件清理、PushBot 流量源优先 wrtbwmon、wrtbwmon 常驻 daemon 关闭）
- `diy-part2.sh`：feeds 更新后的纯编排器（应用 custom/ 覆盖层 → 依序执行 patches/，不内嵌任何文件内容）

## 跟随上游（稳 + 新）

| 节奏 | 工作流 | 作用 |
|---|---|---|
| 周六 02:00 北京 | **Feed Pin Sync** | 官方 feed pin 落后 tip → bump `feeds.conf.default` 到 main → 自动触发 Builder；并刷新 README LuCI/核心组件版本与更新时间；无 pin 漂移仍可只更新 README |
| 手动 | **ImmortalWrt Builder** / Upstream Checker / Feed Pin Sync | 随时出固件；Checker 可查 core 是否需编；Feed Sync 默认 `mode=main` + `open_builder`（可改选 `pr`/`check`） |

本地快速对齐官方 feed：

```bash
bash scripts/sync-feed-pins.sh check   # 落后则 exit 2
bash scripts/sync-feed-pins.sh write   # 写回 tip pin
```

第三方插件升级仍改 `diy-part1.sh` 的 `*_SHA`，流程见 VERSIONING.md。

## 版本与回退

版本标签（v5–v9）、一键回退、官方 feed / 第三方源 pin 的操作见 [VERSIONING.md](VERSIONING.md)。
