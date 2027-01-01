#!/usr/bin/env bash
#
# update-readme-versions.sh — 用最新（或指定）Release 的 .manifest
# 刷新 README 中「LuCI 应用 / 后端核心组件」版本表与更新时间。
#
# 用法：
#   scripts/update-readme-versions.sh                 # 拉最新 Release
#   scripts/update-readme-versions.sh --tag 2026.12.06-1511
#   scripts/update-readme-versions.sh --manifest path/to.manifest \
#       --version-file path/version.buildinfo --tag TAG --published-at ISO
#
# 环境：
#   README_PATH   默认仓库根 README.md
#   GH_REPO       默认从 git remote 推断，或 oceanromain/immortalwrt-Actions
#   GH_TOKEN      可选
#   SOURCE_LABEL  写入表头的触发来源（如 Feed Pin Sync / ImmortalWrt Builder）
#
# 退出：0=已写入（或内容已一致）；1=失败
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
README_PATH="${README_PATH:-$ROOT/README.md}"
SOURCE_LABEL="${SOURCE_LABEL:-manual}"
FEEDS_CONF="${FEEDS_CONF:-}"
TAG=""
MANIFEST=""
VERSION_FILE=""
PUBLISHED_AT=""
WORKDIR=""

die() { echo "error: $*" >&2; exit 1; }
need_cmd() { command -v "$1" >/dev/null 2>&1 || die "需要命令：$1"; }

usage() {
  sed -n '2,20p' "$0" | sed 's/^# \?//'
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --tag) TAG="${2:-}"; shift 2 ;;
    --manifest) MANIFEST="${2:-}"; shift 2 ;;
    --version-file) VERSION_FILE="${2:-}"; shift 2 ;;
    --published-at) PUBLISHED_AT="${2:-}"; shift 2 ;;
    --source) SOURCE_LABEL="${2:-}"; shift 2 ;;
    -h|--help|help) usage; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
done

need_cmd python3
need_cmd gh
[[ -f "$README_PATH" ]] || die "找不到 $README_PATH"

if [[ -z "${GH_REPO:-}" ]]; then
  remote="$(git -C "$ROOT" remote get-url origin 2>/dev/null || true)"
  if [[ "$remote" =~ github.com[:/]([^/]+/[^/.]+)(\.git)?$ ]]; then
    GH_REPO="${BASH_REMATCH[1]}"
  else
    GH_REPO="oceanromain/immortalwrt-Actions"
  fi
fi

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/readme-ver.XXXXXX")"
cleanup() { rm -rf "$WORKDIR"; }
trap cleanup EXIT

if [[ -z "$MANIFEST" ]]; then
  if [[ -z "$TAG" ]]; then
    TAG="$(gh api "repos/${GH_REPO}/releases/latest" --jq '.tag_name')"
    [[ -n "$TAG" && "$TAG" != "null" ]] || die "无法获取 latest release tag"
  fi
  meta="$(gh api "repos/${GH_REPO}/releases/tags/${TAG}" \
    --jq '[.published_at, (.assets[].name)] | @json')"
  PUBLISHED_AT="$(python3 -c 'import json,sys; d=json.loads(sys.argv[1]); print(d[0] or "")' "$meta")"
  gh release download "$TAG" -R "$GH_REPO" -p '*.manifest' -p 'version.buildinfo' \
    -D "$WORKDIR" --clobber >/dev/null
  MANIFEST="$(find "$WORKDIR" -maxdepth 1 -name '*.manifest' | head -n1)"
  [[ -n "$MANIFEST" && -f "$MANIFEST" ]] || die "Release $TAG 无 .manifest"
  if [[ -f "$WORKDIR/version.buildinfo" ]]; then
    VERSION_FILE="$WORKDIR/version.buildinfo"
  fi
else
  [[ -f "$MANIFEST" ]] || die "manifest 不存在：$MANIFEST"
  if [[ -z "$TAG" ]]; then
    TAG="local"
  fi
fi

export README_PATH MANIFEST VERSION_FILE TAG PUBLISHED_AT SOURCE_LABEL ROOT FEEDS_CONF
python3 - <<'PY'
from __future__ import annotations

import os
import re
from datetime import datetime, timezone, timedelta
from pathlib import Path

CST = timezone(timedelta(hours=8))

readme_path = Path(os.environ["README_PATH"])
manifest_path = Path(os.environ["MANIFEST"])
version_file = Path(os.environ["VERSION_FILE"]) if os.environ.get("VERSION_FILE") else None
tag = os.environ.get("TAG") or "unknown"
published_at = os.environ.get("PUBLISHED_AT") or ""
source = os.environ.get("SOURCE_LABEL") or "manual"
root = Path(os.environ["ROOT"])

BEGIN = "<!-- BEGIN PACKAGE_VERSIONS -->"
END = "<!-- END PACKAGE_VERSIONS -->"
BEGIN_META = "<!-- BEGIN BUILD_META -->"
END_META = "<!-- END BUILD_META -->"


def parse_manifest(text: str) -> dict[str, str]:
    pkgs: dict[str, str] = {}
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        m = re.match(r"^(\S+)\s+-\s+(.+)$", line) or re.match(r"^(\S+)\s+(.+)$", line)
        if not m:
            continue
        pkgs[m.group(1)] = m.group(2).strip()
    return pkgs


def to_bj(iso: str) -> str:
    if not iso:
        return datetime.now(CST).strftime("%Y-%m-%d %H:%M CST")
    s = iso.replace("Z", "+00:00")
    dt = datetime.fromisoformat(s)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(CST).strftime("%Y-%m-%d %H:%M CST")


def now_bj() -> str:
    return datetime.now(CST).strftime("%Y-%m-%d %H:%M CST")


def pkg(pkgs: dict[str, str], name: str, default: str = "—") -> str:
    return pkgs.get(name, default)


def multi(pkgs: dict[str, str], names: list[str], joiner: str = " / ") -> str:
    vals = [pkgs[n] for n in names if n in pkgs]
    if not vals:
        return "—"
    # collapse identical
    uniq = list(dict.fromkeys(vals))
    if len(uniq) == 1:
        return uniq[0]
    return joiner.join(uniq)


pkgs = parse_manifest(manifest_path.read_text(encoding="utf-8", errors="replace"))
snap = ""
if version_file and version_file.is_file():
    snap = version_file.read_text(encoding="utf-8", errors="replace").strip().splitlines()[0].strip()
if not snap:
    snap = pkg(pkgs, "base-files", "")
kernel_ver = pkg(pkgs, "kernel", "")
# kernel field like 6.18.60~hash-r1 → 6.18.60
km = re.match(r"^(\d+\.\d+\.\d+)", kernel_ver)
kernel_short = km.group(1) if km else kernel_ver.split("-")[0].split("~")[0]

release_bj = to_bj(published_at)
refreshed_bj = now_bj()

# feed pin last synced from feeds.conf.default if present
_fc = (os.environ.get("FEEDS_CONF") or "").strip()
feeds = Path(_fc) if _fc else (root / "feeds.conf.default")
pin_note = ""
if feeds.is_file():
    text = feeds.read_text(encoding="utf-8", errors="replace")
    m = re.search(r"Last synced \(UTC\):\s*(\S+)", text)
    if m:
        pin_note = to_bj(m.group(1))
    pins = {}
    for name in ("packages", "luci", "routing"):
        mm = re.search(rf"^src-git {name} .*\^([0-9a-fA-F]+)\s*$", text, re.M)
        if mm:
            pins[name] = mm.group(1)[:12]
    if pins:
        pin_note = (pin_note + " · " if pin_note else "") + (
            f"packages=`{pins.get('packages','?')}` luci=`{pins.get('luci','?')}` routing=`{pins.get('routing','?')}`"
        )

luci_rows = [
    ("luci-app-openclash", pkg(pkgs, "luci-app-openclash"), "OpenClash 代理"),
    ("luci-app-passwall", pkg(pkgs, "luci-app-passwall"), "PassWall 代理"),
    ("luci-app-homeproxy", pkg(pkgs, "luci-app-homeproxy"), "ImmortalWrt 官方 sing-box 代理平台"),
    ("luci-app-honk", pkg(pkgs, "luci-app-honk"), "Honk eBPF 透明代理（kenzok8/openwrt-honk；内核需 DEBUG_INFO_BTF）"),
    ("luci-app-tower", pkg(pkgs, "luci-app-tower"), "Tower 订阅/规则整理与客户端配置导出（oceanromain/openwrt-tower）"),
    ("luci-app-tailscale-community", pkg(pkgs, "luci-app-tailscale-community"), "Tailscale 组网"),
    ("luci-app-zerotier", pkg(pkgs, "luci-app-zerotier"), "ZeroTier 组网"),
    ("luci-app-softethervpn", pkg(pkgs, "luci-app-softethervpn"), "SoftEther VPN（server/client/bridge）"),
    ("luci-proto-wireguard", pkg(pkgs, "luci-proto-wireguard"), "WireGuard 协议支持"),
    ("luci-app-vlmcsd", pkg(pkgs, "luci-app-vlmcsd"), "KMS 激活服务"),
    ("luci-app-lucky", pkg(pkgs, "luci-app-lucky"), "Lucky（动态域名/端口转发等）"),
    ("luci-app-pushbot", pkg(pkgs, "luci-app-pushbot"), "多渠道消息推送"),
    ("luci-app-turboacc", pkg(pkgs, "luci-app-turboacc"), "流量转发加速/BBR/FullCONE"),
    ("luci-theme-lxinwrt", pkg(pkgs, "luci-theme-lxinwrt"), "LxinWrt 极简主题（52Lxcloud dist；打包可选，不默认启用）"),
    ("luci-app-upnp", pkg(pkgs, "luci-app-upnp"), "UPnP（miniupnpd-nftables）"),
    ("luci-app-nlbwmon", pkg(pkgs, "luci-app-nlbwmon"), "流量带宽统计"),
    ("luci-app-advanced-reboot", pkg(pkgs, "luci-app-advanced-reboot"), "高级重启/备用分区"),
    ("luci-app-filemanager", pkg(pkgs, "luci-app-filemanager"), "文件管理"),
    ("luci-app-ramfree", pkg(pkgs, "luci-app-ramfree"), "释放内存"),
    ("luci-app-tcpdump", pkg(pkgs, "luci-app-tcpdump"), "抓包"),
    ("luci-app-snmpd", pkg(pkgs, "luci-app-snmpd"), "SNMP"),
    (
        "luci-app-zabbix-agent",
        pkg(pkgs, "luci-app-zabbix-agent"),
        "Zabbix Agent 配置界面" + ("（compat patched）" if pkg(pkgs, "luci-app-zabbix-agent") != "—" else ""),
    ),
]

core_rows = [
    ("tailscale", pkg(pkgs, "tailscale")),
    ("zerotier", pkg(pkgs, "zerotier")),
    (
        "softethervpn5（server/client/bridge/libs）",
        multi(
            pkgs,
            [
                "softethervpn5-server",
                "softethervpn5-client",
                "softethervpn5-bridge",
                "softethervpn5-libs",
            ],
        ),
    ),
    (
        "wireguard-tools / kmod-wireguard",
        f"{pkg(pkgs, 'wireguard-tools')} / {pkg(pkgs, 'kmod-wireguard')}",
    ),
    ("vlmcsd", pkg(pkgs, "vlmcsd")),
    ("lucky", pkg(pkgs, "lucky")),
    ("honk", pkg(pkgs, "honk")),
    ("tower", pkg(pkgs, "tower")),
    ("xray-core", pkg(pkgs, "xray-core")),
    ("sing-box", pkg(pkgs, "sing-box")),
    ("chinadns-ng", pkg(pkgs, "chinadns-ng")),
    ("haproxy", pkg(pkgs, "haproxy")),
    (
        "shadowsocks-rust（sslocal/ssserver）",
        multi(pkgs, ["shadowsocks-rust-sslocal", "shadowsocks-rust-ssserver"]),
    ),
    ("miniupnpd-nftables", pkg(pkgs, "miniupnpd-nftables")),
    ("nlbwmon", pkg(pkgs, "nlbwmon")),
    ("qemu-ga", pkg(pkgs, "qemu-ga")),
    ("zabbix-agentd", pkg(pkgs, "zabbix-agentd")),
    ("snmpd-nossl", pkg(pkgs, "snmpd-nossl")),
    ("tcpdump", pkg(pkgs, "tcpdump")),
    ("curl", pkg(pkgs, "curl")),
    ("wget-ssl", pkg(pkgs, "wget-ssl")),
    (
        "openssh-client / -client-utils / -sftp-server / -keygen",
        multi(
            pkgs,
            [
                "openssh-client",
                "openssh-client-utils",
                "openssh-sftp-server",
                "openssh-keygen",
            ],
        ),
    ),
    (
        "kmod-nft-offload / kmod-tcp-bbr",
        f"{pkg(pkgs, 'kmod-nft-offload')} / {pkg(pkgs, 'kmod-tcp-bbr')}",
    ),
    ("kmod-nft-fullcone", pkg(pkgs, "kmod-nft-fullcone")),
    ("zoneinfo-asia", pkg(pkgs, "zoneinfo-asia")),
    (
        "wrtbwmon / iptables-nft",
        f"{pkg(pkgs, 'wrtbwmon')} / {pkg(pkgs, 'iptables-nft')}",
    ),
]

# trailing notes for last core row
core_notes = {
    "wrtbwmon / iptables-nft": "PushBot 客户端流量统计（iptables 记账后端）",
}


def esc(cell: str) -> str:
    return cell.replace("|", "\\|").strip()


lines: list[str] = []
lines.append(BEGIN)
lines.append("")
lines.append("## 内置软件与版本")
lines.append("")
lines.append(
    f"> **表更新时间（北京）**：`{refreshed_bj}`  ·  **触发**：{source}  ·  "
    f"**版本来源 Release**：[`{tag}`](https://github.com/{os.environ.get('GH_REPO','oceanromain/immortalwrt-Actions')}/releases/tag/{tag}) "
    f"（发布于 `{release_bj}`）  "
)
if pin_note:
    lines.append(f"> **官方 feed pin**：{pin_note}  ")
lines.append(
    "> 版本以该 Release 的 `*.manifest` 为准；Feed Pin Sync 会刷新本表。"
    "pin 变更后若尚未编出新固件，表内仍为最近一次成功构建的版本。"
)
lines.append("")
lines.append("### LuCI 应用")
lines.append("")
lines.append("| 软件 | 版本 | 更新时间 | 说明 |")
lines.append("|---|---|---|---|")
for name, ver, desc in luci_rows:
    lines.append(f"| {esc(name)} | {esc(ver)} | {esc(release_bj)} | {esc(desc)} |")
lines.append("")
lines.append("### 后端 / 核心组件")
lines.append("")
lines.append("| 软件 | 版本 | 更新时间 | 说明 |")
lines.append("|---|---|---|---|")
for name, ver in core_rows:
    note = core_notes.get(name, "")
    lines.append(f"| {esc(name)} | {esc(ver)} | {esc(release_bj)} | {esc(note)} |")
lines.append("")
lines.append(END)
block = "\n".join(lines) + "\n"

meta_lines = [
    BEGIN_META,
    f"- 源码版本：ImmortalWrt SNAPSHOT `{snap or 'unknown'}`（随 master 更新）",
    f"- 内核：Linux {kernel_short or 'unknown'}",
    "- 目标：x86/64 generic（BIOS + EFI）",
    "- Web：LuCI master（默认简体中文）",
    END_META,
]
meta_block = "\n".join(meta_lines) + "\n"

text = readme_path.read_text(encoding="utf-8")

if BEGIN in text and END in text:
    text = re.sub(
        re.escape(BEGIN) + r"[\s\S]*?" + re.escape(END),
        block.rstrip("\n"),
        text,
        count=1,
    )
elif re.search(r"^## 内置软件与版本\s*$", text, re.M):
    # 首次：整段替换旧静态「内置软件与版本」到「固件产物」之前
    text2, n = re.subn(
        r"^## 内置软件与版本\s*$[\s\S]*?(?=^## 固件产物\s*$)",
        block,
        text,
        count=1,
        flags=re.M,
    )
    if n != 1:
        raise SystemExit("未能替换旧「内置软件与版本」段落")
    text = text2
else:
    m = re.search(r"^## 固件产物\s*$", text, re.M)
    if not m:
        raise SystemExit("README 缺少插入点（## 固件产物）且无 PACKAGE_VERSIONS 标记")
    text = text[: m.start()] + block + "\n" + text[m.start() :]

if BEGIN_META in text and END_META in text:
    text = re.sub(
        re.escape(BEGIN_META) + r"[\s\S]*?" + re.escape(END_META),
        meta_block.rstrip("\n"),
        text,
        count=1,
    )
else:
    text2, n = re.subn(
        r"(# immortalwrt-Actions\n\n(?:.*\n)*?)(-\s*源码版本：.*\n(?:- .*\n){3})",
        r"\1" + meta_block,
        text,
        count=1,
    )
    if n != 1:
        raise SystemExit("未能写入 BUILD_META 块")
    text = text2

readme_path.write_text(text, encoding="utf-8")
missing = [n for n, v, _d in luci_rows if v == "—"]
missing += [n for n, v in core_rows if ("—" in v)]
print(f"updated {readme_path}")
print(f"  release={tag} published={release_bj} refreshed={refreshed_bj} source={source}")
print(f"  snapshot={snap or '?'} kernel={kernel_short or '?'}")
if missing:
    print("  missing_pkgs=" + ",".join(missing))
else:
    print("  missing_pkgs=none")
PY

echo "OK"
