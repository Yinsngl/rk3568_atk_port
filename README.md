# rk3568_atk 移植成果仓库

本仓库存放 OpenHarmony 6.1 LTS 在正点原子 ATK-DLRK3568（rk3568_atk）上的全部移植增量。设计目标是：**在远端虚拟机上 clone 本仓库，应用到一个已 repo sync 的 OH 6.1 LTS 基线树，然后一条命令启动全量编译。**

OH 6.1 完整源码有数百 GB，不含在本仓库内；本仓库只存增量（约 44 MB），基线树需在远端自行准备（见下）。

## 目录结构

```
.
├── apply.sh          # 把增量应用到 OH 基线树（可重复执行，幂等）
├── build.sh          # 一键：apply → 环境自检 → hb set → 全量编译
├── verify.sh         # 校验增量是否完整应用
├── payload/          # 新增/替换的目录与文件（按 OH 树相对路径组织）
│   ├── device/board/alientek/rk3568_atk/     板级（含 ATK 版 loader/uboot）
│   ├── vendor/alientek/rk3568_atk/           产品定义
│   ├── kernel/linux/config/linux-6.6/rk3568_atk/   内核 defconfig
│   └── kernel/linux/linux-6.6/...            DTS + RTL8733BU 驱动
├── patches/          # 对 OH 基线文件的修改（各属不同 git 子仓）
│   ├── 001-build-alientek-whitelist.patch
│   ├── 002-libjpeg-turbo-visibility.patch
│   ├── 003-kernel-dts-and-realtek-kconfig.patch
│   └── 004-contacts-data-stamp-fix.patch     OH 6.1 上游 bug 修复
├── docs/
│   ├── 移植方案.md   全过程记录（以它为准）
│   └── DELIVERABLES.md
└── .gitignore
```

## 前置条件

1. **OH 6.1 LTS 基线树**：远端需先 repo sync 一份干净基线（约 505 个仓库、数百 GB）：
   ```bash
   mkdir -p ~/ohos-6.1 && cd ~/ohos-6.1
   repo init -u https://gitee.com/openharmony/manifest.git -b OpenHarmony-6.1-LTS --no-repo-verify
   repo sync -c -j$(nproc)
   ```
   基线须包含 `kernel/linux/patches/linux-6.6/rk3568_patch/kernel.patch`（56 MB 共享补丁，build_kernel.sh 会用到）。

2. **主机工具**（gn gen 阶段 `third_party/libnl/install.sh` 的 autoreconf 需要）：
   ```bash
   sudo apt install -y autoconf automake libtool flex bison bc build-essential python3
   ```
3. **磁盘/内存**：标准系统建议 ≥ 250 GB 磁盘、≥ 16 GB 内存；内存紧张时给 `build.sh --jobs 4`。

## 快速开始

```bash
# 1. clone 本仓库（在任意目录）
git clone <本仓库地址> rk3568_atk_port
cd rk3568_atk_port

# 2. 一键：apply + 环境检查 + hb set + 全量编译
./build.sh ~/ohos-6.1

# 内存紧张时限制并行度
./build.sh ~/ohos-6.1 --jobs 4
```

编译完成后镜像在 `~/ohos-6.1/out/rk3568_atk/packages/phone/images`。

## 分步操作（需要时）

```bash
./apply.sh ~/ohos-6.1          # 只应用增量
./verify.sh ~/ohos-6.1         # 校验应用是否完整
./build.sh ~/ohos-6.1 --no-apply --skip-hb-set   # 只编译（增量已就位且配置正确时）
```

`apply.sh` / `build.sh` 可重复执行；已应用的补丁会自动识别并跳过。

## 本次移植要点（速查）

- 产品名 `rk3568_atk`，板级 `device/board/alientek/rk3568_atk`，产品 `vendor/alientek/rk3568_atk`，双 part（`device_rk3568_atk` + `rockchip_products`）。
- 内核 6.6 基线，DTS 注册 3 个 dtb（hdmi/edp/mipi800x1280-hdmi），model=`Alientek ATK-DLRK3568 Board`。
- WiFi 走内核 RTL8733BU（`CONFIG_RTL8733BU=m`），关闭 HiHope AP6XXX bcmdhd。
- `loader/MiniLoaderAll.bin` 与 `uboot.img` 已换成正点原子 SDK 构建版本。
- `target_cpu = arm`（与 hihope 原生一致，非 arm64）。
- 补丁 004 修复 OH 6.1 上游 `contacts_data` 的 ninja 重复 stamp 冲突（`app_sign()` 的 stamp 输出与 GN 自动 stamp 规则同名）。

## 已知待办（未随仓库解决）

- `parameter.txt` / `config.cfg` 分区表仍是 HiHope 的，需按真机 eMMC 核对后再改 `cfg/fstab.rk3568_atk`。
- 全量标准系统编译尚未在本机跑通（gn gen 被缺 autoreconf 阻塞，装好工具后需实测）；若遇新问题以 `docs/移植方案.md` 为准。
- 远端烧录用 `ws63flash` 类工具；进下载模式=按住 USR 再按 RST。

## 变更记录

- 2026-11-19 初始建立：收拢全部增量、生成 4 个基线补丁、提供一键 apply/build。
