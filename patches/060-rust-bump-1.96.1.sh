#!/bin/bash
# rust host 编译修复：1.96.0 → 1.96.1
# 背景：旧 packages pin 中 lang/rust 为 1.96.0，Makefile 设 llvm.download-ci-llvm=true，
#   依赖 ci-artifacts.rust-lang.org 上按 rustc 源码 commit 存放的预编译 LLVM；官方清理旧
#   工件后 1.96.0 的 rust-dev tar.xz 404，x.py 报 "failed to download llvm from ci"。
# 策略：
#   - Makefile 不存在：packages 已移除 rust/host（改由 ImmortalWrt/OpenWrt 树内
#     tools/rust 提供，见 immortalwrt/packages 3a9f8b5d「rust: remove the Rust toolchain」）
#     → 直接 no-op。禁止再 exit 1，否则 Feed Pin Sync 前移后 diy-part2 必挂。
#   - 仅命中 1.96.0/release2/已知 hash 时升到 1.96.1；其他版本 no-op。
set -e

MK="feeds/packages/lang/rust/Makefile"
if [ ! -f "$MK" ]; then
	echo "rust Makefile 已不在 packages feed（$MK），跳过 1.96.0→1.96.1 补丁（改用树内 tools/rust）"
	exit 0
fi

if ! grep -q '^PKG_VERSION:=1.96.0$' "$MK"; then
	echo "rust 非 1.96.0（当前 $(awk -F:= '/^PKG_VERSION:/{print $2}' "$MK")），跳过"
	exit 0
fi

grep -q '^PKG_RELEASE:=2$' "$MK" \
	|| { echo "rust 1.96.0 但 PKG_RELEASE 非预期，拒绝盲改" >&2; exit 1; }
grep -q '^PKG_HASH:=b99ce16cdf0ecfc761b585ac84d131b46733465a02f8ecd0ff2de9713c62ee09$' "$MK" \
	|| { echo "rust 1.96.0 PKG_HASH 与已知值不符，拒绝盲改" >&2; exit 1; }

sed -i \
	-e 's#^PKG_VERSION:=1.96.0$#PKG_VERSION:=1.96.1#' \
	-e 's#^PKG_RELEASE:=2$#PKG_RELEASE:=1#' \
	-e 's#^PKG_HASH:=b99ce16cdf0ecfc761b585ac84d131b46733465a02f8ecd0ff2de9713c62ee09$#PKG_HASH:=77a6ff3003a4ad0cb00697b043c879e3e1a15d945b1a1f63818903bfc3fa8b98#' \
	"$MK"

grep -q '^PKG_VERSION:=1.96.1$' "$MK" || { echo "rust 版本替换失败" >&2; exit 1; }
grep -q '^PKG_HASH:=77a6ff3003a4ad0cb00697b043c879e3e1a15d945b1a1f63818903bfc3fa8b98$' "$MK" \
	|| { echo "rust hash 替换失败" >&2; exit 1; }
echo "rust Makefile 已升至 1.96.1（CI LLVM 工件已验证存活）"
