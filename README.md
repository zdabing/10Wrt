# 10Wrt — OpenWrt / ImmortalWrt 固件云编译

[![Build x86/64](https://github.com/zdabing/10Wrt/actions/workflows/build-x86.yml/badge.svg)](https://github.com/zdabing/10Wrt/actions/workflows/build-x86.yml)
[![Build R5C](https://github.com/zdabing/10Wrt/actions/workflows/build-r5c.yml/badge.svg)](https://github.com/zdabing/10Wrt/actions/workflows/build-r5c.yml)

基于 [OpenWrt](https://github.com/openwrt/openwrt/tree/openwrt-25.12) 与 [ImmortalWrt](https://github.com/immortalwrt/immortalwrt/tree/openwrt-25.12) `openwrt-25.12` 分支源码，统一在 `main` 配置分支使用 GitHub Actions 自动编译 x86/64 和 NanoPi R5C 固件。

手动触发工作流时通过 `distro` 参数选择编译目标源码：`openwrt`（默认）或 `immortalwrt`；两套发行版使用各自独立的种子配置（`configs/openwrt/*.seed` 与 `configs/immortalwrt/*.seed`）。
下载请优先打开 [最新发布](https://github.com/zdabing/10Wrt/releases/latest)，并核对标题中的设备和源码类型；[全部发布](https://github.com/zdabing/10Wrt/releases) 包含历史版本。
新发布统一使用 `v年.月.日-t时分秒-{openwrt|immortalwrt}-设备-构建编号-重试编号` 标签格式排序。
标签在固件身份写入时确定，镜像内身份、更新元数据和下载标签保持一致；由 Release 发布流程直接创建标签，指向实际配置源码提交，使用默认 `GITHUB_TOKEN`。
标题显示构建完成时间（UTC+8）、源码发行版、设备及构建编号，发布说明保留校验和、软件包清单和源码记录，并链接对应 Actions 构建。
各源码、各设备按 Release 发布时间分别保留最新 7 个版本，清理兼容新旧标签；使用 `--latest` 指定最新发布，不再额外创建附注标签调整日期。

两个构建工作流默认使用 `openwrt-25.12` 分支，也可以在手动运行时修改源码分支（`version`）。

管理地址: **http://10.0.0.1**

## 固件特性

### 支持设备

| 目标 | 架构 | 用途 |
|---|---|---|
| **x86/64** | AMD64 | 软路由 / 虚拟机 / PC |
| **NanoPi R5C** | Rockchip RK3568 | 友善 NanoPi R5C |

### 管理地址

```
管理地址: http://10.0.0.1
用户名:   root
密码:     (首次登录自行设置)
```

### 预装软件

#### Luci 插件

| 插件 | 说明 | 来源 |
|---|---|---|
| **luci-app-bettbox** | Bettbox 代理管理（内置 `bettbox` 核心与 `bettbox-forge` 脚本引擎） | [zdabing/Z_bett](https://github.com/zdabing/Z_bett) |
| **luci-app-ddns** | 动态域名解析 | |
| **luci-app-upnp** | UPnP IGD / NAT-PMP | |
| **luci-app-wol** | 网络唤醒 | |
| **luci-app-ttyd** | 网页终端 | |
| **luci-app-librespeed** | LibreSpeed 测速客户端：路由器主动测指定测速服务器，支持定时任务与历史记录（界面为英文，上游暂无中文翻译） | 官方 feed（luci + packages） |
| **luci-app-firewall** | 防火墙管理 | |
| **luci-app-banip** | 基于 `fw4` nftables 集合的防扫描/黑名单拦截（默认关闭，按需在 LuCI 启用） | 官方 feed（luci + packages） |
| **luci-app-watchcat** | 断网自愈看门狗（默认改为国内双 DNS 探活并仅重拨 `@wan`，避免误重启整机） | 官方 feed（luci + packages） |
| **luci-app-zen** | Zen 主题与流量分析控制台（默认主题）：登录页、首页仪表盘、明暗切换、响应式侧栏、历史用量及通知 | [zdabing/luci-zen](https://github.com/zdabing/luci-zen) |
| **luci-zen** | Zen Rust/eBPF 流量统计与识别后端（提供 `zen-traffic` 服务） | [zdabing/luci-zen](https://github.com/zdabing/luci-zen) |

#### 网络工具

- `dnsmasq-full` (含 ipset 支持)
- `firewall4` (nftables)
- `curl` / `wget` / `bind-dig`
- `ip-full` / `iperf3` / `tcpdump` / `ethtool` / `irqbalance`
- `librespeed-cli`（Go 版命令行测速，luci-app-librespeed 的后端）

#### DDNS 支持

- 阿里云 / Cloudflare / DNSPod / 通用服务

#### 内核加速

- **FullCone NAT** — 游戏/P2P 优化（仅 ImmortalWrt 种子包含 `kmod-nft-fullcone`）
- **BBR** 拥塞控制算法
- **TPROXY** 透明代理支持
- **TUN** 虚拟网卡（VPN/代理需要）
- **veth** 虚拟网卡（LAN 入口旁路自测需要）
- **nft-queue** 内核模块（供使用 NFQUEUE 的程序处理数据包）

#### 系统工具

- `bash` / `vim` / `jq` / `htop`
- `openssh-sftp-server`
- `zram-swap`（内存压缩交换）
- `ca-certificates`（HTTPS 证书）
- `blockdev` / `fdisk` / `lsblk`（磁盘工具，x86 额外含 `parted`）

### 脚本与诊断兼容

两种设备明确启用 BusyBox 的小数秒 `sleep`、`timeout`、`flock`、`stat -c`、完整 `nslookup`，以及支持 UDP、端口探测和超时的 `nc`（`-u/-z/-w`）。`nc` 使用 1.10 兼容实现，不再提供旧实现的 `-f FILE` 扩展。

预装 `gzip`、`coreutils-sha256sum`、`yq`、`unzip`、ucode 的文件系统／UCI 模块和匹配内核的 `kmod-nft-socket`，满足插件下载校验、配置转换与诊断所需的实际包依赖。BusyBox 已有同名命令并不能代替 APK 对独立软件包的依赖检查。

构建在 `make defconfig` 后检查功能选项，打包后再检查 BusyBox 的实际编译配置和固件软件包清单；任一缺失会停止发布，避免忽略编译错误后产出缺工具的固件。不增加常驻服务。这些设置需重新构建并升级固件才生效，单独更新 Bettbox APK 不会替换系统 BusyBox。

### 首次启动自动配置

- **x86/64**：开启 **Packet Steering**（全核软中断均衡 `packet_steering='2'` + RFS 流亲和 `steering_flows='4096'`）与 **irqbalance**
- **NanoPi R5C**：启用双 RTL8125BG 硬件 RSS（OpenWrt 使用 `kmod-r8125-rss` 与普通 `kmod-r8125` 互斥；ImmortalWrt 的 `kmod-r8125` 已内置 RSS，无需独立变体），关闭会与静态亲和冲突的全局 `packet_steering` 和 `irqbalance`，并由 `/usr/libexec/10wrt-r5c-tune.sh` 在开机与 WAN 上线时应用静态 MSI-X IRQ 亲和、PPPoE 单队列定向 RPS/RFS、关闭网卡 EEE 节能及 CPU `performance` 调频
- 默认通过 `etc/sysctl.d/99-10wrt-network.conf` 启用 **TCP BBR** 并调优默认/最大 socket 缓冲、NAPI 轮询预算、RFS 流表及 TCP 握手/低延迟参数（用户可在 `/etc/sysctl.conf` 覆盖）
- 时区设为 `Asia/Shanghai`
- Luci 诊断地址改为国内站点（`www.doubao.com`）
- `watchcat` 默认规则改为国内双 DNS（`119.29.29.29 223.5.5.5`）探活并仅重启 `@wan`（15 分钟窗口，不盲目重启整机）；`banip` 默认关闭待按需启用
- 启动小米 CDN 坏节点规避（`/root/mijia-guard.sh`，之后每 15 分钟由 cron 接管；更新 `/etc/hosts` 时通过 `SIGHUP` 热重载 `dnsmasq`）

### 小米 CDN 坏节点规避

小米 CDN 池里混有「80 端口静默丢弃 SYN」的节点，米家 App 拿到这种 IP 会卡在设备页。
固件内置 `/root/mijia-guard.sh`，每 15 分钟体检一次节点池，做两件事：

1. 把 `api.io.mi.com` / `ot.io.mi.com` 钉定到健康 IP（写 `/etc/hosts`，自愈更新）
2. nft DNAT 兜底：LAN 发往坏节点 80 端口的连接改道到健康节点，
   覆盖 App 走 HTTPDNS 绕过路由器 DNS 的情况

注意 `10.0.0.1` 的管理地址不受影响；体检日志在 `/root/mijia-guard.log`。

### 验证旁路是否真的生效

旁路规则是 `iifname "br-lan"` 上的 prerouting DNAT，**只有从 LAN 口进来的包才会命中**，
所以从路由器本机 `curl` 坏节点是验不出来的（本机流量走 OUTPUT，不经过 LAN 入口，命中计数永远是 0）。

正确做法是让一台 LAN 侧机器发起请求，固件内置的 `/root/mijia-bypass-test.sh` 会自动完成这件事：
用 veth + network namespace 造一台假 LAN 客户端挂进 `br-lan`，先跑对照组（直连健康节点，
证明测试通路本身是通的），再拿坏节点做主探针，用规则计数增量 + HTTP 响应 + conntrack 三重取证。

```sh
/root/mijia-bypass-test.sh        # 退出码 0=命中 1=未命中 2=环境不具备(未测) 3=当前无坏节点
/root/mijia-bypass-test.sh -v     # 附带原始证据
/root/mijia-bypass-test.sh -m     # 只打印手工验证步骤（找台 LAN 里的 PC 自己 curl）
```

内核需要 `kmod-veth`（已并入 `configs/*/*.seed`）。缺它时脚本会报「未测」并列出手工步骤，
**不会退回回环测试** —— 那条路径不经过 LAN 入口，测出来的"成功"是假阳性。

---

## 使用方法

### 1. Fork 或推送此仓库

```bash
git clone https://github.com/YOUR_USERNAME/10Wrt.git
cd 10Wrt
# 根据需求修改 configs/ 下的种子配置
git push
```

### 2. 触发编译

**方式一：手动触发**
1. 打开 GitHub 仓库 → **Actions** 标签
2. 选择 **Build NanoPi R5C** 或 **Build x86/64**
3. 点击 **Run workflow** → 保持分支 `main` → 在 **源码发行版** 选择 `openwrt`（默认）或 `immortalwrt` → 在 **源码分支** 输入框中确认或修改版本（默认 `openwrt-25.12`）→ 点击 **Run workflow**

两个目标工作流均默认从 `main` 检出 Zen 源码，并默认勾选 **是否发布 Release**；试编或仅需构件（artifact）时可按需取消勾选。

**方式二：推送代码自动触发**
- 如需推送触发，在 workflow 文件中添加 `push` 触发器即可

**方式三：定时触发**
- 如需定时触发，在 workflow 文件中添加 `schedule` 触发器即可

### 3. 下载固件

编译完成后（约 1-3 小时），在 Actions 运行页面找到 **Upload firmware** 步骤的构件（Artifacts），下载 `.img.gz` 文件。

正式版本会发布到 **Releases** 页面，除镜像外还附带三类记录文件：

x86/64 和 R5C 默认使用 Zen 主题，并内置同一份 `luci-zen` 源码中的
`luci-zen` 后端、`luci-app-zen` 前端应用及 `kmod-sched-core`、
`kmod-sched-bpf` 内核模块。刷入新编译的固件后可使用主题设备统计和
“状态 → Zen 流量”页面。Quickfile 仍暂时停用。

| 文件 | 说明 |
|---|---|
| `SHA256SUMS` | 镜像校验值，下载后可用 `sha256sum -c SHA256SUMS` 核对完整性 |
| `10wrt-packages.manifest` | 固件内已安装软件包及版本清单 |
| `10wrt-sources.tsv` | 本次构建使用的 OpenWrt / ImmortalWrt、feeds 及第三方插件源码提交号 |

### x86/64 刷机

```bash
# 解压（ImmortalWrt 对应 immortalwrt-*-x86-64-generic-ext4-combined-efi.img.gz）
gunzip openwrt-*-x86-64-generic-ext4-combined-efi.img.gz

# 写入 U 盘或硬盘（替换 /dev/sdX 为实际设备）
dd if=openwrt-*-x86-64-generic-ext4-combined-efi.img of=/dev/sdX bs=4M status=progress
```

### NanoPi R5C 刷机

解压 `*friendlyarm_nanopi-r5c-squashfs-sysupgrade.img.gz`，使用 `dd` 或 balenaEtcher 写入 MicroSD 卡/TF 卡。

---

## 项目结构

```
├── diy.sh                                    # 自定义配置脚本
├── configs/
│   ├── openwrt/
│   │   ├── x86_64.seed                       # OpenWrt x86/64 种子配置
│   │   └── r5c.seed                          # OpenWrt NanoPi R5C 种子配置
│   └── immortalwrt/
│       ├── x86_64.seed                       # ImmortalWrt x86/64 种子配置
│       └── r5c.seed                          # ImmortalWrt NanoPi R5C 种子配置
├── files/
│   ├── etc/hotplug.d/iface/99-wan-fix        # WAN 上线防火墙刷新与 R5C 调优触发
│   ├── etc/rc.local                          # 开机自启任务（R5C 调优、小米 CDN 规避）
│   ├── etc/sysctl.d/99-10wrt-network.conf    # 网络缓冲、NAPI 预算、TCP 与 BBR 调优
│   ├── etc/uci-defaults/99-init-settings     # 首次启动脚本
│   ├── usr/libexec/10wrt-r5c-tune.sh         # NanoPi R5C 静态 IRQ/RPS/EEE/CPU 调优
│   ├── usr/libexec/platform/packet-steering.sh # R5C packet_steering 接管钩子（防止回退 RPS）
│   └── root/
│       ├── mijia-guard.sh                    # 小米 CDN 坏节点体检与规避
│       └── mijia-bypass-test.sh              # LAN 入口旁路自测
├── scripts/
│   ├── build-target-env.sh                   # 设备构建参数（目标/种子/设备符号/缓存 key）
│   ├── create-build-records.sh               # 生成 SHA256SUMS / 包清单 / 源码版本记录
│   └── validate-seed-packages.sh             # seed 与 .config 软件包核对
├── .github/workflows/build-common.yml        # 公共构建工作流（编译/验证/发布）
├── .github/workflows/build-r5c.yml           # R5C 入口工作流（调用公共工作流）
├── .github/workflows/build-x86.yml           # x86/64 入口工作流（调用公共工作流）
```

### 自定义修改

1. **修改种子配置** — 编辑 `configs/openwrt/*.seed` 或 `configs/immortalwrt/*.seed`，添加/移除软件包
2. **修改自定义脚本** — 编辑 `diy.sh`，可添加 feed、修改默认 IP、打补丁等
3. **修改首次启动设置** — 编辑 `files/etc/uci-defaults/99-init-settings`

### Zen 构建与缓存

工作流安装 clang/LLVM，seed 使用 `/usr` 下的主机 BPF 工具链。
主题和流量页面由 seed 选择，流量后端与内核模块由软件包依赖自动带入。
`diy.sh` 按 seed 中选中的软件包注册 feeds，由 OpenWrt 自动补齐运行和构建依赖，
不再执行 `feeds install -a`。未使用的 WeeChat 等源包不会接入固件 Kconfig；
被选中源包的其他变体仍会一起注册。配置展开后核对设备、seed 软件包和简体中文开关。
编译失败会停止构建。Linux 本地调用时传入 seed，例如 `./diy.sh ../config/configs/openwrt/r5c.seed`。
不再单独运行 eBPF 探测、冷暖缓存基准或上传阶段耗时记录。

构建环境固定为 Ubuntu 24.04；先执行 `make download`，再执行顶层 `make world`，
由 OpenWrt 管理工具链、内核、软件包、镜像、索引和构建信息。并行失败后只重试一次单线程。
下载完成后保存新的缓存 key，下次按设备和源码分支前缀恢复，编译失败也能复用已下载源码。
失败日志保留 7 天，包含自定义脚本、配置展开、下载和编译日志。
保留 R5C 官方 CI LLVM 复用和匹配的 Rust 分发包缓存，减少重复构建。
发布时保留校验值、软件包清单、源码版本和 Zen 固件更新信息。

后续只修改 Zen 时，优先在保留的同目标 Linux OpenWrt 工作目录中单独重编两个包，
保留 `staging_dir` 和工具链。替换源码后只清理修改的包，不执行整个 `dirclean`。
第三方源码放在 `custom-packages`，通过 `new` feed 按需接入构建。重编译路径为：

```sh
make package/feeds/new/luci-zen/clean
make package/feeds/new/luci-zen/compile V=s -j"$(nproc)"
make package/feeds/new/luci-app-zen/clean
make package/feeds/new/luci-app-zen/compile V=s -j"$(nproc)"
```

只改前端/主题时跳过 `luci-zen` 两条后端命令。向现有路由器安装包前核对目标、固件和依赖
版本；独立出包不需要重刷整机。如采用 SDK，应匹配本次源码与 feeds，不能拿
其他目标或不同内核 ABI 的模块混装。

依据当前证据，优先复用与目标、Rust 配方、工具链和配置匹配的 Rust/host 与构建
工作目录；保存与恢复缓存后必须验证 rustc/cargo、目标标准库和构建 stamp，不能
仅触碰 stamp 跳过一个缺失的编译器。C/C++ 占比高时再考虑有大小上限、按目标
区分的 ccache，或使用持久构建机。
`ccache` 不缓存 Rust 编译，也不能单靠它保证 2.5 小时降到某个时长。GitHub
托管 runner 的完整 staging/build_dir 很大，加入缓存前需评估存储与传输成本。

R5C 构建现增加独立的 Rust 分发包缓存：首次仍按 OpenWrt 配方从源码编译并保存
完整 `build/dist/*.tar.gz`，随后由原有 `Host/Install` 安装。匹配缓存可复用这些
实际构建过的分发包；不恢复或伪造 `.built`、`.rust_installed` 等 stamp。
缓存键覆盖 OpenWrt/packages 提交、完整配置、Rust 配方/目标参数、本地工具链
修改以及主机 OS、架构、glibc/GCC 版本，没有宽泛的旧版本回退键。

命中前逐包验证 SHA256，临时安装 rustc/cargo 与主机/目标标准库，执行主机
线程程序，并用当前目标 GCC 链接目标程序核对 ELF 架构。缺失、损坏、配置
不匹配或编译器/链接验证失败，均返回原源码编译路径；源码编译失败仍使
整个构建失败。只在构建和发布记录生成成功后保存缓存。当前仅覆盖 R5C。

运行 `python3 scripts/test-rust-dist-cache.py` 可验证缓存损坏、身份失效、组件
缺失、拒绝未验证编译器以及 GNU make 的冷构建失败传播。实际缓存命中后的
全固件编译与冷/热耗时对照仍待验证，当前不宣称已把 2.5 小时缩短到特定时长。

---

## 致谢

- [OpenWrt](https://github.com/openwrt/openwrt) / [ImmortalWrt](https://github.com/immortalwrt/immortalwrt)
- [xuanranran/OpenWrt_RockChip](https://github.com/xuanranran/OpenWrt_RockChip) — 参考项目
- [zdabing/Z_bett](https://github.com/zdabing/Z_bett) — Bettbox 代理核心与 LuCI 界面
- [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) — Nikki 代理客户端
- [sbwml](https://github.com/sbwml) — 多个插件包
- [zdabing/luci-zen](https://github.com/zdabing/luci-zen) — Zen 主题（默认）
- [P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt)
- [SuLingGG/OpenWrt-Rpi](https://github.com/SuLingGG/OpenWrt-Rpi)

## 免责声明

本固件仅供学习研究使用，请勿用于任何商业用途。使用本固件所导致的任何损失由使用者自行承担。

### Zen 固件版本与更新信息

构建前写入 `/usr/share/10wrt/release.json`，包含设备 target/profile、发布 tag、构建号及配置提交。构建后从 `profiles.json` 校验同设备可刷写镜像，发布 `10wrt-update.json`，并在 Release 正文附加同一元数据，供 Zen 设置页手动检查更新。R5C 使用 sysupgrade；x86 使用 combined/combined-efi，排除单独 rootfs 镜像。保留 `/etc` 配置不会覆盖这个构建标识。旧固件缺少标识时显示当前构建未知。测试：`python3 scripts/test-firmware-update-metadata.py`。

## Zen eBPF 安装依赖与配套模块

两个目标明确内置 `luci-zen`（提供 `zen-traffic`）、`kmod-sched-bpf`、`kmod-sched-core`。构建会验证选包和实际内核 BPF 能力，缺少配套包时停止发布。

每次固件附带 `zen-support.tar.gz` 和 `zen-support.json`，保留同一构建的目标 APK 软件源、签名公钥、两个 Zen 功能包（`luci-zen`、`luci-app-zen`）及配置/校验清单。该归档只用于对应固件，不能把其他构建的内核模块混装；用户态依赖仍使用匹配软件源。

Zen 签名软件源与安装入口说明：[APK 安装与发布](https://github.com/zdabing/luci-zen/blob/main/docs/APK-DISTRIBUTION.md)。官方 OpenWrt 软件源不自动用于 ImmortalWrt 或其他自编译固件。
