#!/bin/bash
# shadowsocks-rust vendor PKG_HASH 刷新
# 背景：packages pin 上 net/shadowsocks-rust 1.24.0 使用 PKG_SOURCE_PROTO=cargo-vendor-github，
#   每次 download 会按当前 crates.io 索引重新 vendor 打包。索引漂移后生成的
#   shadowsocks-rust-1.24.0-vendor.tar.zst 内容变化，PKG_HASH 与 Makefile 写死值不一致，
#   编译失败（run 51868793470）：
#   expected 27ab5b2afac5dbd037e08767efada6ca38a6a64e72ce05358f7ca7fe9e4ca895
#   got      542396b6facd6af130920fe792a57df2c6d8be08e5eadcf5e87806ee4d6c30f9
# 策略：仅命中 1.24.0 + release2 + 旧 hash 时替换为实测 got hash，并 PKG_RELEASE+=1；
#   其他版本 / 已修好 → no-op。上游自行改 hash 或 bump 版本后本脚本自动旁路。
set -e

MK="feeds/packages/net/shadowsocks-rust/Makefile"
OLD_HASH="27ab5b2afac5dbd037e08767efada6ca38a6a64e72ce05358f7ca7fe9e4ca895"
NEW_HASH="542396b6facd6af130920fe792a57df2c6d8be08e5eadcf5e87806ee4d6c30f9"

test -f "$MK" || {
	echo "shadowsocks-rust Makefile 不存在（$MK），跳过 vendor hash 补丁"
	exit 0
}

if grep -q "^PKG_HASH:=${NEW_HASH}\$" "$MK"; then
	echo "shadowsocks-rust PKG_HASH 已是新值，跳过"
	exit 0
fi

if ! grep -q '^PKG_VERSION:=1.24.0$' "$MK"; then
	echo "shadowsocks-rust 非 1.24.0（当前 $(awk -F:= '/^PKG_VERSION:/{print $2; exit}' "$MK")），跳过"
	exit 0
fi

grep -q '^PKG_RELEASE:=2$' "$MK" \
	|| { echo "shadowsocks-rust 1.24.0 但 PKG_RELEASE 非 2，拒绝盲改" >&2; exit 1; }
grep -q "^PKG_HASH:=${OLD_HASH}\$" "$MK" \
	|| { echo "shadowsocks-rust PKG_HASH 与已知旧值不符，拒绝盲改" >&2; exit 1; }

sed -i \
	-e "s#^PKG_HASH:=${OLD_HASH}\$#PKG_HASH:=${NEW_HASH}#" \
	-e 's#^PKG_RELEASE:=2$#PKG_RELEASE:=3#' \
	"$MK"

grep -q "^PKG_HASH:=${NEW_HASH}\$" "$MK" || { echo "PKG_HASH 替换失败" >&2; exit 1; }
grep -q '^PKG_RELEASE:=3$' "$MK" || { echo "PKG_RELEASE 递增失败" >&2; exit 1; }
echo "shadowsocks-rust PKG_HASH 已更新为 CI 实测 vendor 哈希（release 2→3）"
