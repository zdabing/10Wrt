#!/bin/sh
# NanoPi R5C (RK3568 + 双 RTL8125BG 2.5G) 静态网络与中断调优
# 设计目标：
#   1) 避开 OpenWrt 默认 packet_steering/irqbalance 与 r8125-rss MSI-X 多队列冲突，消除跨核 IPI 抖动
#   2) PPPoE 场景下 eth1 无法走硬件 RSS，仅对 eth1/rx-0 启用定向 RPS/RFS（分发至 CPU2+CPU3）
#   3) LAN 口 eth0 保留硬件 RSS 直通（CPU2/CPU3），关闭软件 RPS 避免冗余软中断
#   4) 关闭 RTL8125 EEE 节能降延迟（先检查状态再下发，避免不必要的 PHY 重协商闪断）
#   5) 固定 CPU 调频策略为 performance，消除突发小包/代理转发时的升频尾延迟

BOARD="$(cat /tmp/sysinfo/board_name 2>/dev/null)"
[ "$BOARD" = "friendlyarm,nanopi-r5c" ] || exit 0

find_irq() {
	awk -v name="$1" '$NF == name { sub(/:$/, "", $1); print $1; exit }' /proc/interrupts 2>/dev/null
}

# 开机 rc.local 调用时传入 --wait，短暂等待网卡 UP 注册完 MSI-X 中断
if [ "$1" = "--wait" ]; then
	n=0
	while [ "$n" -lt 20 ]; do
		if { [ -n "$(find_irq eth0-0)" ] || [ -n "$(find_irq eth0)" ]; } && \
		   { [ -n "$(find_irq eth1-0)" ] || [ -n "$(find_irq eth1)" ]; }; then
			break
		fi
		n=$((n + 1))
		sleep 1
	done
fi

LOCK="/var/lock/10wrt-r5c-tune.lock"
if command -v flock >/dev/null 2>&1; then
	mkdir -p /var/lock 2>/dev/null || true
	exec 9>"$LOCK"
	flock -x 9 || exit 0
fi

applied_irq=0
pin_irq() {
	irq="$(find_irq "$1")"
	[ -n "$irq" ] || return 1
	[ -w "/proc/irq/$irq/smp_affinity" ] || return 1
	echo "$2" > "/proc/irq/$irq/smp_affinity" 2>/dev/null || return 1
	applied_irq=$((applied_irq + 1))
	return 0
}

set_rps() {
	qdir="/sys/class/net/$1/queues/rx-$2"
	[ -d "$qdir" ] || return 0
	[ -w "$qdir/rps_cpus" ] && echo "$3" > "$qdir/rps_cpus" 2>/dev/null || true
	[ -w "$qdir/rps_flow_cnt" ] && echo "$4" > "$qdir/rps_flow_cnt" 2>/dev/null || true
}

wan_proto="$(uci -q get network.wan.proto 2>/dev/null)"
is_pppoe=0
if [ "$wan_proto" = "pppoe" ]; then
	is_pppoe=1
else
	for dev in /sys/class/net/pppoe-*; do
		[ -e "$dev" ] && is_pppoe=1 && break
	done
fi

# ---- 1. 静态 IRQ 亲和性与定向 RPS/RFS ----
# 4 核 Cortex-A55 位掩码: CPU0=1, CPU1=2, CPU2=4, CPU3=8, CPU2+CPU3=c
rps_mode="rss"

# LAN (eth0): 硬件 RSS 双队列直通 CPU2 / CPU3，关闭软件 RPS
if [ -n "$(find_irq eth0-0)" ]; then
	pin_irq eth0-0 4 || true
	pin_irq eth0-16 4 || true
	pin_irq eth0-1 8 || true
	pin_irq eth0-18 8 || true
	set_rps eth0 0 0 0
	set_rps eth0 1 0 0
else
	# 非 RSS 驱动兜底
	pin_irq eth0 4 || true
	set_rps eth0 0 8 4096
fi

# WAN (eth1): PPPoE 走单队列 RX，硬中断钉 CPU1 + rx-0 RPS 分发至 CPU2/CPU3；非 PPPoE 走硬件 RSS
if [ -n "$(find_irq eth1-0)" ]; then
	if [ "$is_pppoe" -eq 1 ]; then
		pin_irq eth1-0 2 || true
		pin_irq eth1-1 2 || true
		pin_irq eth1-16 2 || true
		pin_irq eth1-18 2 || true
		set_rps eth1 0 c 4096
		set_rps eth1 1 0 0
		rps_mode="pppoe-rps"
	else
		pin_irq eth1-0 2 || true
		pin_irq eth1-16 2 || true
		pin_irq eth1-1 1 || true
		pin_irq eth1-18 1 || true
		set_rps eth1 0 0 0
		set_rps eth1 1 0 0
		rps_mode="ipoe-rss"
	fi
else
	# 非 RSS 驱动兜底
	pin_irq eth1 2 || true
	set_rps eth1 0 c 4096
	rps_mode="singleq-rps"
fi

# ---- 2. 关闭 RTL8125 EEE 节能（仅在当前启用时关闭，避免重复触发 PHY 重协商）----
eee_changed=0
if command -v ethtool >/dev/null 2>&1; then
	for iface in eth0 eth1; do
		[ -d "/sys/class/net/$iface" ] || continue
		if ethtool --show-eee "$iface" 2>/dev/null | grep -qE 'EEE status:[[:space:]]*enabled'; then
			ethtool --set-eee "$iface" eee off >/dev/null 2>&1 && eee_changed=$((eee_changed + 1)) || true
		fi
	done
fi

# ---- 3. CPU 调频策略设为 performance ----
gov_state="unchanged"
for gov in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
	[ -w "$gov" ] || continue
	avail="${gov%scaling_governor}scaling_available_governors"
	if [ -r "$avail" ] && grep -qw performance "$avail"; then
		if [ "$(cat "$gov" 2>/dev/null)" != "performance" ]; then
			echo performance > "$gov" 2>/dev/null || true
		fi
		gov_state="performance"
	fi
done

logger -t "10wrt-tune" "R5C 静态调优已应用 (wan_proto=${wan_proto:-unknown}, irq=${applied_irq}, rps=${rps_mode}, eee_off=${eee_changed}, gov=${gov_state})"
exit 0
