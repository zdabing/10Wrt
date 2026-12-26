#!/bin/sh
# OpenWrt /etc/init.d/packet_steering 平台接管钩子
# - NanoPi R5C：改由 /usr/libexec/10wrt-r5c-tune.sh 维护静态 IRQ/RPS/EEE/CPU 调频，
#   防止 interface.*/network/firewall 重载时默认 packet-steering.uc 将 eth1/rx-0 覆盖回 0/128。
# - x86/64 及其他设备：原样转发给 OpenWrt 默认 /usr/libexec/network/packet-steering.uc。

if [ "$(cat /tmp/sysinfo/board_name 2>/dev/null)" = "friendlyarm,nanopi-r5c" ]; then
	[ -x /usr/libexec/10wrt-r5c-tune.sh ] && exec /usr/libexec/10wrt-r5c-tune.sh
	exit 0
fi

steering_flows="$(uci -q get "network.@globals[0].steering_flows" 2>/dev/null)"
case "$steering_flows" in
	''|*[!0-9]*) steering_flows=0 ;;
esac

if [ "$steering_flows" -gt 0 ]; then
	exec /usr/libexec/network/packet-steering.uc -l "$steering_flows" "$1"
fi
exec /usr/libexec/network/packet-steering.uc "$1"
