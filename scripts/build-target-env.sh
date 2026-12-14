#!/usr/bin/env bash
set -euo pipefail

target=${1:-}
distro=${2:-openwrt}

case "$target" in
    x86_64)
        device_symbol=CONFIG_TARGET_x86_64_DEVICE_generic
        firmware_target=x86/64
        cache_suffix=x86
        target_label='x86/64'
        ;;
    r5c)
        device_symbol=CONFIG_TARGET_rockchip_armv8_DEVICE_friendlyarm_nanopi-r5c
        firmware_target=rockchip/armv8
        cache_suffix=r5c
        target_label='NanoPi R5C'
        ;;
    *)
        echo "错误：未知构建目标：${target:-<empty>}" >&2
        exit 1
        ;;
esac

case "$distro" in
    openwrt)
        distro_label=OpenWrt
        source_repo='https://github.com/openwrt/openwrt.git'
        ;;
    immortalwrt)
        distro_label=ImmortalWrt
        source_repo='https://github.com/immortalwrt/immortalwrt.git'
        ;;
    *)
        echo "错误：未知源码分支：${distro:-<empty>}（仅支持 openwrt 或 immortalwrt）" >&2
        exit 1
        ;;
esac

printf 'BUILD_TARGET=%s\n' "$target"
printf 'DISTRO=%s\n' "$distro"
printf 'DISTRO_LABEL=%s\n' "$distro_label"
printf 'SOURCE_REPO=%s\n' "$source_repo"
printf 'SEED_PATH=config/configs/%s/%s.seed\n' "$distro" "$target"
printf 'DEVICE_SYMBOL=%s\n' "$device_symbol"
printf 'FIRMWARE_TARGET=%s\n' "$firmware_target"
printf 'CACHE_SUFFIX=%s\n' "$cache_suffix"
printf 'TARGET_LABEL=%s\n' "$target_label"
